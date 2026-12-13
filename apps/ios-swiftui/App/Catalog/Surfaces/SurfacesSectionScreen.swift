import SwiftUI

/// Catalog section SRF: backgrounds, rows, groups and the other things content sits in.
/// Rows SRF-01 to SRF-11 are shared with Android; SRF-51 to SRF-55 exist in SwiftUI only.
struct SurfacesSectionScreen: View {
    @State private var scrimShown = false

    var body: some View {
        SectionPage(title: "Surfaces and containers", code: "SRF") {
            ShapedBackgrounds()
            GroupBoxes()
            ListRows()
            GroupedRows()
            Dividers()
            Badges()
            Symbols()
            ScreenFrame()
            DimmedLayers(scrimShown: $scrimShown)
            FormsAndSections()
            DisclosureGroups()
            EmptyStates()
            Materials()
            LiquidGlass()
        }
        .overlay {
            if scrimShown {
                HandMadeScrim(shown: $scrimShown)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: scrimShown)
    }
}

// MARK: - SRF-01

private struct ShapedBackgrounds: View {
    @State private var taps = 0

    private let shape = RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)

    var body: some View {
        Element(id: "SRF-01", title: "A background in a shape") {
            Caption("A color in a rounded rectangle")
            card("Filled")
                .background(Theme.surfaceContainerHigh, in: shape)
            Caption("With a border")
            card("Outlined")
                .background(Theme.background, in: shape)
                .overlay {
                    shape.strokeBorder(Theme.outline)
                }
            Caption("With a shadow")
            card("Raised")
                .background {
                    shape
                        .fill(Theme.surfaceContainerLowest)
                        .shadow(color: .black.opacity(0.18), radius: 8, y: 4)
                }
                .padding(.bottom, 8)
            Caption("A gradient in a capsule, and a color in a circle")
            HStack(spacing: 12) {
                Text("Capsule")
                    .appFont(.labelLarge)
                    .foregroundStyle(Theme.onAccent)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(LinearGradient(colors: [Theme.accent, Theme.primary], startPoint: .leading, endPoint: .trailing), in: Capsule())
                Text("42")
                    .appFont(.labelLarge)
                    .foregroundStyle(Theme.onPrimary)
                    .frame(width: 44, height: 44)
                    .background(Theme.primary, in: Circle())
            }
            Caption("As a button")
            Button {
                taps += 1
            } label: {
                card("Tap the card")
                    .background(Theme.accentContainer, in: shape)
                    .contentShape(shape)
            }
            .buttonStyle(PressScaleButtonStyle())
            .accessibilityIdentifier("SRF-01-button")
            Readout("taps: \(taps)")
        }
    }

    private func card(_ title: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .appFont(.titleMedium)
                .foregroundStyle(Theme.onSurface)
            Text("A title and a line of text on a background.")
                .appFont(.bodyMedium)
                .foregroundStyle(Theme.onSurfaceVariant)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
    }
}

// MARK: - SRF-02

/// A group box the app draws: an outline, and the label in small capitals.
private struct OutlinedGroupBoxStyle: GroupBoxStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            configuration.label
                .appFont(.labelSmall)
                .textCase(.uppercase)
                .foregroundStyle(Theme.onSurfaceVariant)
            configuration.content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .overlay {
            RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                .strokeBorder(Theme.outline)
        }
    }
}

private struct GroupBoxes: View {
    @State private var gift = false

