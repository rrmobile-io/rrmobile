import UIKit

// Rows TXT-01 to TXT-06 of the Text section: labels, attributed strings, links and attachments.

extension UKTextSectionController {
    // MARK: - TXT-01

    /// Every text style of UIKit and of the app, the theme's colors and the system's label
    /// colors, and every alignment.
    func typeScaleRow() -> UKElementRow {
        let row = UKElementRow(id: "TXT-01", title: "Text: type scale, color, alignment")
        row.caption("The system's text styles")
        let styles: [(String, UIFont.TextStyle)] = [
            ("largeTitle", .largeTitle), ("title1", .title1), ("title2", .title2), ("title3", .title3),
            ("headline", .headline), ("body", .body), ("callout", .callout), ("subheadline", .subheadline),
            ("footnote", .footnote), ("caption1", .caption1), ("caption2", .caption2),
        ]
        for (name, style) in styles {
            row.add(UILabel.ukTXT(name, style: style, lines: 1))
        }
        row.caption("The app's own scale")
        for style in AppTextStyle.allCases {
            row.add(UKLabel(style.rawValue, style: style, lines: 1))
        }
        row.caption("Colors")
        let colors: [(String, UIColor)] = [
            ("Primary", UKTheme.primary), ("Accent", UKTheme.accent), ("Muted", UKTheme.onSurfaceVariant), ("Error", UKTheme.error),
        ]
        for (name, color) in colors {
            row.add(UKLabel(name, style: .bodyLarge, color: color))
        }
        row.caption("The system's label colors")
        let systemColors: [(String, UIColor)] = [
            ("label", .label), ("secondaryLabel", .secondaryLabel), ("tertiaryLabel", .tertiaryLabel),
            ("quaternaryLabel", .quaternaryLabel), ("placeholderText", .placeholderText), ("link", .link),
        ]
        for (name, color) in systemColors {
            let label = UILabel.ukTXT(name)
            label.textColor = color
            row.add(label)
        }
        row.caption("textAlignment: natural, left, center, right")
        let alignments: [(String, NSTextAlignment)] = [("Natural", .natural), ("Left", .left), ("Center", .center), ("Right", .right)]
        for (name, alignment) in alignments {
            let label = UILabel.ukTXT(name)
            label.textAlignment = alignment
            row.add(label, fullWidth: true)
        }
        row.caption("A paragraph aligned to the center, to the right, then justified")
        for alignment in [NSTextAlignment.center, .right, .justified] {
            let label = UILabel.ukTXT(UKTXTSamples.longText)
            label.textAlignment = alignment
            row.add(label, fullWidth: true)
        }
        return row
    }

    // MARK: - TXT-02

    /// Every line break mode, a limit of one and two lines, and the line break strategies that
    /// decide where a paragraph's lines end.
    func truncationRow() -> UKElementRow {
        let row = UKElementRow(id: "TXT-02", title: "Text: truncation and wrapping")
        let oneLine: [(String, NSLineBreakMode)] = [
            ("One line, cut at the end", .byTruncatingTail),
            ("One line, cut at the start", .byTruncatingHead),
            ("One line, cut in the middle", .byTruncatingMiddle),
            ("One line, clipped by its box", .byClipping),
        ]
        for (caption, mode) in oneLine {
            row.caption(caption)
            let label = UILabel.ukTXT(UKTXTSamples.longText, lines: 1)
            label.lineBreakMode = mode
            row.add(label, fullWidth: true)
        }
        row.caption("Two lines")
        row.add(UILabel.ukTXT(UKTXTSamples.longText, lines: 2), fullWidth: true)
        row.caption("Wrapped at words, with no limit")
        let words = UILabel.ukTXT(UKTXTSamples.longText)
        words.lineBreakMode = .byWordWrapping
        row.add(words, fullWidth: true)
        row.caption("Wrapped at any character")
        let characters = UILabel.ukTXT(UKTXTSamples.longText)
        characters.lineBreakMode = .byCharWrapping
        row.add(characters, fullWidth: true)
        let korean = "운동화는 가벼운 메시 소재로 만들어져 하루 종일 편안하고 비가 오는 날에도 발이 젖지 않습니다."
        row.caption("lineBreakStrategy hangulWordPriority: Korean breaks between words")
        let byWord = UILabel.ukTXT(korean)
        byWord.lineBreakStrategy = .hangulWordPriority
        row.add(byWord, fullWidth: true)
        row.caption("No line break strategy: Korean breaks inside words")
        let anywhere = UILabel.ukTXT(korean)
        anywhere.lineBreakStrategy = []
        row.add(anywhere, fullWidth: true)
        row.caption("lineBreakStrategy pushOut: no single word alone on the last line")
        let pushOut = UILabel.ukTXT(UKTXTSamples.longText)
        pushOut.lineBreakStrategy = .pushOut
        row.add(pushOut, fullWidth: true)
        return row
    }

