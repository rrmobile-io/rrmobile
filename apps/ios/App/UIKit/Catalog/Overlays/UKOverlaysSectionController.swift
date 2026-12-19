import UIKit

/// The UIKit catalog's section "Overlays" (OVL). Not built yet.
final class UKOverlaysSectionController: UKSectionController, UKCatalogSection {
    static let code = "OVL"
    static let title = "Overlays"
    static let elementCount = 0
    static let built = false

    required init() {
        super.init(title: Self.title, code: Self.code)
    }
}
