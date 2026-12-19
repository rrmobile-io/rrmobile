import UIKit

/// The UIKit catalog's section "Navigation and bars" (NAV). Not built yet.
final class UKNavigationSectionController: UKSectionController, UKCatalogSection {
    static let code = "NAV"
    static let title = "Navigation and bars"
    static let elementCount = 0
    static let built = false

    required init() {
        super.init(title: Self.title, code: Self.code)
    }
}
