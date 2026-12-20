import UIKit

// Row NAV-U02: a flow of three screens from UKNAVFlow.storyboard, joined by a show segue, a
// present-modally segue and unwind segues. Storyboards build the screens of many UIKit apps;
// the recorder sees the same views as from code, made by `init(coder:)` instead.

/// The first screen of the flow, and where every unwind segue lands.
final class UKNAVFlowStartController: UKController {
    @IBOutlet private var readout: UILabel!

    /// The flow's first screen, as the storyboard makes it.
    static func make() -> UIViewController {
        UIStoryboard(name: "UKNAVFlow", bundle: nil).instantiateInitialViewController() ?? UKNotBuiltController()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        screenName = "uikit/catalog/NAV/NAV-U02-flow"
        view.accessibilityIdentifier = "NAV-U02-flow-screen"
        view.tintColor = .systemBlue
        navigationItem.largeTitleDisplayMode = .never
        readout.font = UIFontMetrics(forTextStyle: .footnote).scaledFont(for: .monospacedSystemFont(ofSize: 13, weight: .regular))
        readout.textColor = UKTheme.onSurfaceVariant
    }

    /// A screen a segue brings in takes the catalog's blue, as the screens of rows do.
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        super.prepare(for: segue, sender: sender)
        segue.destination.ukOVLPresentedInCatalog()
    }

    /// The unwind segues' action. UIKit finds it by its selector, `ukNAVUnwindToStart:`, on the
    /// screens below the one that unwinds, pops or dismisses down to this one, and calls it.
    @IBAction func ukNAVUnwindToStart(_ segue: UIStoryboardSegue) {
        let name = segue.identifier ?? "unnamed"
        if name == "done", let note = (segue.source as? UKNAVFlowNoteController)?.note {
            readout.text = "last unwind: done, note \"\(note)\""
        } else {
            readout.text = "last unwind: \(name)"
        }
    }
}

/// The order the show segue pushes.
final class UKNAVFlowOrderController: UKController {
    override func viewDidLoad() {
        super.viewDidLoad()
        screenName = "uikit/catalog/NAV/NAV-U02-flow/order"
        view.accessibilityIdentifier = "NAV-U02-order"
        navigationItem.largeTitleDisplayMode = .never
    }
}

/// The gift note the present-modally segue opens as a sheet, in a navigation controller of
/// the storyboard's own. Cancel and Done are its bar items, each with an unwind segue.
final class UKNAVFlowNoteController: UKController {
    @IBOutlet private var noteField: UITextField!
    @IBOutlet private var cancelItem: UIBarButtonItem!
    @IBOutlet private var doneItem: UIBarButtonItem!

    var note: String { noteField.text ?? "" }

    override func viewDidLoad() {
        // The bar's trailing place holds Done, so the sheet has no settings button.
        showsSettingsButton = false
        super.viewDidLoad()
        screenName = "uikit/catalog/NAV/NAV-U02-flow/note"
        view.accessibilityIdentifier = "NAV-U02-note-screen"
        cancelItem.accessibilityIdentifier = "NAV-U02-cancel"
        doneItem.accessibilityIdentifier = "NAV-U02-done"
        if #available(iOS 26, *) {
            doneItem.style = .prominent
        }
        doneItem.tintColor = .systemBlue
        noteField.backgroundColor = UKTheme.surfaceContainerLowest
        noteField.textColor = UKTheme.onSurface
    }
}
