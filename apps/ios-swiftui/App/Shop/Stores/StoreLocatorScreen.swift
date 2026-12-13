import MapKit
import SwiftUI

/// SHP-11: the stores, on a map with a sheet that stays over it.
///
/// For a recorder: Apple's map draws itself and gives no structure, so it must become a
/// placeholder (catalog row PLC-03), and a sheet is on the screen the whole time, with the
/// map still usable behind it. With `choosing`, the checkout asks for a pick-up store.
struct StoreLocatorScreen: View {
    let choosing: Bool

    @Environment(ShopState.self) private var shop
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @State private var selectedId: String?
    @State private var camera: MapCameraPosition
    @State private var sheetShown = false
    @State private var detent = PresentationDetent.height(StoreLocatorScreen.peekHeight)

    private static let peekHeight: CGFloat = 240
    private var stores: [Store] { ShopAccount.stores }

    init(choosing: Bool) {
        self.choosing = choosing
        // Start with every store in view.
        let stores = ShopAccount.stores
        let latitudes = stores.map(\.latitude)
        let longitudes = stores.map(\.longitude)
        let center = CLLocationCoordinate2D(
            latitude: ((latitudes.min() ?? 0) + (latitudes.max() ?? 0)) / 2,
            longitude: ((longitudes.min() ?? 0) + (longitudes.max() ?? 0)) / 2
        )
        let span = MKCoordinateSpan(
            latitudeDelta: ((latitudes.max() ?? 0) - (latitudes.min() ?? 0)) * 1.6 + 0.02,
            longitudeDelta: ((longitudes.max() ?? 0) - (longitudes.min() ?? 0)) * 1.4 + 0.02
        )
        _camera = State(initialValue: .region(MKCoordinateRegion(center: center, span: span)))
    }

    var body: some View {
        Map(position: $camera, selection: $selectedId) {
            ForEach(stores) { store in
                Marker(store.name, systemImage: "bag.fill", coordinate: store.coordinate)
                    .tint(store.openNow ? Theme.accent : Theme.outline)
                    .tag(store.id)
            }
        }
        // Keeps the middle of the map clear of the sheet.
        .safeAreaPadding(.bottom, Self.peekHeight)
        .accessibilityIdentifier("SHP-11-map")
        .navigationTitle(choosing ? "Choose a store" : "Stores")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                // The settings panel is a sheet too, and only one sheet shows at a time:
                // the stores make room first and come back after it.
                Button {
                    sheetShown = false
                    Task {
                        try? await Task.sleep(for: .milliseconds(450))
                        router.settingsShown = true
                    }
                } label: {
                    Image(systemName: "slider.horizontal.3")
                }
                .accessibilityLabel("Settings and SDK panel")
            }
        }
        .sheet(isPresented: $sheetShown) {
            StoreSheet(stores: stores, choosing: choosing, selectedId: $selectedId, onDirections: directions, onChosen: choose)
                .presentationDetents([.height(Self.peekHeight), .large], selection: $detent)
                .presentationBackgroundInteraction(.enabled(upThrough: .height(Self.peekHeight)))
                .presentationDragIndicator(.visible)
                .interactiveDismissDisabled()
                .appEnvironment()
        }
        .onAppear { sheetShown = true }
        .onDisappear { sheetShown = false }
        .onChange(of: router.settingsShown) {
            if !router.settingsShown {
                sheetShown = true
            }
        }
        .onChange(of: selectedId) {
            guard let store = stores.first(where: { $0.id == selectedId }) else { return }
            withAnimation(.easeInOut(duration: 0.6)) {
                camera = .region(MKCoordinateRegion(center: store.coordinate, span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)))
            }
        }
        .screenName("shop/store-locator")
    }

    /// Hands the store to the Maps app for directions. This leaves the app.
    private func directions(to store: Store) {
        var components = URLComponents(string: "https://maps.apple.com/")
        components?.queryItems = [
            URLQueryItem(name: "daddr", value: "\(store.latitude),\(store.longitude)"),
            URLQueryItem(name: "q", value: store.name),
        ]
        if let url = components?.url {
            openURL(url)
        }
    }

    private func choose(_ store: Store) {
        shop.pickUpStoreId = store.id
        sheetShown = false
        dismiss()
    }
}

private extension Store {
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

/// The list of stores, in the sheet. A tap selects a store, which moves the map.
private struct StoreSheet: View {
    let stores: [Store]
    let choosing: Bool
    @Binding var selectedId: String?
    let onDirections: (Store) -> Void
    let onChosen: (Store) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(stores.count) stores near you")
                    .appFont(.titleLarge)
                Text("\(stores.filter(\.openNow).count) open now")
                    .appFont(.bodyMedium)
                    .foregroundStyle(Theme.onSurfaceVariant)
            }
            .padding(.horizontal, 16)
            .padding(.top, 24)
            .padding(.bottom, 8)
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(stores) { store in
                        row(store)
                        if choosing, store.id == selectedId {
                            Button(store.openNow ? "Pick up at \(store.name)" : "Closed today, choose another store") {
                                onChosen(store)
                            }
                            .buttonStyle(ShopPrimaryButtonStyle())
                            .disabled(!store.openNow)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 4)
                            .transition(.opacity)
                            .accessibilityIdentifier("SHP-11-choose-\(store.id)")
                        }
                    }
                }
                .padding(.bottom, 16)
                .animation(.easeInOut(duration: 0.2), value: selectedId)
            }
            .accessibilityIdentifier("SHP-11-list")
        }
        .foregroundStyle(Theme.onSurface)
        .background(Theme.background)
        .accessibilityIdentifier("SHP-11-sheet")
    }

    private func row(_ store: Store) -> some View {
        let selected = store.id == selectedId
        return HStack(spacing: 12) {
            Button {
                selectedId = store.id
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "storefront")
                        .foregroundStyle(Theme.onSurfaceVariant)
                        .frame(width: 28)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(store.openNow ? "Open now · \(store.hours)" : "Closed · \(store.hours)")
                            .appFont(.labelSmall)
                            .foregroundStyle(store.openNow ? Theme.onSurface : Theme.error)
                        Text(store.name)
                            .appFont(.bodyLarge)
                        Text("\(store.street) · \(store.distance)")
                            .appFont(.bodyMedium)
                            .foregroundStyle(Theme.onSurfaceVariant)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(selected ? .isSelected : [])
            .accessibilityIdentifier("SHP-11-store-\(store.id)")
            Button {
                onDirections(store)
            } label: {
                Image(systemName: "arrow.triangle.turn.up.right.diamond")
                    .frame(width: 44, height: 44)
                    .foregroundStyle(Theme.onSecondaryContainer)
                    .background(Theme.secondaryContainer, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Directions to \(store.name)")
            .accessibilityIdentifier("SHP-11-directions-\(store.id)")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(selected ? Theme.secondaryContainer.opacity(0.6) : .clear)
    }
}
