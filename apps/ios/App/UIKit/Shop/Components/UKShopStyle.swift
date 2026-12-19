import UIKit

/// The app's text styles and colors, as the UIKit shop needs them: a font for a view's own traits
/// (a button title), a theme color by name (for the storyboard and the XIB), and colors on layers,
/// which do not follow the theme by themselves.
enum UKShopStyle {
    /// The style's font at the text size of `traits`. A button's title asks with its own traits,
    /// so the title grows with the text size the window sets.
    static func font(_ style: AppTextStyle, for traits: UITraitCollection) -> UIFont {
        UIFontMetrics(forTextStyle: style.uiTextStyle)
            .scaledFont(for: .systemFont(ofSize: style.size, weight: style.uiWeight), compatibleWith: traits)
    }

    /// A symbol at the size of a text style, so it grows with the text size.
    static func symbol(_ name: String, style: UIFont.TextStyle = .body, weight: UIImage.SymbolWeight = .regular, pointSize: CGFloat? = nil) -> UIImage? {
        let configuration: UIImage.SymbolConfiguration
        if let pointSize {
            configuration = UIImage.SymbolConfiguration(pointSize: pointSize, weight: weight)
        } else {
            configuration = UIImage.SymbolConfiguration(textStyle: style).applying(UIImage.SymbolConfiguration(weight: weight))
        }
        return UIImage(systemName: name, withConfiguration: configuration)
    }

    /// A theme color by its name in `UKTheme`, such as "onSurfaceVariant". Unknown names give `onSurface`.
    static func color(named name: String) -> UIColor {
        switch name {
        case "primary": UKTheme.primary
        case "onPrimary": UKTheme.onPrimary
        case "secondary": UKTheme.secondary
        case "onSecondaryContainer": UKTheme.onSecondaryContainer
        case "accent": UKTheme.accent
        case "onAccent": UKTheme.onAccent
        case "onSurfaceVariant": UKTheme.onSurfaceVariant
        case "error": UKTheme.error
        case "outline": UKTheme.outline
        default: UKTheme.onSurface
        }
    }

    /// Sets layer colors now and again whenever the theme changes: a `CGColor` is fixed, so a
    /// border or a shadow would keep the colors of the theme it was made in.
    static func onThemeChange(of view: UIView, _ apply: @escaping @MainActor (UIView) -> Void) {
        apply(view)
        view.registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: UIView, _: UITraitCollection) in
            apply(view)
        }
    }

    /// A text style with digits of one width, so a number that changes does not move. It grows
    /// with the text size, as the style does.
    static func monospacedDigits(_ style: AppTextStyle) -> UIFont {
        UIFontMetrics(forTextStyle: style.uiTextStyle).scaledFont(for: .monospacedDigitSystemFont(ofSize: style.size, weight: style.uiWeight))
    }

    /// Makes the views of a screen follow the direction of the layout they have now. A view
    /// learns that the layout runs right to left when it joins the window, and a label that got
    /// its text before then keeps it on the left, as a symbol that points back keeps pointing
    /// left. Labels take their alignment again, and those symbols are set again.
    ///
    /// With `bar`, the views of a navigation bar first take the direction of the app's layout,
    /// as `UKController` gives it: the back button of a pushed screen is made during the push,
    /// after that, and would point the wrong way.
    static func settleDirection(in view: UIView, bar: Bool = false) {
        if bar {
            let attribute: UISemanticContentAttribute = UKEnvironment.shared.isRightToLeft ? .forceRightToLeft : .unspecified
            if view.semanticContentAttribute == .unspecified || view.semanticContentAttribute == .forceRightToLeft,
               view.semanticContentAttribute != attribute {
                view.semanticContentAttribute = attribute
            }
        }
        if let label = view as? UILabel, label.textAlignment == .natural, let text = label.text, !text.isEmpty, takesTextAgain(label) {
            // Text that is set again starts on the side the label's direction asks for. The
            // app's labels set their letter spacing again with it.
            label.text = nil
            label.text = text
        } else if let imageView = view as? UIImageView, let image = imageView.image, image.flipsForRightToLeftLayoutDirection {
            imageView.image = nil
            imageView.image = image
        }
        for subview in view.subviews {
            settleDirection(in: subview, bar: bar)
        }
    }

    /// Whether a label can have its text set again without losing how it looks: the app's
    /// labels, and labels with plain text in one font and one color.
    private static func takesTextAgain(_ label: UILabel) -> Bool {
        if label is UKLabel || label is UKShopStyledLabel { return true }
        guard let text = label.attributedText, text.length > 0 else { return false }
        var range = NSRange()
        let attributes = text.attributes(at: 0, effectiveRange: &range)
        let plainKeys: Set<NSAttributedString.Key> = [.font, .foregroundColor, .paragraphStyle]
        return range.length == text.length && Set(attributes.keys).isSubset(of: plainKeys)
    }

    /// Rounds a view's corners with the continuous curve the SwiftUI side uses.
    static func round(_ view: UIView, _ radius: CGFloat) {
        view.layer.cornerRadius = radius
        view.layer.cornerCurve = .continuous
    }
}

/// A label whose text style and color are set by name, so the storyboard and the XIB can use the
/// app's styles: `styleName` is an `AppTextStyle` ("bodyLarge"), `colorName` a `UKTheme` color
/// ("onSurfaceVariant"). It grows with the text size and spaces its letters as the style asks.
final class UKShopStyledLabel: UILabel {
    @IBInspectable var styleName: String = AppTextStyle.bodyMedium.rawValue {
        didSet { restyle() }
    }

    @IBInspectable var colorName: String = "onSurface" {
        didSet { textColor = UKShopStyle.color(named: colorName) }
    }

    /// Extra space between letters, in points, on top of the style's own.
    @IBInspectable var extraTracking: CGFloat = 0 {
        didSet { applyTracking() }
    }

    var style: AppTextStyle { AppTextStyle(rawValue: styleName) ?? .bodyMedium }

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUp()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setUp()
    }

    private func setUp() {
        adjustsFontForContentSizeCategory = true
        textColor = UKShopStyle.color(named: colorName)
        restyle()
    }

    override var text: String? {
        didSet { applyTracking() }
    }

    private func restyle() {
        font = style.uiFont
        applyTracking()
    }

    private func applyTracking() {
        let kern = style.tracking + extraTracking
        guard kern != 0, let text = super.text, !text.isEmpty else { return }
        // No font in the attributes: the label's own font applies, and grows with the text size.
        super.attributedText = NSAttributedString(string: text, attributes: [.kern: kern])
    }
}
