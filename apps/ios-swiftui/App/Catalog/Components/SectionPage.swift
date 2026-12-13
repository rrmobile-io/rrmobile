import SwiftUI

extension View {
    /// The tint of the catalog's pages: the system's blue, the color a control has in an app
    /// that sets none.
    ///
    /// The app's own tint is ink, which is near-white in the dark theme. The system draws
    /// white on a tint (the label of a prominent button, the knob of a switch), so those
    /// cannot be seen on it. The shop draws its own buttons; the catalog shows the system's.
    /// A sheet or a cover a row presents needs the modifier again, inside `appEnvironment()`.
    func catalogTint() -> some View {
        tint(.blue)
    }
}

/// The frame of one catalog section: the navigation bar and one scrolling column of elements.
///
/// The column sets no text color. A sample that says nothing about its color shows the
/// system's own, which is what a row about a system control must show.
struct SectionPage<Content: View>: View {
    let title: String
    /// The section code, such as "INP". It is the column's accessibility identifier.
    let code: String
    @ViewBuilder var content: Content

    @Environment(AppRouter.self) private var router

    init(title: String, code: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.code = code
        self.content = content()
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    content
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 32)
            }
            .task {
                // "-startRoute catalog/INP/INP-09" opens the section on that row.
                guard let target = router.scrollTarget else { return }
                router.scrollTarget = nil
                try? await Task.sleep(for: .milliseconds(300))
                proxy.scrollTo(target, anchor: .top)
            }
        }
        // Before the toolbar, so that the settings button keeps the app's tint.
        .catalogTint()
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.background)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { SettingsToolbarButton() }
        .accessibilityIdentifier(code)
        .screenName("catalog/\(code)")
    }
}

/// The frame of a screen that one catalog row opens: a row that needs a navigation bar,
/// a search field or a toolbar of its own.
struct DemoPage<Content: View>: View {
    let title: String
    /// The ID of the row that opens the screen, such as "INP-12-always".
    let id: String
    /// Inline for most screens; large for a screen that shows the large title.
    var displayMode: NavigationBarItem.TitleDisplayMode = .inline
    @ViewBuilder var content: Content

    init(
        title: String,
        id: String,
        displayMode: NavigationBarItem.TitleDisplayMode = .inline,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.id = id
        self.displayMode = displayMode
        self.content = content()
    }

    var body: some View {
        content
            // Before the toolbar, so that the settings button keeps the app's tint.
            .catalogTint()
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(displayMode)
            .toolbar { SettingsToolbarButton() }
            .accessibilityIdentifier("\(id)-screen")
            .screenName("catalog/\(id.prefix(3))/\(id)")
    }
}

/// The row that opens a screen of its own.
struct DemoLink: View {
    let title: String
    /// The screen's ID in `CatalogDemos`.
    let id: String

    init(_ title: String, id: String) {
        self.title = title
        self.id = id
    }

    var body: some View {
        NavigationLink(value: AppRoute.demo(id)) {
            HStack {
                Text(title)
                    .appFont(.bodyLarge)
                    .foregroundStyle(Theme.onSurface)
                Spacer()
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.onSurfaceVariant)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(Theme.surfaceContainer, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }
}

/// A `List`, a `Form` or a `TabView` inside the section's column.
///
/// A list has no height of its own inside a scroll view. From iOS 18 the box reads the height
/// of the list's content and takes it; before that, and for content that does not scroll, it
/// uses the height it was given.
struct Embedded<Content: View>: View {
    /// The height in points at the standard text size, used when the content's cannot be read.
    let height: CGFloat
    @ViewBuilder var content: Content

    @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 100
    @State private var measured: CGFloat?

    init(height: CGFloat, @ViewBuilder content: () -> Content) {
        self.height = height
        self.content = content()
    }

    var body: some View {
        // The content sits in an overlay, so its own size never reaches the column: a TabView
        // asks for the whole screen's width, and would make every row of the section that wide.
        Color.clear
            .frame(height: measured ?? height * scale / 100)
            .overlay {
                content
                    .scrollDisabled(true)
                    .scrollContentBackground(.hidden)
                    // A grouped list starts with a tall empty band. A small one is enough here.
                    .contentMargins(.vertical, 8, for: .scrollContent)
                    .modifier(ScrollContentHeight(height: $measured))
            }
            .background(Theme.surfaceContainerLow, in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
            .clipShape(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
    }
}

/// Reports the height of a scroll view's content, with its margins.
private struct ScrollContentHeight: ViewModifier {
    @Binding var height: CGFloat?

    func body(content: Content) -> some View {
        if #available(iOS 18, *) {
            content.onScrollGeometryChange(for: CGFloat.self) { geometry in
                (geometry.contentSize.height + geometry.contentInsets.top + geometry.contentInsets.bottom).rounded(.up)
            } action: { _, new in
                if new > 0 {
                    height = new
                }
            }
        } else {
            content
        }
    }
}