    // MARK: - TXT-03

    /// A label that shrinks its font to fit its width, in a wide box, a narrow box and a box a
    /// slider narrows; and the tightening of letters before the text is cut.
    func shrinkToFitRow() -> UKElementRow {
        let row = UKElementRow(
            id: "TXT-03",
            title: "Text that shrinks to fit",
            note: "The same sentence at 40 points shrinks to fit a wide box, a narrow box, and a box the slider narrows."
        )
        func fitted() -> UILabel {
            let label = UILabel.ukTXT("Sized to fit", lines: 1)
            label.font = UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: .systemFont(ofSize: 40))
            label.adjustsFontSizeToFitWidth = true
            label.minimumScaleFactor = 0.2
            return label
        }
        row.caption("adjustsFontSizeToFitWidth and minimumScaleFactor")
        row.add(UKTXTOutline.box(fitted()), fullWidth: true)
        let narrow = UKTXTOutline.box(fitted())
        narrow.widthAnchor.constraint(equalToConstant: 120).isActive = true
        row.add(narrow)
        row.caption("A slider narrows the box")
        let narrowing = UKTXTNarrowingBox(UKTXTOutline.box(fitted()))
        row.add(narrowing, fullWidth: true)
        let readout = UKReadout("box width: 100%")
        let slider = UISlider()
        slider.value = 1
        slider.accessibilityIdentifier = "TXT-03-slider"
        slider.accessibilityLabel = "Box width"
        slider.addAction(UIAction { [weak narrowing, weak readout] action in
            guard let slider = action.sender as? UISlider else { return }
            narrowing?.fraction = CGFloat(slider.value)
            readout?.text = "box width: \(Int((narrowing?.fraction ?? 1) * 100))%"
        }, for: .valueChanged)
        row.add(slider, fullWidth: true)
        row.add(readout)
        row.caption("allowsDefaultTighteningForTruncation: the letters move closer before the text is cut")
        for tightens in [true, false] {
            let label = UILabel.ukTXT("Tightened to fit the box", lines: 1)
            label.allowsDefaultTighteningForTruncation = tightens
            let box = UKTXTOutline.box(label, insets: .zero)
            box.widthAnchor.constraint(equalToConstant: 170).isActive = true
            row.add(box)
        }
        return row
    }

    // MARK: - TXT-04

    /// Several styles in one string: an `NSAttributedString` built key by key, the same built
    /// as a Swift `AttributedString`, Markdown, and a styled part inside a sentence.
    func attributedRow() -> UKElementRow {
        let row = UKElementRow(id: "TXT-04", title: "Text: several styles in one string")
        row.caption("NSAttributedString")
        row.add(UKTXTDynamic.label { traits in
            let body = UKTXTFonts.preferred(.body, for: traits)
            let small = UKTXTFonts.preferred(.caption2, for: traits)
            let text = NSMutableAttributedString()
            func add(_ string: String, _ attributes: [NSAttributedString.Key: Any] = [:]) {
                var all: [NSAttributedString.Key: Any] = [.font: body, .foregroundColor: UIColor.label]
                all.merge(attributes) { $1 }
                text.append(NSAttributedString(string: string, attributes: all))
            }
            add("Normal, ")
            add("bold", [.font: UKTXTFonts.preferred(.body, .traitBold, for: traits)])
            add(", ")
            add("italic", [.font: UKTXTFonts.preferred(.body, .traitItalic, for: traits)])
            add(", ")
            add("colored", [.foregroundColor: UKTheme.accent])
            add(", ")
            add("highlighted", [.backgroundColor: UKTheme.accentContainer])
            add(", ")
            add("underlined", [.underlineStyle: NSUnderlineStyle.single.rawValue])
            add(", ")
            add("struck through", [.strikethroughStyle: NSUnderlineStyle.single.rawValue])
            add(", ")
            add("spaced out", [.kern: 4])
            add(", x")
            add("2", [.font: small, .baselineOffset: 6])
            add(" and H")
            add("2", [.font: small, .baselineOffset: -4])
            add("O.")
            return text
        }, fullWidth: true)
        row.caption("AttributedString, with UIKit's attributes")
        row.add(UKTXTDynamic.label { traits in
            var text = AttributedString("Built in Swift: ")
            text.uiKit.font = UKTXTFonts.preferred(.body, for: traits)
            var accent = AttributedString("accent")
            accent.uiKit.font = UKTXTFonts.preferred(.body, .traitBold, for: traits)
            accent.uiKit.foregroundColor = UKTheme.accent
            var muted = AttributedString(" and muted.")
            muted.uiKit.font = UKTXTFonts.preferred(.body, for: traits)
            muted.uiKit.foregroundColor = UKTheme.onSurfaceVariant
            return NSAttributedString(text + accent + muted)
        }, fullWidth: true)
        row.caption("Markdown, with its intents turned into fonts")
        row.add(UKTXTDynamic.label { traits in
            UKTXTMarkdown.render("Normal, **bold**, *italic*, ~~struck through~~ and `code`.", traits: traits)
        }, fullWidth: true)
        row.caption("A styled part inside a sentence")
        row.add(UKTXTDynamic.label { traits in
            let body = UKTXTFonts.preferred(.body, for: traits)
            let text = NSMutableAttributedString(string: "Total ", attributes: [.font: body, .foregroundColor: UIColor.label])
            text.append(NSAttributedString(string: "129.00", attributes: [.font: UKTXTFonts.preferred(.body, .traitBold, for: traits), .foregroundColor: UKTheme.accent]))
            text.append(NSAttributedString(string: " today, ", attributes: [.font: body, .foregroundColor: UIColor.label]))
            text.append(NSAttributedString(string: "was 159.00", attributes: [.font: body, .foregroundColor: UIColor.label, .strikethroughStyle: NSUnderlineStyle.single.rawValue]))
            text.append(NSAttributedString(string: ".", attributes: [.font: body, .foregroundColor: UIColor.label]))
            return text
        }, fullWidth: true)
        return row
    }

    // MARK: - TXT-05

    /// Links in a text view that cannot be edited: link attributes, the view's link style, and
    /// numbers, addresses and dates the system finds by itself. A tap is caught: nothing opens.
    func linksRow() -> UKElementRow {
        let row = UKElementRow(
            id: "TXT-05",
            title: "Text: links",
            note: "Tapping a link updates the line below. Nothing is opened, and a long press shows no menu."
        )
        row.add(UKTXTLinksSample(), fullWidth: true)
        return row
    }

    // MARK: - TXT-06

    /// Pictures inside a line of text: symbols, and a picture of the app's, as text attachments.
    func inlineContentRow() -> UKElementRow {
        let row = UKElementRow(id: "TXT-06", title: "Text: inline content")
        row.caption("A symbol, with NSTextAttachment(image:)")
        row.add(UKTXTDynamic.label { traits in
            let font = UKTXTFonts.preferred(.body, for: traits)
            let text = NSMutableAttributedString(string: "Adjust your fit ", attributes: [.font: font])
            if let symbol = UIImage(systemName: "slider.horizontal.3") {
                text.append(NSAttributedString(attachment: NSTextAttachment(image: symbol)))
            }
            text.append(NSAttributedString(string: " in settings at any time.", attributes: [.font: font]))
            return text
        }, fullWidth: true)
        row.caption("A symbol in the text's color, the accent")
        row.add(UKTXTDynamic.label { traits in
            let font = UKTXTFonts.preferred(.body, for: traits)
            let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: UKTheme.accent]
            let text = NSMutableAttributedString(string: "Rated ", attributes: attributes)
            if let star = UIImage(systemName: "star.fill") {
                let attachment = NSAttributedString(attachment: NSTextAttachment(image: star))
                let tinted = NSMutableAttributedString(attributedString: attachment)
                tinted.addAttributes(attributes, range: NSRange(location: 0, length: tinted.length))
                text.append(tinted)
            }
            text.append(NSAttributedString(string: " 4.8 by 212 people.", attributes: attributes))
            return text
        }, fullWidth: true)
        row.caption("A picture of the app's, as tall as the line")
        row.add(UKTXTDynamic.label { traits in
            let font = UKTXTFonts.preferred(.body, for: traits)
            let text = NSMutableAttributedString(string: "Checked by the shop ", attributes: [.font: font])
            let attachment = NSTextAttachment()
            attachment.image = UIImage(named: "CatalogBadge")
            attachment.bounds = CGRect(x: 0, y: font.descender, width: font.lineHeight, height: font.lineHeight)
            text.append(NSAttributedString(attachment: attachment))
            text.append(NSAttributedString(string: " and sent in two days.", attributes: [.font: font]))
            return text
        }, fullWidth: true)
        return row
    }
}

