import CoreText
import UIKit

// Rows TXT-U01 to TXT-U04 of the Text section, which UIKit has and SwiftUI does not: paragraph
// styles, text views that lay text out around a box or across two columns, TextKit 1 beside
// TextKit 2, and text drawn by a layer.

extension UKTextSectionController {
    // MARK: - TXT-U01

    /// The settings of `NSParagraphStyle`, one paragraph each.
    func paragraphStylesRow() -> UKElementRow {
        let row = UKElementRow(id: "TXT-U01", title: "Paragraph styles")
        func paragraph(_ caption: String, _ text: String = UKTXTSamples.longText, _ configure: @escaping (NSMutableParagraphStyle) -> Void) {
            row.caption(caption)
            row.add(UKTXTDynamic.label { traits in
                let style = NSMutableParagraphStyle()
                configure(style)
                return NSAttributedString(string: text, attributes: [
                    .font: UKTXTFonts.preferred(.body, for: traits),
                    .foregroundColor: UIColor.label,
                    .paragraphStyle: style,
                ])
            }, fullWidth: true)
        }
        paragraph("lineSpacing: 12 points between lines") { $0.lineSpacing = 12 }
        paragraph("lineHeightMultiple: 1.5") { $0.lineHeightMultiple = 1.5 }
        paragraph("minimumLineHeight and maximumLineHeight: a fixed line height of 30 points") {
            $0.minimumLineHeight = 30
            $0.maximumLineHeight = 30
        }
        paragraph("paragraphSpacing: 16 points after each paragraph", "Full-grain leather upper.\nStitched cupsole.\nWaxed cotton laces.") {
            $0.paragraphSpacing = 16
        }
        paragraph("firstLineHeadIndent: the first line starts 24 points in") { $0.firstLineHeadIndent = 24 }
        paragraph("headIndent and a tab stop: a hanging list", "•\tFull-grain leather that softens with wear.\n•\tA stitched cupsole that can be resoled.\n•\tWaxed cotton laces in two lengths.") {
            $0.headIndent = 20
            $0.tabStops = [NSTextTab(textAlignment: .natural, location: 20)]
            $0.paragraphSpacing = 4
        }
        paragraph("A right-aligned tab stop: prices in a column", "Linen shirt\t89.00\nWool overshirt\t159.00\nCourt sneaker\t129.00") {
            $0.tabStops = [NSTextTab(textAlignment: .right, location: 230)]
        }
        paragraph("alignment justified, with baseWritingDirection right to left") {
            $0.alignment = .justified
            $0.baseWritingDirection = .rightToLeft
        }
        row.caption("hyphenationFactor 1, then 0, in a narrow column")
        let long = "Hyphenation splits waterproofing, breathability and manufacturer across lines."
        let columns = [Float(1), 0].map { factor in
            let label = UKTXTDynamic.label { traits in
                let style = NSMutableParagraphStyle()
                style.hyphenationFactor = factor
                return NSAttributedString(string: long, attributes: [
                    .font: UKTXTFonts.preferred(.body, for: traits),
                    .foregroundColor: UIColor.label,
                    .paragraphStyle: style,
                ])
            }
            return UKTXTOutline.box(label)
        }
        let pair = UIStackView(columns, axis: .horizontal, spacing: 12, alignment: .top, distribution: .fillEqually)
        pair.widthAnchor.constraint(lessThanOrEqualToConstant: 300).isActive = true
        row.add(pair, fullWidth: false)
        return row
    }

    // MARK: - TXT-U02

