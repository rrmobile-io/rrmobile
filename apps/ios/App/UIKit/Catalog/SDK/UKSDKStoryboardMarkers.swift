import UIKit

/// SDK-U01: views from a storyboard marked in Interface Builder. Each box in
/// `UKSDKMarkers.storyboard` holds rrweb's class names in its Rr Class field, which a storyboard
/// keeps as the user-defined runtime attribute `rrClass`. The switch under them takes the mask off
/// the second box in code.
extension UKSectionController {
    func storyboardMarkersRow() -> UKElementRow {
        let row = UKElementRow(
            id: "SDK-U01", title: "Markers from a storyboard",
            note: "Five boxes from UKSDKMarkers.storyboard, marked in their Rr Class field. The recording blocks the first and the last, masks the second, shows the third's value and leaves out what is typed in the fourth."
        )
        let scene = UIStoryboard(name: "UKSDKMarkers", bundle: nil).instantiateInitialViewController() ?? UIViewController()
        addChild(scene)
        row.add(scene.view, fullWidth: true)
        scene.didMove(toParent: self)

        let masked = scene.view.descendant(withIdentifier: "SDK-U01-mask")
        let toggle = UISwitch()
        toggle.accessibilityIdentifier = "SDK-U01-unmask-switch"
        toggle.addAction(UIAction { [weak toggle] _ in
            // Off: the box keeps the storyboard's rr-mask. On: the code takes it off, as rrMask(false) does.
            masked?.recordingMarker(toggle?.isOn == true ? .none : .mask)
        }, for: .valueChanged)
        let label = UKLabel("Take rr-mask off the second box in code", style: .bodyMedium)
        let line = UIStackView([label, toggle], axis: .horizontal, spacing: 12, alignment: .center)
        row.add(line, fullWidth: true)
        return row
    }
}

private extension UIView {
    /// The first view inside this one with the accessibility identifier.
    func descendant(withIdentifier identifier: String) -> UIView? {
        if accessibilityIdentifier == identifier { return self }
        for sub in subviews {
            if let found = sub.descendant(withIdentifier: identifier) { return found }
        }
        return nil
    }
}
