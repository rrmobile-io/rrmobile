import UIKit

/// The UIKit catalog's section "Theme and conditions" (THM). Not built yet.
final class UKThemeSectionController: UKSectionController, UKCatalogSection {
    static let code = "THM"
    static let title = "Theme and conditions"
    static let elementCount = 0
    static let built = false

    required init() {
        super.init(title: Self.title, code: Self.code)
    }
}