/// The box of TXT-03 that the slider narrows: its content is a fraction of the row's width.
private final class UKTXTNarrowingBox: UIView {
    private let content: UIView
    private var width: NSLayoutConstraint?

    /// From 0.15 to 1: the part of the row's width the box takes.
    var fraction: CGFloat = 1 {
        didSet { updateWidth() }
    }

    init(_ content: UIView) {
        self.content = content
        super.init(frame: .zero)
        addSubview(content)
        content.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: topAnchor),
            content.bottomAnchor.constraint(equalTo: bottomAnchor),
            content.leadingAnchor.constraint(equalTo: leadingAnchor),
        ])
        updateWidth()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func updateWidth() {
        width?.isActive = false
        width = content.widthAnchor.constraint(equalTo: widthAnchor, multiplier: max(0.15, min(1, fraction)))
        width?.isActive = true
    }
}

/// Markdown parsed by `AttributedString(markdown:)`. The parser marks bold, italic and code as
/// intents, which UIKit does not draw, so each intent is turned into a font here.
enum UKTXTMarkdown {
    static func render(_ markdown: String, traits: UITraitCollection) -> NSAttributedString {
        guard var text = try? AttributedString(markdown: markdown) else {
            return NSAttributedString(string: markdown)
        }
        let body = UKTXTFonts.preferred(.body, for: traits)
        text.uiKit.font = body
        text.uiKit.foregroundColor = .label
        let runs = text.runs.compactMap { run in run.inlinePresentationIntent.map { (run.range, $0) } }
        for (range, intent) in runs {
            var symbolic: UIFontDescriptor.SymbolicTraits = []
            if intent.contains(.stronglyEmphasized) { symbolic.insert(.traitBold) }
            if intent.contains(.emphasized) { symbolic.insert(.traitItalic) }
            if intent.contains(.code) {
                text[range].uiKit.font = UKTXTFonts.scaled(.monospacedSystemFont(ofSize: body.pointSize, weight: .regular), for: traits)
            } else if !symbolic.isEmpty {
                text[range].uiKit.font = UKTXTFonts.preferred(.body, symbolic, for: traits)
            }
            if intent.contains(.strikethrough) {
                text[range].uiKit.strikethroughStyle = .single
            }
        }
        return NSAttributedString(text)
    }
}

