import UIKit

/// The UIKit catalog's section "Text input" (INP): every way UIKit takes typed text.
///
/// Text fields in every border style and with every keyboard, return key and content type;
/// secure fields; fields with formats and with decorations of the app's own; text views that
/// grow, scroll and take rich text; search controllers, search bars and tokens; the bar above
/// the keyboard and views in its place; the system's text services and paste control; and a
/// view that takes typing with no text field at all. The recorder sees a field's text as it is
/// typed, and must hide what a secure field holds. Every value in a field is made up.
///
/// Rows INP-01 to INP-53 mirror the SwiftUI section's rows of the same IDs; INP-U01 to INP-U04
/// exist in UIKit only. The two search rows open screens of their own.
final class UKTextInputSectionController: UKSectionController, UKCatalogSection {
    static let code = "INP"
    static let title = "Text input"
    static let elementCount = 19
    static let built = true

    static var demos: [String: () -> UIViewController] { searchDemos }

    required init() {
        super.init(title: Self.title, code: Self.code)
    }

    override func buildRows() {
        add(plainFieldsRow())
        add(formattedFieldsRow())
        add(secureFieldsRow())
        add(decoratedFieldsRow())
        add(keyboardsRow())
        add(multiLineRow())
        add(shownPasswordRow())
        add(contentTypesRow())
        add(keywordCasesRow())
        add(focusRow())
        add(searchFieldsRow())
        add(searchSuggestionsRow())
        add(textEditorRow())
        add(keyboardToolbarRow())
        add(textServicesRow())
        add(searchBarRow())
        add(inputViewRow())
        add(pasteControlRow())
        add(keyInputRow())
    }
}
