import SwiftUI

/// SHP-10: the profile.
///
/// For a recorder: a grouped `List` full of personal details that must be masked, a picture
/// of a person, Toggles, a `Picker` that opens a menu, and a confirmation dialog.
struct ProfileScreen: View {
    @Environment(ShopState.self) private var shop
    @Environment(ShopNavigator.self) private var navigator
    @Environment(AppSettings.self) private var settings
    @Environment(\.colorScheme) private var colorScheme

    @State private var orderUpdates = true
    @State private var newArrivals = false
    @State private var offersByEmail = false
    @State private var logOutShown = false

    private var customer: Customer { ShopAccount.customer }

    private var orders: [Order] {
        shop.signedIn ? shop.orders + ShopAccount.pastOrders : []
    }

    var body: some View {
        @Bindable var settings = settings
        List {
            Section {
                if shop.signedIn {
                    accountHeader
                } else {
                    guestHeader
                }
            }
            if shop.signedIn {
                Section("Personal details") {
                    detail("Full name", customer.fullName)
                    detail("Email", customer.email)
                    detail("Phone", customer.address.phone)
                    detail("Date of birth", customer.birthDate)
                    detail("Address", customer.address.lines.joined(separator: "\n"))
                    detail("Password", "Last changed 2 Sep 2026")
                }
                .accessibilityIdentifier("SHP-10-details")
            }
            if !orders.isEmpty {
                Section("Orders") {
                    ForEach(orders) { order in
                        orderRow(order)
                    }
                }
            }
            Section {
                LabeledContent {
                    EmptyView()
                } label: {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Wishlist")
                            Text(shop.favorites.count == 1 ? "1 saved item" : "\(shop.favorites.count) saved items")
                                .appFont(.bodySmall)
                                .foregroundStyle(Theme.onSurfaceVariant)
                        }
                    } icon: {
                        Image(systemName: "heart")
                    }
                }
                .accessibilityIdentifier("SHP-10-wishlist")
            }
            Section {
                Toggle(isOn: darkTheme) {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Dark theme")
                            if settings.themeMode == .system {
                                Text("Following the phone")
                                    .appFont(.bodySmall)
                                    .foregroundStyle(Theme.onSurfaceVariant)
                            }
                        }
                    } icon: {
                        Image(systemName: "moon")
                    }
                }
                .accessibilityIdentifier("SHP-10-dark")
                // A Picker in a list: a row that opens a menu (catalog row SEL-05).
                Picker(selection: $settings.rightToLeft) {
                    Text("English").tag(false)
                    Text(verbatim: "العربية").tag(true)
                } label: {
                    Label("Language", systemImage: "globe")
                }
                .tint(Theme.onSurfaceVariant)
                .accessibilityIdentifier("SHP-10-language")
                Toggle(isOn: $orderUpdates) {
                    Label("Order updates", systemImage: "bell")
                }
                .accessibilityIdentifier("SHP-10-notify-orders")
                Toggle(isOn: $newArrivals) {
                    Label("New arrivals", systemImage: "bell")
                }
                .accessibilityIdentifier("SHP-10-notify-new")
                Toggle(isOn: $offersByEmail) {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Offers by email")
                            Text(verbatim: customer.email)
                                .appFont(.bodySmall)
                                .foregroundStyle(Theme.onSurfaceVariant)
                        }
                    } icon: {
                        Image(systemName: "tag")
                    }
                }
                .accessibilityIdentifier("SHP-10-notify-offers")
            } header: {
                Text("Preferences")
            } footer: {
                Text("The demo's text is English only. Arabic turns the layout right to left.")
            }
            // The app's tint is nearly white in the dark theme, and a switch's knob is white.
            .tint(Theme.accent)
            Section {
                NavigationLink(value: ShopRoute.storeLocator(choosing: false)) {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Find a store")
                            Text("\(ShopAccount.stores.count) stores, opening hours, directions")
                                .appFont(.bodySmall)
                                .foregroundStyle(Theme.onSurfaceVariant)
                        }
                    } icon: {
                        Image(systemName: "storefront")
                    }
                }
                .accessibilityIdentifier("SHP-10-stores")
            }
            if shop.signedIn {
                Section {
                    Button(role: .destructive) {
                        logOutShown = true
                    } label: {
                        Label("Log out", systemImage: "rectangle.portrait.and.arrow.right")
                            .foregroundStyle(Theme.error)
                            .frame(maxWidth: .infinity)
                    }
                    .accessibilityIdentifier("SHP-10-logout")
                    // The system's confirmation dialog: an action sheet on a phone (catalog row OVL-08).
                    .confirmationDialog("Log out?", isPresented: $logOutShown, titleVisibility: .visible) {
                        Button("Log out", role: .destructive, action: logOut)
                        Button("Cancel", role: .cancel) {}
                    } message: {
                        Text("Your bag stays on this phone. You can log in again at any time.")
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .foregroundStyle(Theme.onSurface)
        .navigationTitle("Profile")
        .toolbar { SettingsToolbarButton() }
        .accessibilityIdentifier("SHP-10-list")
        .screenName("shop/profile")
    }

    /// On when the app is dark, whether the app or the phone chose it. A tap then fixes the
    /// theme to dark or light.
    private var darkTheme: Binding<Bool> {
        Binding(
            get: { colorScheme == .dark },
            set: { settings.themeMode = $0 ? .dark : .light }
        )
    }

    private func logOut() {
        shop.signedIn = false
        navigator.leave()
    }

    private var accountHeader: some View {
        HStack(spacing: 16) {
            ShopAvatar(url: DemoImages.url(customer.avatarSlot), size: 72)
                .accessibilityLabel("Profile picture")
            VStack(alignment: .leading, spacing: 2) {
                Text(customer.fullName)
                    .appFont(.headlineSmall)
                Text("Member since \(customer.memberSince)")
                    .appFont(.bodyMedium)
                    .foregroundStyle(Theme.onSurfaceVariant)
            }
        }
        .padding(.vertical, 4)
        .accessibilityIdentifier("SHP-10-header")
    }

    private var guestHeader: some View {
        HStack(spacing: 16) {
            Image(systemName: "person")
                .font(.system(size: 30))
                .foregroundStyle(Theme.onSurfaceVariant)
                .frame(width: 72, height: 72)
                .background(Theme.surfaceVariant, in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("Guest")
                    .appFont(.headlineSmall)
                Text("Log in to see your orders and details.")
                    .appFont(.bodyMedium)
                    .foregroundStyle(Theme.onSurfaceVariant)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button {
                navigator.leave()
            } label: {
                Text("Log in")
                    .appFont(.labelLarge)
                    .foregroundStyle(Theme.onPrimary)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("SHP-10-login")
        }
        .padding(.vertical, 4)
        .accessibilityIdentifier("SHP-10-guest")
    }

    /// A personal detail: a small label over the value. Text only; nothing here can be edited.
    private func detail(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .appFont(.labelSmall)
                .foregroundStyle(Theme.onSurfaceVariant)
            Text(verbatim: value)
                .appFont(.bodyLarge)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("SHP-10-detail-\(label.lowercased().replacingOccurrences(of: " ", with: "-"))")
    }

    private func orderRow(_ order: Order) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "receipt")
                .foregroundStyle(Theme.onSurfaceVariant)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(order.number)
                    .appFont(.bodyLarge)
                Text("\(order.date) · \(order.itemCount == 1 ? "1 item" : "\(order.itemCount) items")")
                    .appFont(.bodySmall)
                    .foregroundStyle(Theme.onSurfaceVariant)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text(formatPrice(order.total))
                    .appFont(.titleSmall)
                    .monospacedDigit()
                ProductTag(text: order.status.label, accent: order.status == .processing)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("SHP-10-order-\(order.number)")
    }
}
