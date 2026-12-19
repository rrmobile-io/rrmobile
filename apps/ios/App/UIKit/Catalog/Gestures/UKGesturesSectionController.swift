import UIKit

/// The UIKit catalog's section "Gestures and input" (GES). Not built yet.
final class UKGesturesSectionController: UKSectionController, UKCatalogSection {
    static let code = "GES"
    static let title = "Gestures and input"
    static let elementCount = 0
    static let built = false

    required init() {
        super.init(title: Self.title, code: Self.code)
    }
}
