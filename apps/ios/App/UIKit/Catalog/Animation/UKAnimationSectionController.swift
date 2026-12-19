import UIKit

/// The UIKit catalog's section "Animation" (ANI). Not built yet.
final class UKAnimationSectionController: UKSectionController, UKCatalogSection {
    static let code = "ANI"
    static let title = "Animation"
    static let elementCount = 0
    static let built = false

    required init() {
        super.init(title: Self.title, code: Self.code)
    }
}
