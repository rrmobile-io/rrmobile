import SwiftUI

/// Catalog section OVL: everything drawn over the screen, and mostly outside its view tree.
/// Rows OVL-01 to OVL-14 are shared with Android; OVL-51 to OVL-54 exist in SwiftUI only.
struct OverlaysSectionScreen: View {
    @State private var inspectorShown = false
    @State private var quantity = 1
    @State private var gift = false

    var body: some View {
        SectionPage(title: "Overlays", code: "OVL") {
            Alerts()
            Covers()
            Popovers()
            Menus()
            MenuState()
            Sheets()
            LiveSheets()
            OverlayDatePickers()
            OverlayTimePickers()
            OverlayWheels()
            OverlayTips()
            SystemOverlays()
            ConfirmationDialogs()
            Inspectors(shown: $inspectorShown, quantity: quantity, gift: gift)
            PresentationOptions()
            OldDialogs()
        }
        .inspector(isPresented: $inspectorShown) {
            InspectorContent(shown: $inspectorShown, quantity: $quantity, gift: $gift)
        }
    }
}

extension View {
    /// What the content of a sheet, a cover or a popover needs: it does not take the tint,
    /// the layout direction or the text size from the screen that shows it.
    func presentedInCatalog() -> some View {
        catalogTint().appEnvironment()
    }
}

// MARK: - OVL-01

private struct Alerts: View {
    @State private var one = false
    @State private var two = false
    @State private var three = false
    @State private var field = false
    @State private var listName = ""
    @State private var answer = "none"

    var body: some View {
        Element(id: "OVL-01", title: "alert") {
            FlowLayout(spacing: 8) {
                Button("One button") { one = true }
                    .accessibilityIdentifier("OVL-01-one")
                Button("Two buttons") { two = true }
                    .accessibilityIdentifier("OVL-01-two")
                Button("Three buttons") { three = true }
                    .accessibilityIdentifier("OVL-01-three")
                Button("A text field") { field = true }
                    .accessibilityIdentifier("OVL-01-field")
            }
            .buttonStyle(.bordered)
            Readout("last answer: \(answer)")
        }
        .alert("Order placed", isPresented: $one) {
            Button("OK") { answer = "OK" }
        } message: {
            Text("A title, a message and one button.")
        }
        .alert("Remove this item?", isPresented: $two) {
            Button("Remove", role: .destructive) { answer = "Remove" }
            Button("Cancel", role: .cancel) { answer = "Cancel" }
        } message: {
            Text("One button has the destructive role and one the cancel role.")
        }
        .alert("You have unsaved changes", isPresented: $three) {
            Button("Save") { answer = "Save" }
            Button("Discard", role: .destructive) { answer = "Discard" }
            Button("Keep editing", role: .cancel) { answer = "Keep editing" }
        }
        .alert("Name this list", isPresented: $field) {
            TextField("List name", text: $listName)
            Button("Save") { answer = "Save, \"\(listName)\"" }
            Button("Cancel", role: .cancel) { answer = "Cancel" }
        } message: {
            Text("An alert can hold a text field.")
        }
    }
}

// MARK: - OVL-02

private struct Covers: View {
    var body: some View {
        Element(id: "OVL-02", title: "fullScreenCover") {
            FlowLayout(spacing: 8) {
                CoverButton("A cover", id: "OVL-02-cover") {
                    PromoCover(seeThrough: false)
                }
                CoverButton("A see-through cover", id: "OVL-02-clear") {
                    PromoCover(seeThrough: true)
                        .presentationBackground(.ultraThinMaterial)
                }
            }
        }
    }
}

private struct PromoCover: View {
    let seeThrough: Bool

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "tag.fill")
                .font(.system(size: 56))
                .foregroundStyle(Theme.accent)
            Text("20% off outerwear")
                .appFont(.headlineMedium)
                .foregroundStyle(Theme.onSurface)
            Text(seeThrough
                ? "This cover has a material for a background: the screen under it shows through, blurred."
                : "This cover is the app's own content over the whole screen, the status bar included.")
                .appFont(.bodyMedium)
                .foregroundStyle(Theme.onSurfaceVariant)
                .multilineTextAlignment(.center)
            Button("Close") {
                dismiss()
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("OVL-02-close")
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            if !seeThrough {
                Theme.accentContainer.ignoresSafeArea()
            }
        }
        .accessibilityIdentifier("OVL-02-screen")
        .screenName(seeThrough ? "catalog/OVL/OVL-02-clear" : "catalog/OVL/OVL-02-cover")
    }
}

// MARK: - OVL-03

private struct Popovers: View {
    @State private var kept = false
    @State private var adapted = false

