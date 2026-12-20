import UIKit

/// What a section of the UIKit catalog says about itself. Each section's controller lives in the
/// section's own folder, with the screens its rows open, so a section never edits this file.
protocol UKCatalogSection: UKSectionController {
    /// The section code, such as "TXT". The same as the SwiftUI catalog's.
    static var code: String { get }
    static var title: String { get }
    /// The number of rows the section shows.
    static var elementCount: Int { get }
    /// False while the section is not built yet.
    static var built: Bool { get }
    /// The screens single rows open, by their ID, such as "INP-12-always".
    static var demos: [String: () -> UIViewController] { get }

    init()
}

extension UKCatalogSection {
    static var demos: [String: () -> UIViewController] { [:] }
}

/// The sixteen sections of the UIKit catalog, in the SwiftUI catalog's order.
enum UKCatalogSections {
    struct Info {
        let code: String
        let title: String
        let elements: Int
        let built: Bool
    }

    static let types: [any UKCatalogSection.Type] = [
        UKTextSectionController.self,
        UKTextInputSectionController.self,
        UKButtonsSectionController.self,
        UKSelectionSectionController.self,
        UKSurfacesSectionController.self,
        UKLayoutSectionController.self,
        UKListsSectionController.self,
        UKNavigationSectionController.self,
        UKOverlaysSectionController.self,
        UKProgressSectionController.self,
        UKGraphicsSectionController.self,
        UKAnimationSectionController.self,
        UKGesturesSectionController.self,
        UKUnstructuredSectionController.self,
        UKThemeSectionController.self,
        UKSDKSectionController.self,
    ]

    static var all: [Info] {
        types.map { Info(code: $0.code, title: $0.title, elements: $0.elementCount, built: $0.built) }
    }

    static var elementCount: Int {
        types.reduce(0) { $0 + $1.elementCount }
    }

    /// The screen of a section.
    static func controller(for code: String) -> UIViewController {
        if let type = types.first(where: { $0.code == code }) {
            return type.init()
        }
        return UKNotBuiltController()
    }
}

/// The screens that single catalog rows open, from every section.
enum UKCatalogDemos {
    static var all: [String: () -> UIViewController] {
        types.reduce(into: [:]) { result, type in
            result.merge(type.demos) { first, _ in first }
        }
    }

    static var ids: Set<String> { Set(all.keys) }

    static func controller(for id: String) -> UIViewController {
        all[id]?() ?? UKNotBuiltController()
    }

    private static var types: [any UKCatalogSection.Type] { UKCatalogSections.types }
}

/// Stands in for a screen that is not built yet.
final class UKNotBuiltController: UKController {
    override func viewDidLoad() {
        super.viewDidLoad()
        var configuration = UIContentUnavailableConfiguration.empty()
        configuration.image = UIImage(systemName: "hammer")
        configuration.text = "Not built yet"
        contentUnavailableConfiguration = configuration
    }
}
