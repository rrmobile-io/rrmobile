import CoreText
import UIKit

// Rows TXT-08 to TXT-12 of the Text section: selectable text, fonts and scripts, styles that
// come from the appearance proxy, and the decorations of an attributed string.

extension UKTextSectionController {
    // MARK: - TXT-08

    /// Text the user can select: text views that cannot be edited, around a label, which cannot
    /// be selected.
    func selectionRow() -> UKElementRow {
        let row = UKElementRow(
            id: "TXT-08",
            title: "textSelection",
            note: "Long-press to select. The handles and the edit menu are drawn outside the page."
        )
        func selectable(_ text: String, id: String) -> UITextView {
            let view = UITextView.ukTXTReadOnly()
            view.font = .preferredFont(forTextStyle: .body)
            view.textColor = .label
            view.text = text
            view.accessibilityIdentifier = id
            return view
        }
        row.caption("A selectable text view, a label, and a selectable text view")
        row.add(selectable("This line can be selected.", id: "TXT-08-first"), fullWidth: true)
        row.add(UILabel.ukTXT("This line cannot be selected."), fullWidth: true)
        row.add(selectable("This line can be selected again.", id: "TXT-08-second"), fullWidth: true)
        row.caption("A truncated label, with showsExpansionTextWhenTruncated left as it is")
        row.add(UILabel.ukTXT(UKTXTSamples.longText, lines: 1), fullWidth: true)
        return row
    }

    // MARK: - TXT-10

    /// The system font's designs and widths, fonts named by their name, emoji, and the scripts
    /// that run from right to left or need taller lines.
    func fontsAndScriptsRow() -> UKElementRow {
        let row = UKElementRow(
            id: "TXT-10",
            title: "Fonts and scripts",
            note: "The system's font designs and widths, and two fonts the system has, by name. No font file is bundled."
        )
        func scaled(_ font: UIFont) -> UIFont {
            UIFontMetrics(forTextStyle: .body).scaledFont(for: font)
        }
        func label(_ text: String, _ font: UIFont) -> UILabel {
            let label = UILabel.ukTXT(text)
            label.font = scaled(font)
            return label
        }
        let size = UIFont.preferredFont(forTextStyle: .body, compatibleWith: UITraitCollection(preferredContentSizeCategory: .large)).pointSize
        row.caption("Font designs")
        let designs: [(String, UIFontDescriptor.SystemDesign)] = [
            ("Default design", .default), ("Serif design", .serif), ("Rounded design", .rounded), ("Monospaced design", .monospaced),
        ]
        for (name, design) in designs {
            let base = UIFont.systemFont(ofSize: size)
            let descriptor = base.fontDescriptor.withDesign(design) ?? base.fontDescriptor
            row.add(label(name, UIFont(descriptor: descriptor, size: size)))
        }
        row.caption("Font widths")
        let widths: [(String, UIFont.Width)] = [
            ("Compressed width", .compressed), ("Condensed width", .condensed), ("Standard width", .standard), ("Expanded width", .expanded),
        ]
        for (name, width) in widths {
            row.add(label(name, .systemFont(ofSize: size, weight: .regular, width: width)))
        }
        row.caption("Fonts by name")
        for (name, fontName) in [("Avenir Next, by its name", "AvenirNext-Regular"), ("Didot, by its name", "Didot")] {
            row.add(label(name, UIFont(name: fontName, size: size) ?? .systemFont(ofSize: size)))
        }
        let scripts: [(String, [String])] = [
            ("Emoji", ["New in: 👟 🧢 🧦 🔥 ✅"]),
            ("Right-to-left scripts", ["مرحبا بك في المتجر", "ברוכים הבאים לחנות"]),
            ("Mixed directions in one line", ["Size 42 מידה and مقاس 42 in stock"]),
            ("Chinese, Japanese, Korean", ["运动鞋 / スニーカー / 운동화"]),
            ("Devanagari and Thai: marks above and below the line", ["दुकान में आपका स्वागत है", "ยินดีต้อนรับสู่ร้านค้า"]),
        ]
        for (caption, lines) in scripts {
            row.caption(caption)
            for line in lines {
                row.add(UILabel.ukTXT(line))
            }
        }
        return row
    }

