import UIKit

// What the rows of the Text section share: the sample paragraph, fonts at a view's text size,
// views whose text is built again when the text size changes, and a thin outline that follows
// the theme.

enum UKTXTSamples {
    /// The paragraph most rows show, the same as the SwiftUI section's.
    static let longText =
        "The court sneaker returns in full-grain leather with a stitched cupsole, "
        + "a padded collar and waxed cotton laces. Made in small batches, numbered by hand."
}

enum UKTXTFonts {
    /// A system text style at the text size of `traits`, with traits such as bold or italic.
    static func preferred(_ style: UIFont.TextStyle, _ symbolic: UIFontDescriptor.SymbolicTraits = [], for traits: UITraitCollection) -> UIFont {
        let base = UIFont.preferredFont(forTextStyle: style, compatibleWith: traits)
        guard !symbolic.isEmpty, let descriptor = base.fontDescriptor.withSymbolicTraits(symbolic) else { return base }
        return UIFont(descriptor: descriptor, size: 0)
    }

    /// A font of a fixed size that grows with the text size of `traits`, as a style of the text
    /// size `style` does.
    static func scaled(_ font: UIFont, like style: UIFont.TextStyle = .body, for traits: UITraitCollection) -> UIFont {
        UIFontMetrics(forTextStyle: style).scaledFont(for: font, compatibleWith: traits)
    }
}

enum UKTXTDynamic {
    /// Runs `apply` now, and again each time the view's text size changes.
    ///
    /// An attributed string holds fonts of one size. Building it again for the new size is how
    /// a label, a text view or a layer that shows one follows the text size.
    static func follow<View: UIView>(_ view: View, _ apply: @escaping (View, UITraitCollection) -> Void) {
        apply(view, view.traitCollection)
        view.registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (view: View, _: UITraitCollection) in
            apply(view, view.traitCollection)
        }
    }

    /// A label that shows an attributed string, built for the label's text size.
    static func label(lines: Int = 0, _ build: @escaping (UITraitCollection) -> NSAttributedString) -> UILabel {
        let label = UILabel()
        label.numberOfLines = lines
        follow(label) { label, traits in label.attributedText = build(traits) }
        return label
    }
}

enum UKTXTOutline {
    /// Draws a thin outline around the view in a color of the theme. A layer's border color is a
    /// fixed color, so it is set again when the theme changes.
    static func apply(to view: UIView, color: UIColor = UKTheme.outlineVariant, width: CGFloat = 1, radius: CGFloat = 0) {
        view.layer.borderWidth = width
        view.layer.cornerRadius = radius
        view.layer.cornerCurve = .continuous
        view.layer.borderColor = color.resolvedColor(with: view.traitCollection).cgColor
        view.registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: UIView, _: UITraitCollection) in
            view.layer.borderColor = color.resolvedColor(with: view.traitCollection).cgColor
        }
    }

    /// The view inside an outlined box, with a little space around it.
    static func box(_ content: UIView, insets: NSDirectionalEdgeInsets = NSDirectionalEdgeInsets(top: 4, leading: 4, bottom: 4, trailing: 4)) -> UIView {
        let box = UIView()
        box.addSubview(content)
        content.pin(to: box, insets: insets)
        apply(to: box)
        return box
    }
}

extension UILabel {
    /// A label in a system text style that grows with the text size.
    static func ukTXT(_ text: String, style: UIFont.TextStyle = .body, lines: Int = 0) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .preferredFont(forTextStyle: style)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = lines
        return label
    }
}

extension UITextView {
    /// A text view that only shows text: not editable, not scrolling, with no inset, so it is as
    /// tall as its text and lines up with the labels around it.
    static func ukTXTReadOnly(selectable: Bool = true) -> UITextView {
        let view = UITextView()
        view.isEditable = false
        view.isSelectable = selectable
        view.isScrollEnabled = false
        view.backgroundColor = .clear
        view.textContainerInset = .zero
        view.textContainer.lineFragmentPadding = 0
        view.adjustsFontForContentSizeCategory = true
        return view
    }
}
