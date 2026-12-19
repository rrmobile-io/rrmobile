import UIKit

/// The UIKit catalog's section "Selection controls" (SEL): the controls that choose a value.
///
/// A checkbox of the app's own, a table with one row ticked, the switch, the slider, pop-up
/// buttons, a wheel and the other pickers, the stepper, the color well and the system's color
/// picker, and the page control. The recorder sees each control's state: on or off, a value,
/// a chosen option.
///
/// Rows SEL-01 to SEL-53 mirror the SwiftUI section's rows of the same IDs; SEL-U01 exists in
/// UIKit only. SEL-54 is left out: UIKit has no switch with a mixed state.
final class UKSelectionSectionController: UKSectionController, UKCatalogSection {
    static let code = "SEL"
    static let title = "Selection controls"
    static let elementCount = 8
    static let built = true

    static var demos: [String: () -> UIViewController] {
        ["SEL-51-link": { UKSELOptionsController() }]
    }

    required init() {
        super.init(title: Self.title, code: Self.code)
    }

    override func buildRows() {
        add(checkboxRow())
        add(inlinePickerRow())
        add(switchesRow())
        add(slidersRow())
        add(pickersRow())
        add(steppersRow())
        add(colorPickersRow())
        add(pageControlRow())
    }
}
