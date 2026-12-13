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
        CatalogSection(code: "INP", title: "Text input", elements: 15, batch: 3),
        CatalogSection(code: "BTN", title: "Buttons", elements: 11, batch: 3),
        CatalogSection(code: "SEL", title: "Selection controls", elements: 8, batch: 3),
        CatalogSection(code: "SRF", title: "Surfaces and containers", elements: 14, batch: 3),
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
        default: ContentUnavailableView("Not built yet", systemImage: "hammer")
        }
    }
}