    /// Text views that only show text, with the settings of their text container: an inset,
    /// a box the text flows around, the padding of each line, and one text in two columns.
    func textViewsRow() -> UKElementRow {
        let row = UKElementRow(
            id: "TXT-U02",
            title: "Text views that show text",
            note: "None of these can be edited. The two columns are two text views that share one layout manager: the text runs on from the first into the second."
        )
        row.caption("textContainerInset: 16 points on every side")
        let inset = UITextView.ukTXTReadOnly()
        inset.font = .preferredFont(forTextStyle: .body)
        inset.textColor = .label
        inset.text = UKTXTSamples.longText
        inset.textContainerInset = UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16)
        inset.backgroundColor = UKTheme.surfaceContainerHigh
        inset.layer.cornerRadius = Radius.small
        inset.layer.cornerCurve = .continuous
        row.add(inset, fullWidth: true)
        row.caption("exclusionPaths: the text flows around a box")
        row.add(UKTXTExclusionSample(), fullWidth: true)
        row.caption("lineFragmentPadding: the default 5 points, then 0")
        for padding in [CGFloat(5), 0] {
            let view = UITextView.ukTXTReadOnly()
            view.font = .preferredFont(forTextStyle: .body)
            view.textColor = .label
            view.text = "Each line starts \(Int(padding)) points in."
            view.textContainer.lineFragmentPadding = padding
            UKTXTOutline.apply(to: view)
            row.add(view, fullWidth: true)
        }
        row.caption("Two text containers: one text in two columns")
        row.add(UKTXTColumnsSample(), fullWidth: true)
        return row
    }

    // MARK: - TXT-U03

    /// The same text in a text view built on TextKit 1 and one built on TextKit 2.
    func textKitRow() -> UKElementRow {
        let row = UKElementRow(
            id: "TXT-U03",
            title: "TextKit 1 and TextKit 2",
            note: "The two views look alike. The first lays its text out with NSLayoutManager, the second with NSTextLayoutManager."
        )
        let views = [false, true].map { textKit2 in
            let view = UITextView(usingTextLayoutManager: textKit2)
            view.isEditable = false
            view.isScrollEnabled = false
            view.backgroundColor = .clear
            view.font = .preferredFont(forTextStyle: .body)
            view.adjustsFontForContentSizeCategory = true
            view.textColor = .label
            view.text = UKTXTSamples.longText
            view.accessibilityIdentifier = textKit2 ? "TXT-U03-textkit2" : "TXT-U03-textkit1"
            UKTXTOutline.apply(to: view, radius: Radius.small)
            let name = UKCaption(view.textLayoutManager == nil ? "TextKit 1" : "TextKit 2")
            return UIStackView([name, view], spacing: 4)
        }
        row.add(UIStackView(views, axis: .horizontal, spacing: 12, alignment: .top, distribution: .fillEqually), fullWidth: true)
        return row
    }

    // MARK: - TXT-U04

    /// Text that a `CATextLayer` draws: no label and no text view, only a layer with a string.
    func textLayerRow() -> UKElementRow {
        let row = UKElementRow(
            id: "TXT-U04",
            title: "Text in a layer",
            note: "Each line is a CATextLayer in a plain view. The layer has its own font size and colors, set again when the text size or the theme changes."
        )
        row.caption("A plain string, alignmentMode natural")
        row.add(UKTXTLayerSample { layer, _ in
            layer.string = "A plain string in a text layer"
            layer.alignmentMode = .natural
        }, fullWidth: true)
        row.caption("alignmentMode center, then right")
        for mode in [CATextLayerAlignmentMode.center, .right] {
            row.add(UKTXTLayerSample { layer, _ in
                layer.string = "Aligned by the layer"
                layer.alignmentMode = mode
            }, fullWidth: true)
        }
        row.caption("isWrapped, alignmentMode justified")
        row.add(UKTXTLayerSample(wraps: true) { layer, _ in
            layer.string = UKTXTSamples.longText
            layer.isWrapped = true
            layer.alignmentMode = .justified
        }, fullWidth: true)
        row.caption("truncationMode end, then middle")
        for mode in [CATextLayerTruncationMode.end, .middle] {
            row.add(UKTXTLayerSample { layer, _ in
                layer.string = UKTXTSamples.longText
                layer.truncationMode = mode
            }, fullWidth: true)
        }
        row.caption("An attributed string, with Core Text's color key")
        row.add(UKTXTLayerSample { layer, traits in
            let size = layer.fontSize
            let bold = CTFontCreateUIFontForLanguage(.emphasizedSystem, size, nil)
            let regular = CTFontCreateUIFontForLanguage(.system, size, nil)
            let color = NSAttributedString.Key(kCTForegroundColorAttributeName as String)
            let text = NSMutableAttributedString(string: "Bold in the accent", attributes: [
                .font: bold as Any, color: UKTheme.accent.resolvedColor(with: traits).cgColor,
            ])
            text.append(NSAttributedString(string: ", then plain", attributes: [
                .font: regular as Any, color: UKTheme.onSurface.resolvedColor(with: traits).cgColor,
            ]))
            layer.string = text
        }, fullWidth: true)
        row.caption("contentsScale left at 1, not the screen's: the text is blurred")
        row.add(UKTXTLayerSample(screenScale: false) { layer, _ in
            layer.string = "Drawn at one pixel per point"
        }, fullWidth: true)
        return row
    }
}

/// TXT-U02: a text view whose text flows around a box at its leading edge. The box's frame
/// becomes the text container's exclusion path each time the view is laid out.
private final class UKTXTExclusionSample: UIView {
    private let textView = UITextView.ukTXTReadOnly()
    private let box = UIView()
    private let side: CGFloat = 64

