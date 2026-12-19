import UIKit

/// The UIKit catalog's section "SDK controls" (SDK). Not built yet.
final class UKSDKSectionController: UKSectionController, UKCatalogSection {
    static let code = "SDK"
    static let title = "SDK controls"
    static let elementCount = 0
    static let built = false

    required init() {
        super.init(title: Self.title, code: Self.code)
    }
}