    // MARK: - TXT-11

    /// Labels that set no font or color: both come from the appearance proxy, for the labels
    /// inside one kind of container. The recorder sees only the result on each label.
    func inheritedStyleRow() -> UKElementRow {
        let row = UKElementRow(
            id: "TXT-11",
            title: "Inherited style",
            note: "The labels below set no font or color. Both come from UILabel.appearance(whenContainedInInstancesOf:) for the box around them."
        )
        let proxy = UILabel.appearance(whenContainedInInstancesOf: [UKTXTStyledBox.self])
        proxy.textColor = UKTheme.accent
        let title2 = UIFont.preferredFont(forTextStyle: .title2)
        proxy.font = title2.fontDescriptor.withSymbolicTraits(.traitBold).map { UIFont(descriptor: $0, size: 0) } ?? title2

        let box = UKTXTStyledBox()
        let lines = ["Styled by the appearance proxy", "of the box around them"].map { text in
            let label = UILabel()
            label.text = text
            label.numberOfLines = 0
            label.adjustsFontForContentSizeCategory = true
            return label
        }
        let stack = UIStackView(lines, spacing: 4)
        box.addSubview(stack)
        stack.pin(to: box)
        row.add(box, fullWidth: true)
        return row
    }

    // MARK: - TXT-12

    /// The decorations an attributed string can carry, each on its own line.
    func decorationRow() -> UKElementRow {
        let row = UKElementRow(id: "TXT-12", title: "Text decoration")
        func line(_ caption: String, _ build: @escaping (UITraitCollection) -> NSAttributedString) {
            row.caption(caption)
            row.add(UKTXTDynamic.label(build), fullWidth: true)
        }
        func plain(_ text: String, _ traits: UITraitCollection, _ attributes: [NSAttributedString.Key: Any]) -> NSAttributedString {
            var all: [NSAttributedString.Key: Any] = [.font: UKTXTFonts.preferred(.body, for: traits), .foregroundColor: UIColor.label]
            all.merge(attributes) { $1 }
            return NSAttributedString(string: text, attributes: all)
        }
        line("shadow") { traits in
            let shadow = NSShadow()
            shadow.shadowColor = UKTheme.accent
            shadow.shadowOffset = CGSize(width: 3, height: 3)
            shadow.shadowBlurRadius = 3
            return plain("Drop shadow", traits, [.font: UKTXTFonts.scaled(.systemFont(ofSize: 28, weight: .bold), like: .title1, for: traits), .shadow: shadow])
        }
        line("tracking: space added after every letter") { plain("WIDE TRACKING", $0, [.tracking: 6]) }
        line("kern: space added between letters, ligatures kept") { plain("Wide kerning, office", $0, [.kern: 4]) }
        // A label keeps the height of a plain line and cuts off text moved below it. A text view
        // makes its line tall enough for both offsets.
        row.caption("baselineOffset, in a text view")
        let offsets = UITextView.ukTXTReadOnly(selectable: false)
        UKTXTDynamic.follow(offsets) { view, traits in
            let text = NSMutableAttributedString(attributedString: plain("Raised", traits, [.baselineOffset: 8]))
            text.append(plain(" level ", traits, [:]))
            text.append(plain("lowered", traits, [.baselineOffset: -8]))
            view.attributedText = text
        }
        row.add(offsets, fullWidth: true)
        line("underlineStyle and underlineColor") { traits in
            let styles: [(String, NSUnderlineStyle, UIColor?)] = [
                ("Single", .single, nil), ("double", .double, nil), ("thick", .thick, nil),
                ("dashed", [.single, .patternDash], UKTheme.accent), ("dotted", [.single, .patternDot], UKTheme.accent),
                ("by word only", [.single, .byWord], nil),
            ]
            let text = NSMutableAttributedString()
            for (index, (name, style, color)) in styles.enumerated() {
                if index > 0 { text.append(plain(", ", traits, [:])) }
                var attributes: [NSAttributedString.Key: Any] = [.underlineStyle: style.rawValue]
                if let color { attributes[.underlineColor] = color }
                text.append(plain(name, traits, attributes))
            }
            return text
        }
        line("strikethroughStyle and strikethroughColor") { traits in
            let text = NSMutableAttributedString(attributedString: plain("Struck through", traits, [.strikethroughStyle: NSUnderlineStyle.single.rawValue]))
            text.append(plain(", ", traits, [:]))
            text.append(plain("twice in red", traits, [.strikethroughStyle: NSUnderlineStyle.double.rawValue, .strikethroughColor: UKTheme.error]))
            text.append(plain(", ", traits, [:]))
            text.append(plain("dotted", traits, [.strikethroughStyle: NSUnderlineStyle([.single, .patternDot]).rawValue, .strikethroughColor: UKTheme.error]))
            return text
        }
        line("strokeWidth: positive draws the outline only, negative fills it too") { traits in
            let font = UKTXTFonts.scaled(.systemFont(ofSize: 28, weight: .heavy), like: .title1, for: traits)
            let text = NSMutableAttributedString(attributedString: plain("Outline ", traits, [.font: font, .strokeWidth: 3, .strokeColor: UKTheme.accent]))
            text.append(plain("and fill", traits, [.font: font, .strokeWidth: -3, .strokeColor: UKTheme.accent]))
            return text
        }
        line("obliqueness") { plain("Slanted by obliqueness", $0, [.obliqueness: 0.25]) }
        line("expansion") { traits in
            let text = NSMutableAttributedString(attributedString: plain("Stretched", traits, [.expansion: 0.4]))
            text.append(plain(" and ", traits, [:]))
            text.append(plain("squeezed", traits, [.expansion: -0.3]))
            return text
        }
        line("Small capitals from a font feature: the string stays lower case") { traits in
            let body = UKTXTFonts.preferred(.body, for: traits)
            let features: [[UIFontDescriptor.FeatureKey: Int]] = [[.type: kLowerCaseType, .selector: kLowerCaseSmallCapsSelector]]
            let descriptor = body.fontDescriptor.addingAttributes([.featureSettings: features])
            return plain("made small caps by the font", traits, [.font: UIFont(descriptor: descriptor, size: 0)])
        }
        row.caption("Monospaced digits: both boxes have the same width")
        for number in ["1111.11", "9080.56"] {
            let label = UILabel.ukTXT(number, lines: 1)
            label.font = UIFontMetrics(forTextStyle: .body).scaledFont(for: .monospacedDigitSystemFont(ofSize: 17, weight: .regular))
            row.add(UKTXTOutline.box(label, insets: .zero))
        }
        row.caption("A gradient layer that the text masks")
        row.add(UKTXTGradientText("Gradient text"))
        return row
    }
}