    init() {
        super.init(frame: .zero)
        textView.font = .preferredFont(forTextStyle: .body)
        textView.textColor = .label
        textView.text = UKTXTSamples.longText + " " + UKTXTSamples.longText
        textView.accessibilityIdentifier = "TXT-U02-exclusion"
        addSubview(textView)
        textView.pin(to: self)
        box.backgroundColor = UKTheme.accentContainer
        box.layer.cornerRadius = Radius.small
        textView.addSubview(box)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        let leading = effectiveUserInterfaceLayoutDirection == .leftToRight
        let frame = CGRect(x: leading ? 0 : textView.bounds.width - side, y: 0, width: side, height: side)
        box.frame = frame
        let path = UIBezierPath(rect: frame.insetBy(dx: -8, dy: -4))
        if textView.textContainer.exclusionPaths.first?.bounds != path.bounds {
            textView.textContainer.exclusionPaths = [path]
            textView.invalidateIntrinsicContentSize()
        }
    }
}

/// TXT-U02: one text storage, one layout manager and two text containers, each shown by a
/// text view of its own. The text that does not fit the first column runs on into the second.
private final class UKTXTColumnsSample: UIView {
    private let storage = NSTextStorage()
    private let layoutManager = NSLayoutManager()
    private let columns: [UITextView]
    private let height: CGFloat = 150
    private let gap: CGFloat = 12

    init() {
        let containers = [NSTextContainer(), NSTextContainer()]
        for container in containers {
            container.lineFragmentPadding = 0
            layoutManager.addTextContainer(container)
        }
        storage.addLayoutManager(layoutManager)
        columns = containers.map { container in
            let view = UITextView(frame: .zero, textContainer: container)
            view.isEditable = false
            view.isScrollEnabled = false
            view.backgroundColor = .clear
            view.textContainerInset = .zero
            return view
        }
        super.init(frame: .zero)
        for (index, column) in columns.enumerated() {
            column.accessibilityIdentifier = "TXT-U02-column-\(index + 1)"
            addSubview(column)
        }
        heightAnchor.constraint(equalToConstant: height).isActive = true
        UKTXTDynamic.follow(self) { view, traits in
            let text = UKTXTSamples.longText + " Every pair is checked twice before it leaves the workshop, and the box it comes in is made of card that can be used again."
            view.storage.setAttributedString(NSAttributedString(string: text, attributes: [
                .font: UKTXTFonts.preferred(.body, for: traits),
                .foregroundColor: UIColor.label,
            ]))
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        let width = (bounds.width - gap) / 2
        let ordered = effectiveUserInterfaceLayoutDirection == .leftToRight ? columns : columns.reversed()
        for (index, column) in ordered.enumerated() {
            column.frame = CGRect(x: CGFloat(index) * (width + gap), y: 0, width: width, height: height)
            column.textContainer.size = CGSize(width: width, height: height)
        }
    }
}

/// TXT-U04: a plain view that holds one `CATextLayer`. `configure` sets the layer's text; the
/// view sets the font size and the color for the text size and the theme, and its own height.
private final class UKTXTLayerSample: UIView {
    private let textLayer = CATextLayer()
    private let wraps: Bool
    private let screenScale: Bool
    private let configure: (CATextLayer, UITraitCollection) -> Void
    private var height: CGFloat = 22

    init(wraps: Bool = false, screenScale: Bool = true, configure: @escaping (CATextLayer, UITraitCollection) -> Void) {
        self.wraps = wraps
        self.screenScale = screenScale
        self.configure = configure
        super.init(frame: .zero)
        layer.addSublayer(textLayer)
        isAccessibilityElement = true
        restyle()
        registerForTraitChanges([UITraitUserInterfaceStyle.self, UITraitPreferredContentSizeCategory.self, UITraitDisplayScale.self]) { (view: UKTXTLayerSample, _: UITraitCollection) in
            view.restyle()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private var font: UIFont { UKTXTFonts.preferred(.body, for: traitCollection) }

    private func restyle() {
        textLayer.contentsScale = screenScale ? traitCollection.displayScale : 1
        textLayer.font = CTFontCreateUIFontForLanguage(.system, font.pointSize, nil)
        textLayer.fontSize = font.pointSize
        textLayer.foregroundColor = UKTheme.onSurface.resolvedColor(with: traitCollection).cgColor
        configure(textLayer, traitCollection)
        accessibilityLabel = (textLayer.string as? String) ?? (textLayer.string as? NSAttributedString)?.string
        setNeedsLayout()
    }

    override var intrinsicContentSize: CGSize {
        CGSize(width: UIView.noIntrinsicMetric, height: height)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        var needed = ceil(font.lineHeight)
        if wraps, let string = textLayer.string as? String, bounds.width > 0 {
            needed = ceil((string as NSString).boundingRect(
                with: CGSize(width: bounds.width, height: .greatestFiniteMagnitude),
                options: .usesLineFragmentOrigin,
                attributes: [.font: font],
                context: nil
            ).height) + 4
        }
        if abs(needed - height) > 0.5 {
            height = needed
            invalidateIntrinsicContentSize()
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        textLayer.frame = CGRect(x: 0, y: 0, width: bounds.width, height: height)
        CATransaction.commit()
    }
}