    var body: some View {
        Element(
            id: "OVL-03",
            title: "popover",
            note: "On an iPhone a popover turns into a sheet, unless presentationCompactAdaptation keeps it."
        ) {
            FlowLayout(spacing: 8) {
                Button("Kept as a popover", systemImage: "ruler") {
                    kept = true
                }
                .accessibilityIdentifier("OVL-03-kept")
                .popover(isPresented: $kept, attachmentAnchor: .rect(.bounds), arrowEdge: .top) {
                    SizeGuide()
                        .frame(width: 260)
                        .presentationCompactAdaptation(.popover)
                        .presentedInCatalog()
                }
                Button("Left to the system", systemImage: "ruler") {
                    adapted = true
                }
                .accessibilityIdentifier("OVL-03-adapted")
                .popover(isPresented: $adapted) {
                    SizeGuide()
                        .padding(.top, 16)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                        .presentationDetents([.medium])
                        .presentationDragIndicator(.visible)
                        .presentedInCatalog()
                }
            }
            .buttonStyle(.bordered)
        }
    }
}

private struct SizeGuide: View {
    private let sizes = [("S", "86 to 91 cm"), ("M", "94 to 99 cm"), ("L", "102 to 107 cm")]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Size guide")
                .appFont(.titleMedium)
            ForEach(sizes, id: \.0) { size in
                HStack {
                    Text(size.0)
                        .appFont(.labelLarge)
                    Spacer()
                    Text(size.1)
                        .appFont(.bodyMedium)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(20)
        .accessibilityIdentifier("OVL-03-content")
    }
}

// MARK: - OVL-04

private struct Menus: View {
    @State private var last = "none"

    var body: some View {
        Element(id: "OVL-04", title: "Menu, contextMenu") {
            Caption("Menu: icons, a section with a title, a divider, a submenu and a destructive item")
            Menu {
                Button("Share", systemImage: "square.and.arrow.up") { last = "Share" }
                Button("Save for later", systemImage: "heart") { last = "Save for later" }
                Section("Move to") {
                    Button("Wish list", systemImage: "list.star") { last = "Wish list" }
                    Button("Gift list", systemImage: "gift") { last = "Gift list" }
                }
                Divider()
                Menu("More", systemImage: "ellipsis") {
                    Button("Report a problem", systemImage: "exclamationmark.bubble") { last = "Report a problem" }
                    Button("Copy the link", systemImage: "link") { last = "Copy the link" }
                }
                Button("Remove", systemImage: "trash", role: .destructive) { last = "Remove" }
                    .tint(.red)
            } label: {
                Label("Item actions", systemImage: "ellipsis.circle")
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("OVL-04-menu")

            Caption("contextMenu with a preview: touch and hold the card")
            HStack(spacing: 12) {
                ShopImage(url: DemoImages.product(7))
                    .frame(width: 56, height: 56)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(ShopData.products[6].name)
                        .appFont(.titleSmall)
                        .foregroundStyle(Theme.onSurface)
                    Text(ShopData.products[6].brand)
                        .appFont(.bodySmall)
                        .foregroundStyle(Theme.onSurfaceVariant)
                }
                Spacer()
            }
            .padding(12)
            .background(Theme.surfaceContainer, in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
            .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
            .contextMenu {
                Button("Open", systemImage: "arrow.up.forward.square") { last = "Open" }
                Button("Save for later", systemImage: "heart") { last = "Save for later" }
                Button("Remove", systemImage: "trash", role: .destructive) { last = "Remove" }
                    .tint(.red)
            } preview: {
                ShopImage(url: DemoImages.product(7))
                    .frame(width: 260, height: 320)
            }
            .accessibilityIdentifier("OVL-04-context")
            Readout("last action: \(last)")
        }
    }
}

// MARK: - OVL-05

private struct MenuState: View {
    private enum Sort: String, CaseIterable {
        case newest = "Newest", price = "Price", rating = "Rating"
    }

    @State private var onSale = false
    @State private var inStock = true
    @State private var sort = Sort.newest

    var body: some View {
        Element(id: "OVL-05", title: "State inside a menu", note: "The menu draws a check mark beside what is on and what is picked.") {
            Menu {
                Toggle("On sale", systemImage: "tag", isOn: $onSale)
                Toggle("In stock", systemImage: "shippingbox", isOn: $inStock)
                Picker("Sort by", selection: $sort) {
                    ForEach(Sort.allCases, id: \.self) { sort in
                        Text(sort.rawValue).tag(sort)
                    }
                }
            } label: {
                Label("Filter and sort", systemImage: "line.3.horizontal.decrease.circle")
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("OVL-05-menu")
            Readout("on sale: \(onSale ? "yes" : "no") · in stock: \(inStock ? "yes" : "no") · sort: \(sort.rawValue)")
        }
    }
}

// MARK: - OVL-06

private struct Sheets: View {
    private enum Kind: String, Identifiable {
        case standard, fraction, height

