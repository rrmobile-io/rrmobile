import UIKit

/// The UIKit catalog's section "Progress and loading" (PRG): the views that say how far
/// something is, or that it is still going, built with UIKit and Core Animation.
///
/// Rows PRG-01 to PRG-53 mirror the SwiftUI rows of the same IDs; PRG-U01 exists on the UIKit
/// side only. PRG-52 (a progress view that runs on a timer by itself) is left out: UIKit has
/// none, and PRG-01 covers a bar the app updates. The rows are in UKPRGRows.swift.
final class UKProgressSectionController: UKSectionController, UKCatalogSection {
    static let code = "PRG"
    static let title = "Progress and loading"
    static let elementCount = 5
    static let built = true

    required init() {
        super.init(title: Self.title, code: Self.code)
    }

    override func buildRows() {
        add(linearProgress())
        add(circularProgress())
        add(gauges())
        add(customProgress())
        add(shimmer())
    }
}