    var body: some View {
        Element(id: "SRF-02", title: "GroupBox") {
            Caption("With a label and mixed content")
            GroupBox("Delivery") {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Standard, 3 to 5 working days")
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Toggle("Wrap as a gift", isOn: $gift)
                    Button("Change") {}
                        .buttonStyle(.bordered)
                }
            }
            Caption("With no label")
            GroupBox {
                Text("A group box with no label is only its background.")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            Caption("One inside another")
            GroupBox("Order RR-10482") {
                GroupBox("Items") {
                    Text("Linen Button Midi\nGradient Aviators")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            Caption("A custom GroupBoxStyle")
            GroupBox("Ship to") {
                Text("27 Larkfield Row, Apt 4B\nBrightwater, CA 94000")
            }
            .groupBoxStyle(OutlinedGroupBoxStyle())
        }
    }
}

// MARK: - SRF-03

private struct ListRows: View {
    var body: some View {
        Element(id: "SRF-03", title: "A list row") {
            Embedded(height: 452) {
                List {
                    Text("One line")
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Two lines")
                        Text("The second line is smaller and quieter")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("ORDER RR-10482")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("Three lines")
                        Text("Delivered on 2 November")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Label("A Label: an icon and a title", systemImage: "shippingbox")
                    LabeledContent("LabeledContent", value: "A value")
                    LabeledContent {
                        Text("$129.00")
                            .monospacedDigit()
                    } label: {
                        Text("A trailing value")
                        Text("With a second line in the label")
                    }
                    Text("A badge")
                        .badge(3)
                    Label("A badge with text", systemImage: "tag")
                        .badge("New")
                }
                .accessibilityIdentifier("SRF-03-list")
            }
        }
    }
}

// MARK: - SRF-04

private struct GroupedRows: View {
    @State private var updates = true

    var body: some View {
        Element(
            id: "SRF-04",
            title: "Grouped rows",
            note: "An inset grouped list. The first and the last row of each section have round corners; the rows between them do not."
        ) {
            Embedded(height: 420) {
                List {
                    Section {
                        Label("Personal details", systemImage: "person")
                        Label("Addresses", systemImage: "house")
                        Label("Payment", systemImage: "creditcard")
                    } header: {
                        Text("Account")
                    } footer: {
                        Text("Only you can see these.")
                    }
                    Section {
                        Toggle("Order updates", isOn: $updates)
                        LabeledContent("Language", value: "English")
                    } header: {
                        Text("Preferences")
                    } footer: {
                        Text("A footer explains the rows above it.")
                    }
                }
                .listStyle(.insetGrouped)
                .accessibilityIdentifier("SRF-04-list")
            }
        }
    }
}

// MARK: - SRF-05

private struct Dividers: View {
    var body: some View {
        Element(id: "SRF-05", title: "Divider") {
            Caption("Horizontal")
            Text("Above")
            Divider()
            Text("Below")
            Caption("Vertical, in a row")
            HStack(spacing: 16) {
                Text("Size M")
                Divider()
                Text("Oat")
                Divider()
                Text("In stock")
            }
            .frame(height: 24)
            Caption("Tinted with an overlay")
            Divider()
                .overlay(Theme.accent)
            Caption("Thicker: a frame on the divider, filled by an overlay")
            Divider()
                .frame(height: 4)
                .overlay(Theme.primary)
        }
    }
}

// MARK: - SRF-07

private struct Badges: View {
    var body: some View {
        Element(id: "SRF-07", title: "badge") {
            Caption("On list rows")
            Embedded(height: 176) {
                List {
                    Label("Inbox", systemImage: "tray").badge(12)
                    Label("Offers", systemImage: "tag").badge("New")
                    Label("Archive", systemImage: "archivebox").badge(0)
                }
                .listStyle(.plain)
            }
            Caption("On a tab")
            Embedded(height: 150) {
                TabView {
                    Text("Home")
                        .tabItem { Label("Home", systemImage: "house") }
                    Text("Bag")
                        .tabItem { Label("Bag", systemImage: "bag") }
                        .badge(2)
                    Text("Profile")
                        .tabItem { Label("Profile", systemImage: "person") }
                        .badge("!")
                }
                .accessibilityIdentifier("SRF-07-tabs")
            }
            Caption("Drawn by the app with an overlay: a dot and a count")
            HStack(spacing: 32) {
                Image(systemName: "bell")
                    .font(.title2)
                    .overlay(alignment: .topTrailing) {
                        Circle()
                            .fill(Theme.accent)
                            .frame(width: 10, height: 10)
                            .offset(x: 3, y: -2)
                    }
                Image(systemName: "bag")
                    .font(.title2)
                    .overlay(alignment: .topTrailing) {
                        Text("12")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(Theme.onAccent)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Theme.accent, in: Capsule())
                            .offset(x: 12, y: -8)
                    }
            }
            .padding(.top, 8)
        }
    }
}

// MARK: - SRF-08

private struct Symbols: View {
    @State private var strength = 0.6

    private let weights: [(String, Font.Weight)] = [
        ("ultraLight", .ultraLight), ("thin", .thin), ("light", .light), ("regular", .regular), ("medium", .medium),
        ("semibold", .semibold), ("bold", .bold), ("heavy", .heavy), ("black", .black),
    ]

