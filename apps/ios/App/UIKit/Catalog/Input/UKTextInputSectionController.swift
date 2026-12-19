import UIKit

/// The UIKit catalog's section "Text input" (INP). Not built yet.
final class UKTextInputSectionController: UKSectionController, UKCatalogSection {
    static let code = "INP"
    static let title = "Text input"
    static let elementCount = 0
    static let built = false

    required init() {
        super.init(title: Self.title, code: Self.code)
    }
}