        var id: String { rawValue }

        var detents: Set<PresentationDetent> {
            switch self {
            case .standard: [.medium, .large]
            case .fraction: [.fraction(0.3), .large]
            case .height: [.height(220)]
            }
        }
    }

    @State private var kind: Kind?
    @State private var dismissals = 0

    var body: some View {
        Element(id: "OVL-06", title: "sheet", note: "Drag a sheet by its indicator to the next size, or down to dismiss it.") {
            FlowLayout(spacing: 8) {
                Button("Medium and large") { kind = .standard }
                    .accessibilityIdentifier("OVL-06-standard")
                Button("A fraction, 0.3") { kind = .fraction }
                    .accessibilityIdentifier("OVL-06-fraction")
                Button("A height, 220 points") { kind = .height }
                    .accessibilityIdentifier("OVL-06-height")
            }
            .buttonStyle(.bordered)
            Readout("sheets dismissed: \(dismissals)")
        }
        .sheet(item: $kind) {
            dismissals += 1
        } content: { kind in
            DetentSheet(detents: kind.detents)
                .presentedInCatalog()
        }
    }
}

private struct DetentSheet: View {
    let detents: Set<PresentationDetent>

    @Environment(\.dismiss) private var dismiss
    @State private var current: PresentationDetent

    init(detents: Set<PresentationDetent>) {
        self.detents = detents
        // The smallest one, so the sheet opens low and can be dragged up.
        let first: PresentationDetent = detents.contains(.medium) ? .medium : (detents.first { $0 != .large } ?? .large)
        _current = State(initialValue: first)
    }

    var body: some View {
        VStack(spacing: 12) {
            Text("A sheet")
                .appFont(.titleLarge)
            Readout("at its \(name(current)) size")
            Text("The grey bar above is the drag indicator.")
                .appFont(.bodyMedium)
                .foregroundStyle(.secondary)
            Button("Close") {
                dismiss()
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("OVL-06-close")
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .presentationDetents(detents, selection: $current)
        .presentationDragIndicator(.visible)
        .accessibilityIdentifier("OVL-06-sheet")
        .screenName("catalog/OVL/OVL-06-sheet")
    }

    private func name(_ detent: PresentationDetent) -> String {
        switch detent {
        case .medium: "medium"
        case .large: "large"
        case .fraction(0.3): "0.3 fraction"
        case .height(220): "220 point"
        default: "custom"
        }
    }
}

// MARK: - OVL-07

private struct LiveSheets: View {
    @State private var shown = false
    @State private var taps = 0

    var body: some View {
        Element(
            id: "OVL-07",
            title: "A sheet the screen stays usable under",
            note: "Open the sheet, then use this page under it: scroll, or tap the counter. The sheet cannot be dragged away."
        ) {
            FlowLayout(spacing: 8) {
                Button("Open the sheet") { shown = true }
                    .accessibilityIdentifier("OVL-07-open")
                Button("Count a tap") { taps += 1 }
                    .accessibilityIdentifier("OVL-07-count")
            }
            .buttonStyle(.bordered)
            Readout("taps: \(taps)")
        }
        .sheet(isPresented: $shown) {
            VStack(spacing: 12) {
                Text("Now playing")
                    .appFont(.titleMedium)
                Readout("taps on the page under this sheet: \(taps)")
                Button("Close") { shown = false }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("OVL-07-close")
            }
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .presentationDetents([.height(180), .medium])
            .presentationBackgroundInteraction(.enabled(upThrough: .height(180)))
            .interactiveDismissDisabled()
            .presentationDragIndicator(.visible)
            .accessibilityIdentifier("OVL-07-sheet")
            .presentedInCatalog()
        }
    }
}

// MARK: - OVL-51

private struct ConfirmationDialogs: View {
    @State private var shown = false
    @State private var answer = "none"

    var body: some View {
        Element(id: "OVL-51", title: "confirmationDialog") {
            Button("Empty the bag") { shown = true }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("OVL-51-open")
                .confirmationDialog("Empty the bag?", isPresented: $shown, titleVisibility: .visible) {
                    Button("Remove all 3 items", role: .destructive) { answer = "Remove all" }
                    Button("Move them to my saved items") { answer = "Move to saved" }
                    Button("Cancel", role: .cancel) { answer = "Cancel" }
                } message: {
                    Text("A title, a message, a destructive choice and a plain one.")
                }
            Readout("last answer: \(answer)")
        }
    }
}

// MARK: - OVL-53

private struct PresentationOptions: View {
    @State private var shown = false

    var body: some View {
        Element(id: "OVL-53", title: "Presentation options") {
            Button("A styled sheet") { shown = true }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("OVL-53-open")
        }
        .sheet(isPresented: $shown) {
            StyledSheet()
                .presentedInCatalog()
        }
    }
}

private struct StyledSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var second = false

    var body: some View {
        VStack(spacing: 12) {
            Text("A styled sheet")
                .appFont(.titleLarge)
            Text("presentationCornerRadius of 12, and an ultra-thin material as the presentationBackground.")
                .appFont(.bodyMedium)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("Open a sheet over this sheet") { second = true }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("OVL-53-second")
            Button("Close") { dismiss() }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("OVL-53-close")
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .presentationDetents([.medium, .large])
        .presentationCornerRadius(12)
        .presentationBackground(.ultraThinMaterial)
        .accessibilityIdentifier("OVL-53-sheet")
        .sheet(isPresented: $second) {
            SecondSheet()
                .presentedInCatalog()
        }
    }
}

private struct SecondSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 12) {
            Text("The second sheet")
                .appFont(.titleLarge)
            Text("Two sheets are presented now. iOS 26 hides the first one while this one is up, and shows it again when this one closes. This sheet has a color for a background and, from iOS 18, asks for the fitted presentationSizing, which a wide window follows.")
                .appFont(.bodyMedium)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("Close") { dismiss() }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("OVL-53-second-close")
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .top)
        .presentationDetents([.height(300)])
        .presentationBackground(Theme.accentContainer)
        .modifier(FittedSizing())
        .accessibilityIdentifier("OVL-53-second-sheet")
    }
}

private struct FittedSizing: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 18, *) {
            content.presentationSizing(.fitted)
        } else {
            content
        }
    }
}