    var body: some View {
        Element(id: "SRF-08", title: "Image(systemName:)") {
            Caption("imageScale: small, medium, large")
            HStack(spacing: 16) {
                Image(systemName: "bag").imageScale(.small)
                Image(systemName: "bag").imageScale(.medium)
                Image(systemName: "bag").imageScale(.large)
            }
            Caption("The nine weights")
            HStack(spacing: 10) {
                ForEach(weights, id: \.0) { name, weight in
                    Image(systemName: "heart.circle")
                        .fontWeight(weight)
                        .accessibilityLabel(name)
                }
            }
            .font(.title2)
            Caption("Sized by a font")
            HStack(alignment: .firstTextBaseline, spacing: 16) {
                Image(systemName: "shippingbox").font(.caption)
                Image(systemName: "shippingbox").font(.body)
                Image(systemName: "shippingbox").font(.title)
                Image(systemName: "shippingbox").font(.system(size: 48))
            }
            Caption("symbolVariant: none, fill, circle, circle.fill, slash")
            HStack(spacing: 16) {
                Image(systemName: "bell")
                Image(systemName: "bell").symbolVariant(.fill)
                Image(systemName: "bell").symbolVariant(.circle)
                Image(systemName: "bell").symbolVariant(.circle.fill)
                Image(systemName: "bell").symbolVariant(.slash)
            }
            .font(.title2)
            Caption("symbolRenderingMode: monochrome, hierarchical, palette, multicolor")
            HStack(spacing: 16) {
                Image(systemName: "cloud.sun.rain.fill")
                    .symbolRenderingMode(.monochrome)
                Image(systemName: "cloud.sun.rain.fill")
                    .symbolRenderingMode(.hierarchical)
                Image(systemName: "cloud.sun.rain.fill")
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(Theme.onSurfaceVariant, Theme.accent, .blue)
                Image(systemName: "cloud.sun.rain.fill")
                    .symbolRenderingMode(.multicolor)
            }
            .font(.largeTitle)
            .foregroundStyle(Theme.primary)
            Caption("A variable value")
            HStack(spacing: 16) {
                Image(systemName: "wifi", variableValue: strength)
                Image(systemName: "speaker.wave.3.fill", variableValue: strength)
                Image(systemName: "chart.bar.fill", variableValue: strength)
            }
            .font(.largeTitle)
            Slider(value: $strength)
                .accessibilityIdentifier("SRF-08-value")
            Caption("A custom symbol from the asset catalog, sized and colored as the system's are")
            HStack(alignment: .firstTextBaseline, spacing: 16) {
                Image("shop.tshirt").font(.body)
                Image("shop.tshirt").font(.title)
                Image("shop.tshirt").font(.largeTitle).foregroundStyle(Theme.accent)
                Label("In a Label", image: "shop.tshirt")
            }
            .accessibilityIdentifier("SRF-08-custom")
        }
    }
}

// MARK: - SRF-10

private struct ScreenFrame: View {
    var body: some View {
        Element(
            id: "SRF-10",
            title: "The standard screen frame",
            note: "A title, toolbar items, a bottom bar and a strip pinned with safeAreaInset: the frame most screens are built from."
        ) {
            DemoLink("Open the screen", id: "SRF-10-frame")
        }
    }
}

struct ScreenFrameDemo: View {
    private struct Order: Identifiable {
        let id: String
        let detail: String
        let total: String
        var returned = false
    }

    @State private var filter = "All"
    @State private var editMode: EditMode = .inactive
    @State private var selection: Set<String> = []

    private let orders = [
        Order(id: "RR-10482", detail: "2 Nov 2026 · 2 items", total: "$214.00"),
        Order(id: "RR-10377", detail: "18 Sep 2026 · 1 item", total: "$89.00"),
        Order(id: "RR-10251", detail: "3 Jul 2026 · 1 item", total: "$129.00", returned: true),
        Order(id: "RR-10198", detail: "21 May 2026 · 3 items", total: "$310.00"),
        Order(id: "RR-10102", detail: "9 Mar 2026 · 1 item", total: "$59.00"),
        Order(id: "RR-10077", detail: "30 Jan 2026 · 2 items", total: "$148.00", returned: true),
        Order(id: "RR-10031", detail: "12 Dec 2025 · 4 items", total: "$402.00"),
        Order(id: "RR-09954", detail: "4 Oct 2025 · 1 item", total: "$75.00"),
        Order(id: "RR-09871", detail: "17 Aug 2025 · 2 items", total: "$166.00", returned: true),
        Order(id: "RR-09790", detail: "2 Jun 2025 · 1 item", total: "$99.00"),
    ]

