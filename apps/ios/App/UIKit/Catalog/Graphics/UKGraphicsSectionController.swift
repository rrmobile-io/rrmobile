import UIKit

/// The UIKit catalog's section "Images and graphics" (GFX). Not built yet.
final class UKGraphicsSectionController: UKSectionController, UKCatalogSection {
    static let code = "GFX"
    static let title = "Images and graphics"
    static let elementCount = 0
    static let built = false

    required init() {
        super.init(title: Self.title, code: Self.code)
    }
}