/// The container of TXT-11. The appearance proxy styles the labels inside it.
private final class UKTXTStyledBox: UIView {}

/// TXT-12: a gradient layer whose mask is a label, so the gradient shows only through the
/// letters. A mask is not in the view tree, so the label's font is set here at the view's size.
private final class UKTXTGradientText: UIView {
    private let label = UILabel()

    override class var layerClass: AnyClass { CAGradientLayer.self }

    private var gradient: CAGradientLayer { layer as! CAGradientLayer }

    init(_ text: String) {
        super.init(frame: .zero)
        label.text = text
        gradient.startPoint = CGPoint(x: 0, y: 0.5)
        gradient.endPoint = CGPoint(x: 1, y: 0.5)
        mask = label
        isAccessibilityElement = true
        accessibilityLabel = text
        restyle()
        registerForTraitChanges([UITraitUserInterfaceStyle.self, UITraitPreferredContentSizeCategory.self]) { (view: UKTXTGradientText, _: UITraitCollection) in
            view.restyle()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func restyle() {
        label.font = UKTXTFonts.scaled(.systemFont(ofSize: 28, weight: .bold), like: .title1, for: traitCollection)
        gradient.colors = [UKTheme.accent, UKTheme.onSurface].map { $0.resolvedColor(with: traitCollection).cgColor }
        invalidateIntrinsicContentSize()
        setNeedsLayout()
    }

    override var intrinsicContentSize: CGSize { label.intrinsicContentSize }

    override func layoutSubviews() {
        super.layoutSubviews()
        label.frame = bounds
    }
}