    private var shown: [Order] {
        switch filter {
        case "Delivered": orders.filter { !$0.returned }
        case "Returned": orders.filter(\.returned)
        default: orders
        }
    }

    var body: some View {
        DemoPage(title: "Orders", id: "SRF-10-frame") {
            List(shown, selection: $selection) { order in
                LabeledContent {
                    Text(order.total)
                        .monospacedDigit()
                } label: {
                    Text(order.id)
                    Text(order.returned ? "\(order.detail) · returned" : order.detail)
                }
            }
            .environment(\.editMode, $editMode)
            .safeAreaInset(edge: .top, spacing: 0) {
                Picker("Filter", selection: $filter) {
                    ForEach(["All", "Delivered", "Returned"], id: \.self) { option in
                        Text(option).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(.bar)
                .accessibilityIdentifier("SRF-10-inset")
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(editMode.isEditing ? "Done" : "Select") {
                        withAnimation {
                            if editMode.isEditing {
                                selection = []
                                editMode = .inactive
                            } else {
                                editMode = .active
                            }
                        }
                    }
                    .accessibilityIdentifier("SRF-10-select")
                }
                ToolbarItemGroup(placement: .bottomBar) {
                    Button("Filter", systemImage: "line.3.horizontal.decrease") {}
                    Spacer()
                    Text(editMode.isEditing ? "\(selection.count) selected" : "\(shown.count) orders")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        // A bar item is given the width of an icon unless it asks for its own.
                        .fixedSize()
                        .padding(.horizontal, 8)
                        .accessibilityIdentifier("SRF-10-status")
                    Spacer()
                    Button("Export", systemImage: "square.and.arrow.up") {}
                }
            }
        }
    }
}

// MARK: - SRF-11

private struct DimmedLayers: View {
    @Binding var scrimShown: Bool
    @State private var sheetShown = false

    var body: some View {
        Element(id: "SRF-11", title: "A dimmed layer") {
            Caption("The system's dimming behind a sheet")
            Button("Open a sheet") {
                sheetShown = true
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("SRF-11-sheet")
            .sheet(isPresented: $sheetShown) {
                VStack(spacing: 12) {
                    Text("A sheet")
                        .appFont(.titleLarge)
                    Text("The page behind it is dimmed by the system.")
                        .foregroundStyle(.secondary)
                    Button("Close") {
                        sheetShown = false
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("SRF-11-sheet-close")
                }
                .padding(24)
                .presentationDetents([.height(220)])
                .catalogTint()
                .appEnvironment()
            }
            Caption("A scrim the app draws: a half-clear black layer over the page")
            Button("Show the scrim") {
                scrimShown = true
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("SRF-11-scrim")
        }
    }
}

/// The layer SRF-11 puts over the page: black at 50%, with a card in the middle.
/// A tap anywhere takes it away. The navigation bar's buttons belong to the system and
/// stay above it, as they do in an app that dims its own screen this way.
private struct HandMadeScrim: View {
    @Binding var shown: Bool

    var body: some View {
        ZStack {
            Color.black.opacity(0.5)
                .ignoresSafeArea()
                .accessibilityIdentifier("SRF-11-scrim-layer")
            VStack(spacing: 8) {
                ProgressView()
                Text("Working…")
                    .appFont(.titleMedium)
                    .foregroundStyle(Theme.onSurface)
                Text("Tap anywhere to close")
                    .appFont(.bodySmall)
                    .foregroundStyle(Theme.onSurfaceVariant)
            }
            .padding(24)
            .background(Theme.surfaceContainerLowest, in: RoundedRectangle(cornerRadius: Radius.large, style: .continuous))
        }
        .contentShape(Rectangle())
        .onTapGesture {
            shown = false
        }
        .transition(.opacity)
    }
}
