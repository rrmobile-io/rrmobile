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
        CatalogSection(code: "LAY", title: "Layout", elements: 12, batch: 4),
        CatalogSection(code: "SCR", title: "Lists and scrolling", elements: 19, batch: 4),
        CatalogSection(code: "NAV", title: "Navigation and bars", elements: 13, batch: 4),
        CatalogSection(code: "OVL", title: "Overlays", elements: 16, batch: 5),
        CatalogSection(code: "PRG", title: "Progress and loading", elements: 5, batch: 5),
        CatalogSection(code: "GFX", title: "Images and graphics", elements: 16, batch: 5),
        CatalogSection(code: "ANI", title: "Animation", elements: 10, batch: 5),
        CatalogSection(code: "GES", title: "Gestures and input", elements: 13, batch: 6),
        CatalogSection(code: "PLC", title: "Content with no structure", elements: 13, batch: 6),
        CatalogSection(code: "THM", title: "Theme and conditions", elements: 9, batch: 6),
        CatalogSection(code: "SDK", title: "SDK controls", elements: 7, batch: 6),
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
        default: ContentUnavailableView("Not built yet", systemImage: "hammer")
        }
    }
}
