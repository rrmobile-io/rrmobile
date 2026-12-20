import UIKit

/// The UIKit catalog's section "Buttons" (BTN): every button UIKit and Apple's frameworks draw.
///
/// Buttons drawn by each configuration and in each size, corner, role and state; icon-only
/// buttons; buttons that stay selected; menus on buttons and pop-up buttons; the segmented
/// control; a touch area larger than the drawing; buttons and controls that draw each state
/// themselves; the system's button types; and the buttons of AuthenticationServices and PassKit,
/// which draw themselves. The recorder sees most of them as views with a title and an image,
/// and the framework buttons as views it cannot look inside.
///
/// Rows BTN-01 to BTN-54 mirror the SwiftUI section's rows of the same IDs; BTN-U01 and BTN-U02
/// exist in UIKit only.
final class UKButtonsSectionController: UKSectionController, UKCatalogSection {
    static let code = "BTN"
    static let title = "Buttons"
    static let elementCount = 13
    static let built = true

    required init() {
        super.init(title: Self.title, code: Self.code)
    }

    override func buildRows() {
        add(configurationsRow())
        add(iconOnlyRow())
        add(toggleButtonsRow())
        add(controlGroupRow())
        add(menuButtonsRow())
        add(segmentedRow())
        add(largerTouchAreaRow())
        add(customButtonsRow())
        add(systemButtonsRow())
        add(repeatRow())
        add(signInWithAppleRow())
        add(stateButtonsRow())
        add(passKitRow())
    }
}
