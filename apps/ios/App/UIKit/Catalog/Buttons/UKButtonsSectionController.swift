import UIKit

/// The UIKit catalog's section "Buttons" (BTN). Not built yet.
final class UKButtonsSectionController: UKSectionController, UKCatalogSection {
    static let code = "BTN"
    static let title = "Buttons"
    static let elementCount = 0
    static let built = false

    required init() {
        super.init(title: Self.title, code: Self.code)
    }
}
