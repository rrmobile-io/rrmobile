import UIKit

/// The UIKit catalog's section "Layout" (LAY): how UIKit places views, built with constraints,
/// stack views, layout guides and frames set by hand, and the safe area, margins and direction
/// that layout follows.
///
/// Rows LAY-01 to LAY-51 mirror the SwiftUI rows of the same IDs; LAY-U01 to LAY-U03 exist on
/// the UIKit side only. The rows are in the files beside this one, by kind. The safe area needs
/// whole screens, which LAY-13 and LAY-U03 open.
final class UKLayoutSectionController: UKSectionController, UKCatalogSection {
    static let code = "LAY"
    static let title = "Layout"
    static let elementCount = 15
    static let built = true

    static var demos: [String: () -> UIViewController] {
        [
            "LAY-13-edge": { UKLAYEdgeController() },
            "LAY-13-inset": { UKLAYInsetController() },
            "LAY-13-adjust": { UKLAYAdjustController() },
            "LAY-U03-keyboard": { UKLAYKeyboardController() },
        ]
    }

    required init() {
        super.init(title: Self.title, code: Self.code)
    }

    override func buildRows() {
        add(stacking())
        add(sizeDependent())
        add(stacks())
        add(grids())
        add(spacers())
        add(customLayouts())
        add(sizeModifiers())
        add(positionModifiers())
        add(hiddenViews())
        add(safeArea())
        add(layoutDirections())
        add(customContainers())
        add(interfaceBuilderViews())
        add(childrenOutside())
        add(marginsAndKeyboard())
    }
}
