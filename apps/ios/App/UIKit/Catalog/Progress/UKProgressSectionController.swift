import UIKit

/// The UIKit catalog's section "Progress and loading" (PRG). Not built yet.
final class UKProgressSectionController: UKSectionController, UKCatalogSection {
    static let code = "PRG"
    static let title = "Progress and loading"
    static let elementCount = 0
    static let built = false

    required init() {
        super.init(title: Self.title, code: Self.code)
    }
}
