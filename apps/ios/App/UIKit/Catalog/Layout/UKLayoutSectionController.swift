import UIKit

/// The UIKit catalog's section "Layout" (LAY). Not built yet.
final class UKLayoutSectionController: UKSectionController, UKCatalogSection {
    static let code = "LAY"
    static let title = "Layout"
    static let elementCount = 0
    static let built = false

    required init() {
        super.init(title: Self.title, code: Self.code)
    }
}