// MARK: - OVL-54

private struct OldDialogs: View {
    @State private var sheetShown = false
    @State private var alertShown = false
    @State private var answer = "none"

    var body: some View {
        Element(
            id: "OVL-54",
            title: "actionSheet (deprecated)",
            note: "ActionSheet and Alert gave way to confirmationDialog and the new alert in iOS 15. Older apps still use both."
        ) {
            FlowLayout(spacing: 8) {
                oldDialog(
                    OldDialogModifiers(),
                    kind: .actionSheet,
                    on: AnyView(Button("An ActionSheet") { sheetShown = true }.accessibilityIdentifier("OVL-54-sheet")),
                    isPresented: $sheetShown
                ) { answer = $0 }
                oldDialog(
                    OldDialogModifiers(),
                    kind: .alert,
                    on: AnyView(Button("An Alert") { alertShown = true }.accessibilityIdentifier("OVL-54-alert")),
                    isPresented: $alertShown
                ) { answer = $0 }
            }
            .buttonStyle(.bordered)
            Readout("last answer: \(answer)")
        }
    }
}

private enum OldDialogKind {
    case actionSheet, alert
}

/// The deprecated modifiers are reached through a protocol. A requirement that is not
/// deprecated can be met by a method that is, so the row can show the old API and the build
/// stays free of warnings.
private protocol DeprecatedDialogs {
    associatedtype Result: View
    @MainActor func dialog(
        kind: OldDialogKind,
        on base: AnyView,
        isPresented: Binding<Bool>,
        answer: @escaping (String) -> Void
    ) -> Result
}

private struct OldDialogModifiers: DeprecatedDialogs {
    @available(iOS, deprecated: 15.0, message: "Shown on purpose in catalog row OVL-54.")
    @ViewBuilder
    func dialog(
        kind: OldDialogKind,
        on base: AnyView,
        isPresented: Binding<Bool>,
        answer: @escaping (String) -> Void
    ) -> some View {
        switch kind {
        case .actionSheet:
            base.actionSheet(isPresented: isPresented) {
                ActionSheet(
                    title: Text("Sort the list"),
                    message: Text("An ActionSheet, made with the old API."),
                    buttons: [
                        .default(Text("Newest first")) { answer("Newest first") },
                        .destructive(Text("Clear the list")) { answer("Clear the list") },
                        .cancel { answer("Cancel") },
                    ]
                )
            }
        case .alert:
            base.alert(isPresented: isPresented) {
                Alert(
                    title: Text("Signed out"),
                    message: Text("An Alert, made with the old API."),
                    primaryButton: .default(Text("Sign in again")) { answer("Sign in again") },
                    secondaryButton: .cancel { answer("Cancel") }
                )
            }
        }
    }
}

@MainActor
private func oldDialog<Dialogs: DeprecatedDialogs>(
    _ dialogs: Dialogs,
    kind: OldDialogKind,
    on base: AnyView,
    isPresented: Binding<Bool>,
    answer: @escaping (String) -> Void
) -> Dialogs.Result {
    dialogs.dialog(kind: kind, on: base, isPresented: isPresented, answer: answer)
}
