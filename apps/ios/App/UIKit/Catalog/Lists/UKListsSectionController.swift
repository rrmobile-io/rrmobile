import UIKit

/// The UIKit catalog's section "Lists and scrolling" (SCR). Not built yet.
final class UKListsSectionController: UKSectionController, UKCatalogSection {
    static let code = "SCR"
    static let title = "Lists and scrolling"
    static let elementCount = 0
    static let built = false

    required init() {
        super.init(title: Self.title, code: Self.code)
    }
}
