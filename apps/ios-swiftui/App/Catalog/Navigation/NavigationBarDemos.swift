import SwiftUI

// The screens that rows of section NAV push onto the app's own stack. Each shows one thing
// about the bars around a screen. The settings button is on all of them, as a trailing item.

private func orderRows(_ count: Int = 30) -> some View {
    ForEach(1...count, id: \.self) { number in
        LabeledContent("Order RR-\(String(10500 - number * 7))", value: "$\(40 + number * 3).00")
    }
}

// MARK: - NAV-01-bar

struct NavigationBarDemo: View {
    @State private var large = false
    @State private var leading = true
    @State private var taps = 0

    var body: some View {
        DemoPage(title: "Orders", id: "NAV-01-bar", displayMode: large ? .large : .inline) {
            List {
                Section {
                    Toggle("Large title", isOn: $large)
                        .accessibilityIdentifier("NAV-01-large")
                    Toggle("A leading item", isOn: $leading)
                        .accessibilityIdentifier("NAV-01-leading")
                    LabeledContent("Taps on Edit and Add", value: "\(taps)")
                        .accessibilityIdentifier("NAV-01-taps")
                } footer: {
                    Text("The title comes from navigationTitle. Edit is a leading item, beside the back button. Add and the settings button are trailing items. A large title that is turned on here starts collapsed: pull the list down to see it.")
                }
                Section("Rows to scroll") {
                    orderRows()
                }
            }
            .toolbar {
                if leading {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Edit") {
                            taps += 1
                        }
                        .accessibilityIdentifier("NAV-01-edit")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Add", systemImage: "plus") {
                        taps += 1
                    }
                    .accessibilityIdentifier("NAV-01-add")
                }
            }
        }
    }
}

// MARK: - NAV-02-menu

struct TitleMenuDemo: View {
    @State private var folder = "All orders"

    private let folders = ["All orders", "Delivered", "Returns"]

    var body: some View {
        DemoPage(title: folder, id: "NAV-02-menu") {
            List {
                Section {
                    LabeledContent("Showing", value: folder)
                        .accessibilityIdentifier("NAV-02-folder")
                } footer: {
                    Text("Tap the title: toolbarTitleMenu puts a menu behind it. The line under the title is a navigationSubtitle, which needs iOS 26.")
                }
                Section("Rows") {
                    orderRows(12)
                }
            }
            .toolbarTitleMenu {
                Picker("Folder", selection: $folder) {
                    ForEach(folders, id: \.self) { folder in
                        Text(folder).tag(folder)
                    }
                }
                Divider()
                Button("Export the list", systemImage: "square.and.arrow.up") {}
            }
            .modifier(Subtitle(text: "12 orders, 3 returned"))
        }
    }
}

private struct Subtitle: ViewModifier {
    let text: String

    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content.navigationSubtitle(text)
        } else {
            content
        }
    }
}

// MARK: - NAV-02-principal

struct PrincipalTitleDemo: View {
    var body: some View {
        DemoPage(title: "Order RR-10482", id: "NAV-02-principal") {
            List {
                Section {
                    Text("The title of this screen is a view of the app's own, placed as the principal toolbar item: a symbol, a name and a second line.")
                        .foregroundStyle(.secondary)
                }
                Section("Rows") {
                    orderRows(12)
                }
            }
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 8) {
                        Image(systemName: "shippingbox.fill")
                            .foregroundStyle(Theme.accent)
                        VStack(alignment: .leading, spacing: 0) {
                            Text("RR-10482")
                                .font(.headline)
                            Text("Arrives today")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("NAV-02-principal-title")
                }
            }
        }
    }
}

// MARK: - NAV-03-bars

struct ReactingBarsDemo: View {
    private enum Background: String, CaseIterable {
        case automatic = "Automatic", visible = "Shown", hidden = "Hidden"

        var visibility: Visibility {
            switch self {
            case .automatic: .automatic
            case .visible: .visible
            case .hidden: .hidden
            }
        }
    }

    @State private var background = Background.automatic
    @State private var barHidden = false

    var body: some View {
        DemoPage(title: "Bars", id: "NAV-03-bars", displayMode: .large) {
            List {
                Section {
                    Picker("Bar background", selection: $background) {
                        ForEach(Background.allCases, id: \.self) { background in
                            Text(background.rawValue).tag(background)
                        }
                    }
                    .accessibilityIdentifier("NAV-03-background")
                    Toggle("Hide the navigation bar", isOn: $barHidden.animation())
                        .accessibilityIdentifier("NAV-03-hide")
                } footer: {
                    Text("Scroll: the large title shrinks into the bar. toolbarBackground gives the bar a color of its own, always shown, never shown, or shown once rows are under it. On iOS 26 a shown background covers the large title until it has shrunk into the bar. toolbar(.hidden) takes the whole bar away.")
                }
                Section("Rows to scroll") {
                    orderRows(40)
                }
            }
            .toolbarBackground(Theme.accentContainer, for: .navigationBar)
            .toolbarBackground(background.visibility, for: .navigationBar)
            .toolbar(barHidden ? .hidden : .visible, for: .navigationBar)
        }
    }
}

// MARK: - NAV-04-overflow

struct ToolbarOverflowDemo: View {
    @State private var last = "none"

