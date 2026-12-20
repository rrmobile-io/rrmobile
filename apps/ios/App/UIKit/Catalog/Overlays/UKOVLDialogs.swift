import UIKit

// Rows OVL-01, OVL-51 and OVL-54: the alert, the action sheet and the deprecated dialogs that
// came before them. The alert and the action sheet open from a button and write the answer in a
// line under it.

extension UKOverlaysSectionController {
    // MARK: - OVL-01

    /// `UIAlertController` with the alert style: one, two and three actions, the cancel and
    /// destructive styles, a preferred action, and text fields, one of them secure. The alert
    /// is presented in a window container of its own, not in the screen's view tree.
    func alertsRow() -> UKElementRow {
        let row = UKElementRow(id: "OVL-01", title: "alert")
        let readout = UKReadout("last answer: none")
        let answer: (String) -> Void = { readout.text = "last answer: \($0)" }

        let one = ukButton("One button", id: "OVL-01-one") { [weak self] in
            let alert = UIAlertController(title: "Order placed", message: "A title, a message and one button.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in answer("OK") })
            self?.ukOVLPresent(alert)
        }
        let two = ukButton("Two buttons", id: "OVL-01-two") { [weak self] in
            let alert = UIAlertController(title: "Remove this item?", message: "One button has the destructive role and one the cancel role.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Remove", style: .destructive) { _ in answer("Remove") })
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in answer("Cancel") })
            self?.ukOVLPresent(alert)
        }
        let three = ukButton("Three buttons", id: "OVL-01-three") { [weak self] in
            let alert = UIAlertController(title: "You have unsaved changes", message: "Save is the preferred action: the alert draws it in bold.", preferredStyle: .alert)
            let save = UIAlertAction(title: "Save", style: .default) { _ in answer("Save") }
            alert.addAction(save)
            alert.addAction(UIAlertAction(title: "Discard", style: .destructive) { _ in answer("Discard") })
            alert.addAction(UIAlertAction(title: "Keep editing", style: .cancel) { _ in answer("Keep editing") })
            alert.preferredAction = save
            self?.ukOVLPresent(alert)
        }
        let field = ukButton("A text field", id: "OVL-01-field") { [weak self] in
            let alert = UIAlertController(title: "Name this list", message: "An alert can hold a text field.", preferredStyle: .alert)
            alert.addTextField { field in
                field.placeholder = "List name"
                field.accessibilityIdentifier = "OVL-01-list-name"
            }
            alert.addAction(UIAlertAction(title: "Save", style: .default) { [weak alert] _ in
                answer("Save, \"\(alert?.textFields?.first?.text ?? "")\"")
            })
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in answer("Cancel") })
            self?.ukOVLPresent(alert)
        }
        let secure = ukButton("A secure field", id: "OVL-01-secure") { [weak self] in
            let alert = UIAlertController(title: "Lock this list", message: "Two text fields. The second one is secure: it shows dots for what is typed.", preferredStyle: .alert)
            alert.addTextField { field in
                field.placeholder = "List name"
                field.accessibilityIdentifier = "OVL-01-lock-name"
            }
            alert.addTextField { field in
                field.placeholder = "Code for the list"
                field.isSecureTextEntry = true
                field.accessibilityIdentifier = "OVL-01-lock-code"
            }
            let lock = UIAlertAction(title: "Lock", style: .default) { [weak alert] _ in
                // What was typed in the secure field is not shown, only whether there was any.
                let name = alert?.textFields?.first?.text ?? ""
                let code = alert?.textFields?.last?.text ?? ""
                answer("Lock, \"\(name)\", \(code.isEmpty ? "no code" : "a code")")
            }
            alert.addAction(lock)
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in answer("Cancel") })
            alert.preferredAction = lock
            self?.ukOVLPresent(alert)
        }
        row.add(UKOVLFlowRow([one, two, three, field, secure]), fullWidth: true)
        row.add(readout)
        return row
    }

    // MARK: - OVL-51

    /// `UIAlertController` with the action sheet style. On an iPad it is a popover, so it
    /// must be anchored on the button that opens it.
    func actionSheetRow() -> UKElementRow {
        let row = UKElementRow(id: "OVL-51", title: "confirmationDialog")
        let readout = UKReadout("last answer: none")
        let answer: (String) -> Void = { readout.text = "last answer: \($0)" }
        let button = ukButton("Empty the bag", id: "OVL-51-open") {}
        button.addAction(UIAction { [weak self, weak button] _ in
            let sheet = UIAlertController(title: "Empty the bag?", message: "A title, a message, a destructive choice and a plain one.", preferredStyle: .actionSheet)
            sheet.addAction(UIAlertAction(title: "Remove all 3 items", style: .destructive) { _ in answer("Remove all") })
            sheet.addAction(UIAlertAction(title: "Move them to my saved items", style: .default) { _ in answer("Move to saved") })
            sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in answer("Cancel") })
            sheet.popoverPresentationController?.sourceView = button
            self?.ukOVLPresent(sheet)
        }, for: .primaryActionTriggered)
        row.add(button)
        row.add(readout)
        return row
    }

    // MARK: - OVL-54

    /// `UIAlertView` and `UIActionSheet`, deprecated since iOS 9 and iOS 8.3. They are shown
    /// only as a note: in an app with scenes, as this one is, `UIAlertView` stops the app with
    /// an exception ("unavailable for UIScene based applications") and `UIActionSheet` shows
    /// nothing. Only an app without scenes can still open them.
    func oldDialogsRow() -> UKElementRow {
        UKElementRow(
            id: "OVL-54",
            title: "actionSheet (deprecated)",
            note: "UIAlertView and UIActionSheet gave way to UIAlertController in iOS 8. They cannot be shown here: in an app "
                + "with scenes, as this one is, UIAlertView stops the app with an exception and UIActionSheet shows nothing. "
                + "OVL-01 and OVL-51 show the alert controller that replaced them."
        )
    }
}
