import UIKit

/// The UIKit catalog's section "Content with no structure" (PLC). Not built yet.
final class UKUnstructuredSectionController: UKSectionController, UKCatalogSection {
    static let code = "PLC"
    static let title = "Content with no structure"
    static let elementCount = 0
    static let built = false

    required init() {
        super.init(title: Self.title, code: Self.code)
    }
}
