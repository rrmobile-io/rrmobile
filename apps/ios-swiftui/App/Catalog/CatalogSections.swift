import SwiftUI

/// One catalog section: its code, its title and the number of its elements.
struct CatalogSection: Identifiable, Hashable {
    let code: String
    let title: String
    let elements: Int
    /// The build batch that adds the section.
    let batch: Int
    /// False while the section is not built yet.
    var built = false

    var id: String { code }
}

enum CatalogSections {
    static let all: [CatalogSection] = [
        CatalogSection(code: "TXT", title: "Text", elements: 17, batch: 0, built: true),
        CatalogSection(code: "INP", title: "Text input", elements: 15, batch: 3, built: true),
        CatalogSection(code: "BTN", title: "Buttons", elements: 11, batch: 3, built: true),
        CatalogSection(code: "SEL", title: "Selection controls", elements: 8, batch: 3, built: true),
        CatalogSection(code: "SRF", title: "Surfaces and containers", elements: 14, batch: 3, built: true),
        CatalogSection(code: "LAY", title: "Layout", elements: 12, batch: 4, built: true),
        CatalogSection(code: "SCR", title: "Lists and scrolling", elements: 19, batch: 4, built: true),
        CatalogSection(code: "NAV", title: "Navigation and bars", elements: 13, batch: 4, built: true),
        CatalogSection(code: "OVL", title: "Overlays", elements: 16, batch: 5, built: true),
        CatalogSection(code: "PRG", title: "Progress and loading", elements: 5, batch: 5, built: true),
        CatalogSection(code: "GFX", title: "Images and graphics", elements: 16, batch: 5, built: true),
        CatalogSection(code: "ANI", title: "Animation", elements: 10, batch: 5, built: true),
        CatalogSection(code: "GES", title: "Gestures and input", elements: 13, batch: 6, built: true),
        CatalogSection(code: "PLC", title: "Content with no structure", elements: 13, batch: 6, built: true),
        CatalogSection(code: "THM", title: "Theme and conditions", elements: 9, batch: 6, built: true),
        CatalogSection(code: "SDK", title: "SDK controls", elements: 7, batch: 6, built: true),
    ]

    static var elementCount: Int {
        all.reduce(0) { $0 + $1.elements }
    }

    /// The screen of a section that is built.
    @ViewBuilder
    static func screen(for code: String) -> some View {
        switch code {
        case "TXT": TextSectionScreen()
        case "INP": TextInputSectionScreen()
        case "BTN": ButtonsSectionScreen()
        case "SEL": SelectionSectionScreen()
        case "SRF": SurfacesSectionScreen()
        case "LAY": LayoutSectionScreen()
        case "SCR": ListsSectionScreen()
        case "NAV": NavigationSectionScreen()
        case "OVL": OverlaysSectionScreen()
        case "PRG": ProgressSectionScreen()
        case "GFX": GraphicsSectionScreen()
        case "ANI": AnimationSectionScreen()
        case "GES": GesturesSectionScreen()
        case "PLC": UnstructuredSectionScreen()
        case "THM": ThemeSectionScreen()
        case "SDK": SDKSectionScreen()
        default: ContentUnavailableView("Not built yet", systemImage: "hammer")
        }
    }
}

/// The screens that single catalog rows open. A row gets a screen of its own when it shows
/// something that belongs to a whole screen: a search field in the navigation bar, a toolbar.
enum CatalogDemos {
    static let ids: Set<String> = [
        "INP-12-always", "INP-12-scroll", "INP-13-suggestions", "INP-13-tokens", "INP-13-presented",
        "SRF-10-frame",
        "LAY-13-edge", "LAY-13-inset", "LAY-13-bar",
        "SCR-01-list", "SCR-01-lazy", "SCR-07-title", "SCR-10-refresh", "SCR-51-styles", "SCR-53-index", "SCR-54-edge",
        "NAV-01-bar", "NAV-02-menu", "NAV-02-principal", "NAV-03-bars", "NAV-04-overflow", "NAV-05-bottom", "NAV-20-zoom",
        "GES-11-edges",
        "PLC-10-site",
        "SDK-07-stress",
    ]

    @ViewBuilder
    static func screen(for id: String) -> some View {
        switch id {
        case "INP-12-always": SearchAlwaysShownDemo()
        case "INP-12-scroll": SearchHiddenWhileScrollingDemo()
        case "INP-13-suggestions": SearchSuggestionsDemo()
        case "INP-13-tokens": SearchTokensDemo()
        case "INP-13-presented": SearchPresentedDemo()
        case "SRF-10-frame": ScreenFrameDemo()
        case "LAY-13-edge": EdgeToEdgeDemo()
        case "LAY-13-inset": SafeAreaInsetDemo()
        case "LAY-13-bar":
            if #available(iOS 26, *) {
                SafeAreaBarDemo()
            } else {
                NeedsNewerSystem(version: "26")
            }
        case "SCR-01-list": ThousandRowListDemo()
        case "SCR-01-lazy": ThousandRowLazyStackDemo()
        case "SCR-07-title": LargeTitleDemo()
        case "SCR-10-refresh": RefreshDemo()
        case "SCR-51-styles": ListStylesDemo()
        case "SCR-53-index":
            if #available(iOS 26, *) {
                SectionIndexDemo()
            } else {
                NeedsNewerSystem(version: "26")
            }
        case "SCR-54-edge":
            if #available(iOS 26, *) {
                ScrollEdgeEffectDemo()
            } else {
                NeedsNewerSystem(version: "26")
            }
        case "NAV-01-bar": NavigationBarDemo()
        case "NAV-02-menu": TitleMenuDemo()
        case "NAV-02-principal": PrincipalTitleDemo()
        case "NAV-03-bars": ReactingBarsDemo()
        case "NAV-04-overflow": ToolbarOverflowDemo()
        case "NAV-05-bottom": BottomBarDemo()
        case "NAV-20-zoom": ZoomTransitionDemo()
        case "GES-11-edges": SystemGestureAreasDemo()
        case "PLC-10-site": WebsiteDemo()
        case "SDK-07-stress": StressTestDemo()
        default: ContentUnavailableView("Not built yet", systemImage: "hammer")
        }
    }
}
