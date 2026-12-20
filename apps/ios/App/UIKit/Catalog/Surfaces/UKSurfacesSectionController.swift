import UIKit

/// The UIKit catalog's section "Surfaces and containers" (SRF): the backgrounds, rows, groups
/// and system surfaces that content sits in, built with UIKit.
///
/// Rows SRF-01 to SRF-55 mirror the SwiftUI rows of the same IDs; SRF-U01 and SRF-U02 exist on
/// the UIKit side only. SRF-02 (GroupBox) is left out: UIKit has no group box, and SRF-01 and
/// SRF-04 show what one draws. The rows are in the files beside this one, by kind.
final class UKSurfacesSectionController: UKSectionController, UKCatalogSection {
    static let code = "SRF"
    static let title = "Surfaces and containers"
    static let elementCount = 15
    static let built = true

    static var demos: [String: () -> UIViewController] {
        [
            "SRF-10-frame": { UKSRFOrdersController() },
            "SRF-51-form": { UKSRFFormController.fromStoryboard() },
        ]
    }

    required init() {
        super.init(title: Self.title, code: Self.code)
    }

    override func buildRows() {
        add(shapedBackgrounds())
        add(listRows())
        add(groupedRows())
        add(dividers())
        add(badges())
        add(symbols())
        add(screenFrame())
        add(dimmedLayers())
        add(formAndSection())
        add(disclosureGroups())
        add(emptyStates())
        add(materials())
        add(liquidGlass())
        add(cellBackgrounds())
        add(backgroundExtension())
    }
}
