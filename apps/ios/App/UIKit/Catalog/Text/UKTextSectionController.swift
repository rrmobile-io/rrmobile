import UIKit

/// The UIKit catalog's section "Text" (TXT): every way UIKit shows text that is not typed.
///
/// Labels in every text style, truncated and shrunk, attributed strings with their decorations
/// and paragraph styles, links and selectable text in text views, attachments, the system's
/// fonts and scripts, styles that come from the appearance proxy, labels that draw themselves,
/// sizes that follow the text size, localized strings, TextKit 1 and 2, and text in a layer.
/// The recorder sees each as a label, a text view or a layer, with the text and the style it
/// can read from it.
///
/// Rows TXT-01 to TXT-56 mirror the SwiftUI section's rows of the same IDs; TXT-U01 to TXT-U04
/// exist in UIKit only. TXT-13 and TXT-53 are left out: the deprecated UIKit text APIs are
/// unavailable in Swift, and UIKit has no redaction.
final class UKTextSectionController: UKSectionController, UKCatalogSection {
    static let code = "TXT"
    static let title = "Text"
    static let elementCount = 19
    static let built = true

    required init() {
        super.init(title: Self.title, code: Self.code)
    }

    override func buildRows() {
        add(typeScaleRow())
        add(truncationRow())
        add(shrinkToFitRow())
        add(attributedRow())
        add(linksRow())
        add(inlineContentRow())
        add(selectionRow())
        add(fontsAndScriptsRow())
        add(inheritedStyleRow())
        add(decorationRow())
        add(selfUpdatingRow())
        add(listContentRow())
        add(customDrawingRow())
        add(scaledSizesRow())
        add(localizedRow())
        add(paragraphStylesRow())
        add(textViewsRow())
        add(textKitRow())
        add(textLayerRow())
    }
}
