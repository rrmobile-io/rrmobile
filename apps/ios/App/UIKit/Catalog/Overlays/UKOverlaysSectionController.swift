import UIKit

/// The UIKit catalog's section "Overlays" (OVL): everything drawn over the screen, and mostly
/// outside its view tree. Alerts, covers, popovers, menus, sheets, pickers, tips, the system's
/// own screens, presentation styles, the deprecated dialogs, a second window, a toast, the edit
/// menu, a calendar and a popover with a background of its own.
///
/// Rows OVL-01 to OVL-54 mirror the SwiftUI section's rows; OVL-U01 to OVL-U05 are UIKit only.
/// Most of what these rows show is not in the screen's view tree: a presented controller has a
/// container view of its own in the window, a second window is beside the first, and the system
/// draws its pickers and the share sheet in another process.
final class UKOverlaysSectionController: UKSectionController, UKCatalogSection {
    static let code = "OVL"
    static let title = "Overlays"
    static let elementCount = 21
    static let built = true

    /// The objects that rows keep alive while the section shows: delegates of pickers and
    /// dialogs, which the system holds weakly.
    var keep: [AnyObject] = []

    required init() {
        super.init(title: Self.title, code: Self.code)
    }

    override func buildRows() {
        add(alertsRow())
        add(coversRow())
        add(popoversRow())
        add(menusRow())
        add(menuStateRow())
        add(sheetsRow())
        add(liveSheetRow())
        add(datePickersRow())
        add(timePickersRow())
        add(wheelsRow())
        add(tipsRow())
        add(systemOverlaysRow())
        add(actionSheetRow())
        add(inspectorRow())
        add(presentationOptionsRow())
        add(oldDialogsRow())
        add(secondWindowRow())
        add(toastRow())
        add(editMenuRow())
        add(calendarRow())
        add(popoverBackgroundRow())
    }
}