    var body: some View {
        DemoPage(title: "Items", id: "NAV-04-overflow") {
            List {
                Section {
                    LabeledContent("Last action", value: last)
                        .accessibilityIdentifier("NAV-04-last")
                } footer: {
                    Text("Share and Favorite are one ToolbarItemGroup. From iOS 26 a ToolbarSpacer sets Add apart from them. Sort, Filter and Select are secondary actions: they live in the menu behind the last button. The bar is crowded on purpose: the title gives way first.")
                }
                Section("Rows") {
                    orderRows(12)
                }
            }
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button("Share", systemImage: "square.and.arrow.up") {
                        last = "Share"
                    }
                    .accessibilityIdentifier("NAV-04-share")
                    Button("Favorite", systemImage: "heart") {
                        last = "Favorite"
                    }
                    .accessibilityIdentifier("NAV-04-favorite")
                }
                if #available(iOS 26, *) {
                    ToolbarSpacer(.fixed, placement: .topBarTrailing)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Add", systemImage: "plus") {
                        last = "Add"
                    }
                    .accessibilityIdentifier("NAV-04-add")
                }
                ToolbarItemGroup(placement: .secondaryAction) {
                    Button("Sort", systemImage: "arrow.up.arrow.down") {
                        last = "Sort"
                    }
                    Button("Filter", systemImage: "line.3.horizontal.decrease") {
                        last = "Filter"
                    }
                    Button("Select", systemImage: "checkmark.circle") {
                        last = "Select"
                    }
                }
            }
        }
    }
}

// MARK: - NAV-05-bottom

struct BottomBarDemo: View {
    @State private var last = "none"

    var body: some View {
        DemoPage(title: "Bottom bar", id: "NAV-05-bottom") {
            List {
                Section {
                    LabeledContent("Last action", value: last)
                        .accessibilityIdentifier("NAV-05-last")
                } footer: {
                    Text("The three buttons below are toolbar items with the bottomBar placement, kept apart by spacers. The list scrolls under them.")
                }
                Section("Rows to scroll") {
                    orderRows(40)
                }
            }
            .toolbar {
                ToolbarItemGroup(placement: .bottomBar) {
                    Button("Filter", systemImage: "line.3.horizontal.decrease") {
                        last = "Filter"
                    }
                    .accessibilityIdentifier("NAV-05-filter")
                    Spacer()
                    Button("Sort", systemImage: "arrow.up.arrow.down") {
                        last = "Sort"
                    }
                    .accessibilityIdentifier("NAV-05-sort")
                    Spacer()
                    Button("New order", systemImage: "square.and.pencil") {
                        last = "New order"
                    }
                    .accessibilityIdentifier("NAV-05-new")
                }
            }
        }
    }
}

// MARK: - NAV-20-zoom

/// A grid of photos. A tap pushes the photo's own screen; from iOS 18 the photo grows into it.
struct ZoomTransitionDemo: View {
    @State private var opened: Product?
    @Namespace private var zoom

    private let products = Array(ShopData.products.prefix(8))

    var body: some View {
        DemoPage(title: "Zoom", id: "NAV-20-zoom") {
            ScrollView {
                Text("Tap a photo. From iOS 18 it grows into the screen it opens, and that screen shrinks back into it; before that the screen is pushed from the side.")
                    .appFont(.bodySmall)
                    .foregroundStyle(Theme.onSurfaceVariant)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 24)
                    .padding(.top, 8)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                    ForEach(products) { product in
                        Button {
                            opened = product
                        } label: {
                            ShopImage(url: product.photos[0])
                                .aspectRatio(1, contentMode: .fit)
                                .clipShape(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .modifier(ZoomSource(id: product.id, namespace: zoom))
                        .accessibilityLabel(product.name)
                        .accessibilityIdentifier("NAV-20-photo-\(product.number)")
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
            }
            .background(Theme.background)
            .navigationDestination(item: $opened) { product in
                ZoomedPhoto(product: product)
                    .modifier(ZoomDestination(id: product.id, namespace: zoom))
            }
        }
    }
}

private struct ZoomedPhoto: View {
    let product: Product

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ShopImage(url: product.photos[0])
                .aspectRatio(1, contentMode: .fit)
            Text(product.name)
                .appFont(.headlineSmall)
                .foregroundStyle(Theme.onSurface)
                .padding(.horizontal, 24)
            Text(product.brand)
                .appFont(.bodyMedium)
                .foregroundStyle(Theme.onSurfaceVariant)
                .padding(.horizontal, 24)
            Spacer()
        }
        .background(Theme.background)
        .navigationTitle(product.name)
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("NAV-20-zoomed")
        .screenName("catalog/NAV/NAV-20-zoom/\(product.number)")
    }
}

private struct ZoomSource: ViewModifier {
    let id: Int
    let namespace: Namespace.ID

    func body(content: Content) -> some View {
        if #available(iOS 18, *) {
            content.matchedTransitionSource(id: id, in: namespace)
        } else {
            content
        }
    }
}

private struct ZoomDestination: ViewModifier {
    let id: Int
    let namespace: Namespace.ID

    func body(content: Content) -> some View {
        if #available(iOS 18, *) {
            content.navigationTransition(.zoom(sourceID: id, in: namespace))
        } else {
            content
        }
    }
}
