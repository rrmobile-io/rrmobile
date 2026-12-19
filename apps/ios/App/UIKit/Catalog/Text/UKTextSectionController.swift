import UIKit

/// The UIKit catalog's section "Text" (TXT). Not built yet.
final class UKTextSectionController: UKSectionController, UKCatalogSection {
    static let code = "TXT"
    static let title = "Text"
    static let elementCount = 0
    static let built = false

    required init() {
        super.init(title: Self.title, code: Self.code)
    }
}
