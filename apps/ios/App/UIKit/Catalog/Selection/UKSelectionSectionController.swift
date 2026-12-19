import UIKit

/// The UIKit catalog's section "Selection controls" (SEL). Not built yet.
final class UKSelectionSectionController: UKSectionController, UKCatalogSection {
    static let code = "SEL"
    static let title = "Selection controls"
    static let elementCount = 0
    static let built = false

    required init() {
        super.init(title: Self.title, code: Self.code)
    }
}