/// TXT-05: three text views with links and one link button. Taps on a link run the app's own
/// action, which only reports the link, and a long press shows no menu.
private final class UKTXTLinksSample: UIView, UITextViewDelegate {
    private let readout = UKReadout("Nothing tapped yet")

    init() {
        super.init(frame: .zero)
        let column = UIStackView([], spacing: 4, alignment: .fill)
        addSubview(column)
        column.pin(to: self)

        column.addArrangedSubview(UKCaption("Link attributes, drawn in the view's linkTextAttributes"))
        let markdownLike = textView { traits in
            let font = UKTXTFonts.preferred(.body, for: traits)
            let text = NSMutableAttributedString(string: "Read the ", attributes: [.font: font, .foregroundColor: UIColor.label])
            text.append(NSAttributedString(string: "size guide", attributes: [.font: font, .link: URL(string: "https://example.com/size-guide")!]))
            text.append(NSAttributedString(string: " or the ", attributes: [.font: font, .foregroundColor: UIColor.label]))
            text.append(NSAttributedString(string: "returns policy", attributes: [.font: font, .link: URL(string: "https://example.com/returns")!]))
            text.append(NSAttributedString(string: ".", attributes: [.font: font, .foregroundColor: UIColor.label]))
            return text
        }
        markdownLike.linkTextAttributes = [.foregroundColor: UKTheme.accent]
        markdownLike.accessibilityIdentifier = "TXT-05-links"
        column.addArrangedSubview(markdownLike)

        column.addArrangedSubview(UKCaption("A link with its own underline, in the view's default link color"))
        let underlined = textView { traits in
            let font = UKTXTFonts.preferred(.body, for: traits)
            let text = NSMutableAttributedString(string: "Questions? Open the ", attributes: [.font: font, .foregroundColor: UIColor.label])
            text.append(NSAttributedString(string: "help center", attributes: [
                .font: font,
                .link: URL(string: "https://example.com/help")!,
                .underlineStyle: NSUnderlineStyle.single.rawValue,
            ]))
            text.append(NSAttributedString(string: ".", attributes: [.font: font, .foregroundColor: UIColor.label]))
            return text
        }
        underlined.accessibilityIdentifier = "TXT-05-underlined"
        column.addArrangedSubview(underlined)

        column.addArrangedSubview(UKCaption("dataDetectorTypes: a phone number, an address and a date"))
        let detected = UITextView.ukTXTReadOnly()
        detected.font = .preferredFont(forTextStyle: .body)
        detected.textColor = .label
        detected.dataDetectorTypes = [.phoneNumber, .address, .calendarEvent]
        detected.text = "Call +1 415 555 0142, visit 29 Linden Row, Brightwater, CA 95000, or come by on 14 March 2027 at 10:00."
        detected.delegate = self
        detected.accessibilityIdentifier = "TXT-05-detected"
        column.addArrangedSubview(detected)

        column.addArrangedSubview(UKCaption("A button that stands for a link"))
        var configuration = UIButton.Configuration.plain()
        configuration.title = "Delivery times"
        configuration.baseForegroundColor = UKTheme.accent
        configuration.contentInsets = .zero
        let link = UIButton(configuration: configuration, primaryAction: UIAction { [weak self] _ in
            self?.report(URL(string: "https://example.com/delivery")!)
        })
        link.accessibilityTraits = .link
        link.accessibilityIdentifier = "TXT-05-link-button"
        column.addArrangedSubview(UIStackView([link], alignment: .leading))
        column.addArrangedSubview(readout)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func textView(_ build: @escaping (UITraitCollection) -> NSAttributedString) -> UITextView {
        let view = UITextView.ukTXTReadOnly()
        view.delegate = self
        UKTXTDynamic.follow(view) { view, traits in view.attributedText = build(traits) }
        return view
    }

    private func report(_ url: URL) {
        if url.scheme == "https" {
            readout.text = "Tapped the link to \(url.lastPathComponent)"
        } else {
            readout.text = "Tapped a detected link (\(url.scheme ?? "no scheme"))"
        }
    }

    func textView(_ textView: UITextView, primaryActionFor textItem: UITextItem, defaultAction: UIAction) -> UIAction? {
        guard case .link(let url) = textItem.content else { return nil }
        return UIAction { [weak self] _ in self?.report(url) }
    }

    func textView(_ textView: UITextView, menuConfigurationFor textItem: UITextItem, defaultMenu: UIMenu) -> UITextItem.MenuConfiguration? {
        nil
    }
}
