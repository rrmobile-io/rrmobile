import UIKit

/// The UIKit catalog's section "Surfaces and containers" (SRF). Not built yet.
final class UKSurfacesSectionController: UKSectionController, UKCatalogSection {
    static let code = "SRF"
    static let title = "Surfaces and containers"
    static let elementCount = 0
    static let built = false

    required init() {
        super.init(title: Self.title, code: Self.code)
    }
}
