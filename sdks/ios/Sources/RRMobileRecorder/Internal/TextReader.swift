import CoreText
import UIKit

/// Turns an attributed string into the text, style, spans and line breaks of a wireframe
/// (specs/platforms/ios.md#text).
enum TextReader {
    /// What a view says about how its text fits its box, beyond what the string says.
    struct Fit: Hashable {
        /// How the text is cut when it does not fit, when the view says so and not the string.
        var truncation: NSLineBreakMode?
        /// The box is as wide as the text was drawn, and not as wide as the room the text was given.
        var measured = false
        /// The view shows only the lines that fit the height of its box.
        var cutsAtHeight = true
        /// Whether the text was cut short, when the view says so itself.
        var cut: Bool?
        /// The letters may move closer together before the text is cut.
        var tightens = false
    }

    /// Fills in `node.text`, the style of the whole text, its spans and its line breaks. The text is the
    /// one the screen showed: a text that was cut short is cut the same way, with its ellipsis. Returns
    /// the string that was shown, with its attributes.
    /// - Parameters:
    ///   - lineLimit: the most lines the text may take, or nil.
    ///   - alignment: the side the lines sit on when the string itself does not say.
    ///   - middle: the view draws its lines in the middle of its height, as a label does.
    @discardableResult
    static func fill(
        _ node: Node, from full: NSAttributedString, lineLimit: Int?, rightToLeft: Bool, alignment: NSTextAlignment? = nil,
        fit: Fit = Fit(), cache: Cache? = nil, middle: Bool = false
    ) -> NSAttributedString? {
        node.text = full.string
        guard full.length > 0 else { return nil }
        let shown = cache?.shown(full, width: node.frame.width, height: node.frame.height, lineLimit: lineLimit, fit: fit)
            ?? TextReader.shown(full, width: node.frame.width, height: node.frame.height, lineLimit: lineLimit, fit: fit)
        let string = shown.string
        node.text = string.string
        // A pattern is matched against the whole text, so a text does not get past it because its end was cut.
        node.wholeText = string.string == full.string ? nil : full.string

        guard let paragraphAlignment = style(node, by: withScaledFonts(string)) else { return nil }
        node.style.textAlign = side(alignment ?? paragraphAlignment ?? .natural, rightToLeft: rightToLeft)
        node.lineBreaks = shown.lineBreaks
        if shown.clipped { node.style.clip = true }
        bars(node)
        // A text the screen showed whole, in the letters of an icon font, has their outlines too.
        if node.wholeText == nil, let text = node.text, isIconLetters(text) {
            let scaled = withScaledFonts(string)
            let (side, clipped) = (node.style.textAlign, node.style.clip)
            node.glyphs = cache?.glyphs(of: scaled, in: node.frame.size, side: side, middle: middle, clipped: clipped)
                ?? glyphs(of: scaled, in: node.frame.size, side: side, middle: middle, clipped: clipped)
        }
        return string
    }

    // MARK: Icon fonts

    /// True when the text has letters and every one is a letter of an icon font: a character of
    /// Unicode's private use areas, which has no meaning of its own and no shape in any font but the
    /// app's (feature spec 009, rule 34).
    static func isIconLetters(_ text: String) -> Bool {
        guard !text.isEmpty else { return false }
        return text.unicodeScalars.allSatisfy {
            (0xE000...0xF8FF).contains($0.value) || (0xF0000...0xFFFFD).contains($0.value) || (0x100000...0x10FFFD).contains($0.value)
        }
    }

    /// The outlines of the letters of an icon, laid out by the system's own text layout in a box of
    /// `size`: each run of letters in one color is a path in that color, where the layout put it. Nil
    /// for any other text, for a letter its font has no shape for, and for outlines too long to record.
    /// - Parameters:
    ///   - side: the side the lines sit on, as the text wireframe says it.
    ///   - middle: the lines are drawn in the middle of the box's height.
    ///   - clipped: the text is cut off at its box, so the drawing stays in it.
    static func glyphs(of string: NSAttributedString, in size: CGSize, side: String?, middle: Bool, clipped: Bool) -> Glyphs? {
        guard size.width > 0, size.height > 0, size.width.isFinite, size.height.isFinite, isIconLetters(string.string) else { return nil }
        let whole = NSRange(location: 0, length: string.length)
        let sided = NSMutableAttributedString(attributedString: string)
        let alignment: NSTextAlignment = side == "center" ? .center : side == "right" ? .right : .left
        string.enumerateAttribute(.paragraphStyle, in: whole) { value, range, _ in
            let paragraph = ((value as? NSParagraphStyle)?.mutableCopy() as? NSMutableParagraphStyle) ?? NSMutableParagraphStyle()
            paragraph.alignment = alignment
            paragraph.lineBreakMode = .byWordWrapping
            sided.addAttribute(.paragraphStyle, value: paragraph, range: range)
        }
        let storage = NSTextStorage(attributedString: sided)
        let layout = NSLayoutManager()
        // A line as wide as the box must not wrap for a fraction of a point. The room that adds is
        // taken off again where the lines sit in the middle or on the right.
        let room: CGFloat = 0.5
        let container = NSTextContainer(size: CGSize(width: size.width + room, height: .greatestFiniteMagnitude))
        container.lineFragmentPadding = 0
        layout.addTextContainer(container)
        storage.addLayoutManager(layout)
        layout.ensureLayout(for: container)
        let down = middle ? (size.height - layout.usedRect(for: container).height) / 2 : 0
        let back = alignment == .center ? room / 2 : alignment == .right ? room : 0

        var runs: [(color: String, path: CGMutablePath)] = []
        var reach = CGRect.null
        for index in 0..<layout.numberOfGlyphs {
            let at = layout.characterIndexForGlyph(at: index)
            // The letter must have a shape in the font the app gave it: one the system draws in
            // another font is not read.
            guard at < string.length, let font = string.attribute(.font, at: at, effectiveRange: nil) as? UIFont else { return nil }
            var units = Array((string.string as NSString).substring(with: (string.string as NSString).rangeOfComposedCharacterSequence(at: at)).utf16)
            var own = [CGGlyph](repeating: 0, count: units.count)
            guard CTFontGetGlyphsForCharacters(font as CTFont, &units, &own, units.count) else { return nil }
            let line = layout.lineFragmentRect(forGlyphAt: index, effectiveRange: nil)
            let place = layout.location(forGlyphAt: index)
            // A glyph's outline has its baseline at 0 and grows upwards.
            var placed = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: line.minX + place.x - back, ty: line.minY + place.y + down)
            guard let outline = CTFontCreatePathForGlyph(font as CTFont, layout.cgGlyph(at: index), &placed) else { return nil }
            let color = (string.attribute(.foregroundColor, at: at, effectiveRange: nil) as? UIColor).flatMap { Colors.hex($0) } ?? "#000000"
            if let last = runs.last, last.color == color {
                last.path.addPath(outline)
            } else {
                let path = CGMutablePath()
                path.addPath(outline)
                runs.append((color, path))
            }
            reach = reach.union(outline.boundingBoxOfPath)
        }
        guard !runs.isEmpty, !reach.isNull, reach.width > 0, reach.height > 0 else { return nil }
        // The drawing's box is the text's, grown where a letter reaches outside it: the replay draws a
        // drawing inside its box only.
        let own = CGRect(origin: .zero, size: size)
        let box = clipped ? own : own.union(reach)
        var moved = CGAffineTransform(translationX: -box.minX, y: -box.minY)
        var paths: [JSONValue] = []
        var length = 0
        for run in runs {
            guard let path = run.path.copy(using: &moved), let data = Pictures.pathData(path) else { return nil }
            length += data.utf8.count
            guard length <= Pictures.longest else { return nil }
            paths.append(["type": "path", "d": .string(data), "fill": .string(run.color)])
        }
        return Glyphs(frame: box, vector: ["width": .number(r2(box.width)), "height": .number(r2(box.height)), "children": .array(paths)])
    }

    /// Fills in a text that was read as the screen showed it, with its lines
    /// (specs/platforms/ios.md#text, rule 11).
    /// - Parameter side: the side its lines sit on, or nil where they do not say.
    static func fill(_ node: Node, shown string: NSAttributedString, lineBreaks: [Int], side: String?, rightToLeft: Bool) {
        node.text = string.string
        guard string.length > 0, style(node, by: string) != nil else { return }
        node.style.textAlign = side ?? TextReader.side(.natural, rightToLeft: rightToLeft)
        node.lineBreaks = lineBreaks
        bars(node)
    }

    /// TextKit, which lays out the text of a text view, puts the font's leading between the lines, as a
    /// label does not. A text style's font has leading, a font made by its size has none
    /// (specs/platforms/ios.md#text, rule 17).
    static func addLeading(to node: Node, of string: NSAttributedString) {
        guard string.length > 0, let font = string.attribute(.font, at: 0, effectiveRange: nil) as? UIFont, font.leading > 0.01 else { return }
        // A line height the paragraph sets, as a multiple or a minimum or maximum, is kept as it is.
        if let paragraph = string.attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle,
           paragraph.lineHeightMultiple > 0 || paragraph.minimumLineHeight > 0 || paragraph.maximumLineHeight > 0 { return }
        node.style.lineHeight = (node.style.lineHeight ?? font.lineHeight) + font.leading
    }

    /// The attribute that draws a part of a text at a smaller scale, as SwiftUI's `textScale(.secondary)` does.
    /// Core Text reads it as it lays the text out.
    static let textScaleKey = NSAttributedString.Key("NSTextScale")

    /// The text with each part drawn at a text scale in the font Core Text draws it in, and without the
    /// scale, which that font holds (specs/platforms/ios.md#text, rule 17).
    static func withScaledFonts(_ string: NSAttributedString) -> NSAttributedString {
        var scaled: [NSRange] = []
        string.enumerateAttribute(textScaleKey, in: NSRange(location: 0, length: string.length)) { value, range, _ in
            if value != nil { scaled.append(range) }
        }
        guard !scaled.isEmpty else { return string }
        let out = NSMutableAttributedString(attributedString: string)
        for run in (CTLineGetGlyphRuns(CTLineCreateWithAttributedString(string)) as? [CTRun]) ?? [] {
            let found = CTRunGetStringRange(run)
            let range = NSRange(location: found.location, length: found.length)
            guard scaled.contains(where: { NSIntersectionRange($0, range).length > 0 }),
                  let font = (CTRunGetAttributes(run) as NSDictionary)[kCTFontAttributeName] as? UIFont else { continue }
            out.addAttribute(.font, value: font, range: range)
        }
        for range in scaled { out.removeAttribute(textScaleKey, range: range) }
        return out
    }

    /// The character SwiftUI draws a word with, as a bar, in a view it shows as a placeholder
    /// (`redacted(reason: .placeholder)`). It is a character of the system font's own.
    static let placeholderBar: Unicode.Scalar = "\u{100BB7}"

    /// A text drawn as placeholder bars is recorded as spaces painted in the text's color: each bar
    /// is an en space and a hair space, as long in UTF-16 as the bar, so every offset stays in place
    /// (specs/platforms/ios.md#text, rule 20).
    static func bars(_ node: Node) {
        guard let text = node.text, text.unicodeScalars.contains(placeholderBar) else { return }
        let paint = Style(backgroundColor: node.style.color ?? "#000000")
        var out = String.UnicodeScalarView()
        var spans: [Span] = []
        var offset = 0
        var start: Int?
        for scalar in text.unicodeScalars {
            if scalar == placeholderBar {
                if start == nil { start = offset }
                out.append("\u{2002}")
                out.append("\u{200A}")
            } else {
                if let from = start { spans.append(Span(start: from, end: offset, style: paint)) }
                start = nil
                out.append(scalar)
            }
            offset += scalar.utf16.count
        }
        if let from = start { spans.append(Span(start: from, end: offset, style: paint)) }
        node.text = String(out)
        node.spans = ((node.spans ?? []) + spans).sorted { $0.start < $1.start }
    }

    /// Gives a text wireframe the style of the whole text and its spans. Returns the side the string
    /// itself says its lines sit on, if it says one, and nil for a string with nothing in it.
    private static func style(_ node: Node, by string: NSAttributedString) -> NSTextAlignment?? {
        var runs: [(range: NSRange, style: Style, link: Bool)] = []
        var paragraphAlignment: NSTextAlignment?
        string.enumerateAttributes(in: NSRange(location: 0, length: string.length)) { attributes, range, _ in
            runs.append((range, style(of: attributes), attributes[.link] != nil))
            if paragraphAlignment == nil, let paragraph = attributes[.paragraphStyle] as? NSParagraphStyle {
                paragraphAlignment = paragraph.alignment
            }
        }
        guard !runs.isEmpty else { return nil }
        let base = TextReader.base(of: runs.map { ($0.style, $0.range.length) })
        let background = node.style
        node.style = base
        node.style.backgroundColor = background.backgroundColor
        node.style.opacity = background.opacity
        node.style.borderWidth = background.borderWidth
        node.style.borderColor = background.borderColor
        node.style.borderRadius = background.borderRadius
        node.style.clip = background.clip
        node.style.shadow = background.shadow
        node.style.transform = background.transform

        var spans: [Span] = []
        for run in runs {
            let difference = difference(from: base, to: run.style)
            if !difference.isEmpty || run.link {
                spans.append(Span(start: run.range.location, end: run.range.location + run.range.length, style: difference, link: run.link))
            }
        }
        node.spans = spans.isEmpty ? nil : spans
        return .some(paragraphAlignment)
    }

    /// The style of a whole text: the style of most of its letters, with only the lines, slant, spacing,
    /// shadow and outline that every part has. A span can add those but not take them away, because
    /// the replay draws the lines of the whole text under every span (specs/format/wireframes.md#spans,
    /// rules 3 and 4).
    static func base(of runs: [(style: Style, length: Int)]) -> Style {
        var totals: [(style: Style, length: Int)] = []
        for run in runs {
            if let index = totals.firstIndex(where: { $0.style == run.style }) {
                totals[index].length += run.length
            } else {
                totals.append(run)
            }
        }
        guard var base = totals.max(by: { $0.length < $1.length })?.style else { return Style() }
        let all = runs.map(\.style)
        func shared<T: Equatable>(_ key: KeyPath<Style, T?>) -> Bool { all.allSatisfy { $0[keyPath: key] == base[keyPath: key] } }
        if !shared(\.textDecoration) || !shared(\.textDecorationStyle) || !shared(\.textDecorationColor) || !shared(\.textDecorationThickness) {
            base.textDecoration = nil
            base.textDecorationStyle = nil
            base.textDecorationColor = nil
            base.textDecorationThickness = nil
        }
        if !shared(\.italic) { base.italic = nil }
        if !shared(\.letterSpacing) { base.letterSpacing = nil }
        if !shared(\.textShadow) { base.textShadow = nil }
        if !shared(\.textStroke) { base.textStroke = nil }
        if !shared(\.fontStretch) { base.fontStretch = nil }
        if !shared(\.fontVariant) { base.fontVariant = nil }
        // A whole text raised or lowered has the shift in its own style (feature spec 008).
        if !shared(\.baselineShift) { base.baselineShift = nil }
        // A highlight is drawn by a span, so the box keeps its own background.
        base.backgroundColor = nil
        return base
    }

    /// The string as it is drawn at a scale: every font, letter spacing and line height times the scale.
    /// With `fontsOnly`, the letter spacing and the line heights stay as they are, and no font is
    /// smaller than `leastSize`: as React Native shrinks a text.
    static func scaled(_ string: NSAttributedString, by scale: CGFloat, fontsOnly: Bool = false, leastSize: CGFloat = 0) -> NSAttributedString {
        guard scale.isFinite, scale > 0, scale != 1 else { return string }
        let out = NSMutableAttributedString(attributedString: string)
        string.enumerateAttributes(in: NSRange(location: 0, length: string.length)) { attributes, range, _ in
            if let font = attributes[.font] as? UIFont {
                out.addAttribute(.font, value: font.withSize(max(font.pointSize * scale, min(leastSize, font.pointSize))), range: range)
            }
            guard !fontsOnly else { return }
            if let kern = attributes[.kern] as? NSNumber, kern.doubleValue != 0 {
                out.addAttribute(.kern, value: NSNumber(value: kern.doubleValue * Double(scale)), range: range)
            }
            if let paragraph = attributes[.paragraphStyle] as? NSParagraphStyle,
               paragraph.minimumLineHeight > 0 || paragraph.maximumLineHeight > 0 || paragraph.lineSpacing != 0,
               let smaller = paragraph.mutableCopy() as? NSMutableParagraphStyle {
                smaller.minimumLineHeight *= scale
                smaller.maximumLineHeight *= scale
                smaller.lineSpacing *= scale
                out.addAttribute(.paragraphStyle, value: smaller, range: range)
            }
        }
        return out
    }

    /// The scale a label draws its one line of text at when it shrinks the text to fit its width
    /// (`adjustsFontSizeToFitWidth`): the scale at which the line is as wide as the label, and never under
    /// `least`. UIKit does not say the scale. Nil for a text that fits as it is.
    static func fittingScale(_ string: NSAttributedString, width: CGFloat, least: CGFloat) -> CGFloat? {
        guard width > 0, width.isFinite, string.length > 0 else { return nil }
        let line = NSMutableAttributedString(attributedString: string)
        line.removeAttribute(.paragraphStyle, range: NSRange(location: 0, length: line.length))
        let typeset = CTLineCreateWithAttributedString(line)
        let natural = CGFloat(CTLineGetTypographicBounds(typeset, nil, nil, nil) - CTLineGetTrailingWhitespaceWidth(typeset))
        guard natural.isFinite, natural > width + 0.5 else { return nil }
        let scale = max(width / natural, min(max(least, 0), 1))
        return scale < 0.999 ? scale : nil
    }

    /// The scale React Native draws a text at that shrinks to fit its box (`adjustsFontSizeToFit`): the
    /// largest at which the whole text is shown on the lines it may take, with no font under
    /// `leastSize`. React Native does not say the scale. Nil for a text that fits as it is.
    static func fittingScale(_ string: NSAttributedString, size: CGSize, lineLimit: Int?, leastSize: CGFloat) -> CGFloat? {
        guard size.width > 0, size.height > 0, size.width.isFinite, size.height.isFinite, string.length > 0 else { return nil }
        var largest: CGFloat = 0
        string.enumerateAttribute(.font, in: NSRange(location: 0, length: string.length)) { value, _, _ in
            if let font = value as? UIFont { largest = max(largest, font.pointSize) }
        }
        guard largest > 0 else { return nil }
        func fits(_ scale: CGFloat) -> Bool {
            let drawn = scaled(string, by: scale, fontsOnly: true, leastSize: leastSize)
            let shown = TextReader.shown(drawn, width: size.width, height: size.height, lineLimit: lineLimit, fit: Fit(truncation: .byTruncatingTail))
            return !shown.clipped && shown.lineBreaks != nil && shown.string.string == drawn.string
        }
        guard !fits(1) else { return nil }
        var low = min(max(leastSize / largest, 1 / 128), 1)
        guard low < 0.999, fits(low) else { return low < 0.999 ? low : nil }
        var high: CGFloat = 1
        // As close as React Native looks: half a hundredth.
        while high - low > 0.005 {
            let middle = (low + high) / 2
            if fits(middle) { low = middle } else { high = middle }
        }
        return low
    }

    static func side(_ alignment: NSTextAlignment, rightToLeft: Bool) -> String {
        switch alignment {
        case .left: return "left"
        case .right: return "right"
        case .center: return "center"
        case .justified: return "justify"
        default: return rightToLeft ? "right" : "left"
        }
    }

    static func style(of attributes: [NSAttributedString.Key: Any]) -> Style {
        var style = Style()
        if let font = attributes[.font] as? UIFont { apply(font, to: &style) }
        if let color = attributes[.foregroundColor] as? UIColor { style.color = Colors.hex(color) }
        // Kerning and tracking both add space after letters.
        let spacing = number(attributes[.kern]) + number(attributes[.tracking])
        if spacing != 0 { style.letterSpacing = spacing }
        let font = attributes[.font] as? UIFont
        decorations(attributes, font: font, into: &style)
        if let background = attributes[.backgroundColor] as? UIColor { style.backgroundColor = Colors.hex(background) }
        if let shadow = attributes[.shadow] as? NSShadow, let color = (shadow.shadowColor as? UIColor).flatMap({ Colors.hex($0) }) {
            style.textShadow = Shadow(color: color, offsetX: shadow.shadowOffset.width, offsetY: shadow.shadowOffset.height, blur: shadow.shadowBlurRadius)
        }
        // The shift is a part of the size the letters are drawn at (feature spec 008, rule 2). With no
        // font there is no size, and the shift is left out.
        let shift = number(attributes[.baselineOffset])
        if shift != 0, let size = font?.pointSize, size > 0 { style.baselineShift = shift / size }
        // A stroke width is a percentage of the font's size: above 0 the letters are only outlined, below 0 filled too.
        let stroke = number(attributes[.strokeWidth])
        if stroke != 0, let size = font?.pointSize {
            let color = (attributes[.strokeColor] as? UIColor).flatMap { Colors.hex($0) } ?? style.color ?? "#000000"
            style.textStroke = TextStroke(width: abs(stroke) / 100 * size, color: color)
            if stroke > 0 { style.color = String((style.color ?? "#000000").prefix(7)) + "00" }
        }
        // Letters slanted by the string are drawn as italic letters.
        if number(attributes[.obliqueness]) != 0 { style.italic = true }
        // Letters stretched by the string. The expansion is the logarithm of the factor.
        let expansion = number(attributes[.expansion])
        if expansion != 0 { style.fontStretch = min(200, max(50, (style.fontStretch ?? 100) * CGFloat(exp(Double(expansion))))) }
        if let paragraph = attributes[.paragraphStyle] as? NSParagraphStyle {
            if let height = lineHeight(of: paragraph, font: font) { style.lineHeight = height }
            if paragraph.paragraphSpacing > 0 { style.paragraphSpacing = paragraph.paragraphSpacing }
            if paragraph.firstLineHeadIndent != 0 { style.textIndent = paragraph.firstLineHeadIndent }
        }
        return style
    }

    private static func number(_ value: Any?) -> CGFloat {
        guard let value = value as? NSNumber, value.doubleValue.isFinite else { return 0 }
        return CGFloat(value.doubleValue)
    }

    /// The distance from one line to the next that a paragraph style sets, or nil when it leaves it to the font.
    static func lineHeight(of paragraph: NSParagraphStyle, font: UIFont?) -> CGFloat? {
        if paragraph.minimumLineHeight > 0, paragraph.minimumLineHeight == paragraph.maximumLineHeight { return paragraph.minimumLineHeight }
        guard let font, paragraph.lineHeightMultiple > 0 || paragraph.lineSpacing > 0 else { return nil }
        var height = font.lineHeight * (paragraph.lineHeightMultiple > 0 ? paragraph.lineHeightMultiple : 1)
        if paragraph.minimumLineHeight > 0 { height = max(height, paragraph.minimumLineHeight) }
        if paragraph.maximumLineHeight > 0 { height = min(height, paragraph.maximumLineHeight) }
        return height + max(0, paragraph.lineSpacing)
    }

    /// The underline and the line through, how they are drawn and in which color. Where both are drawn,
    /// the underline's look is recorded (specs/format/wireframes.md#for-text-and-inputs, rule 2).
    static func decorations(_ attributes: [NSAttributedString.Key: Any], font: UIFont?, into style: inout Style) {
        // The lines React Native draws itself, which it does not give UIKit's attributes (feature spec 010, rule 24).
        if let own = attributes[ReactNativeNames.customDecoration] as? [String: Any],
           case let lines = (own["lines"] as? [String] ?? []).filter({ $0 == "underline" || $0 == "line-through" }), !lines.isEmpty {
            style.textDecoration = lines.joined(separator: " ")
            if let look = own["style"] as? String, ["dotted", "dashed", "wavy", "double"].contains(look) { style.textDecorationStyle = look }
            if let color = own["color"] as? UIColor { style.textDecorationColor = Colors.hex(color) }
            return
        }
        let underline = (attributes[.underlineStyle] as? NSNumber)?.intValue ?? 0
        let strike = (attributes[.strikethroughStyle] as? NSNumber)?.intValue ?? 0
        var lines: [String] = []
        if underline != 0 { lines.append("underline") }
        if strike != 0 { lines.append("line-through") }
        guard !lines.isEmpty else { return }
        style.textDecoration = lines.joined(separator: " ")
        let look = underline != 0 ? underline : strike
        let kind = NSUnderlineStyle(rawValue: look)
        let dot = kind.contains(.patternDot)
        let dash = kind.contains(.patternDash)
        if dot && !dash {
            style.textDecorationStyle = "dotted"
        } else if dot || dash {
            style.textDecorationStyle = "dashed"
        } else if look & 0x0F == NSUnderlineStyle.double.rawValue {
            style.textDecorationStyle = "double"
        }
        if look & 0x0F == NSUnderlineStyle.thick.rawValue, let font {
            style.textDecorationThickness = max(2, CTFontGetUnderlineThickness(font as CTFont) * 2)
        }
        let color = (underline != 0 ? attributes[.underlineColor] : attributes[.strikethroughColor]) as? UIColor
        if let color { style.textDecorationColor = Colors.hex(color) }
    }

    static func apply(_ font: UIFont, to style: inout Style) {
        style.fontSize = font.pointSize
        let descriptor = font.fontDescriptor
        let traits = descriptor.symbolicTraits
        let weight = ((descriptor.object(forKey: .traits) as? [UIFontDescriptor.TraitKey: Any])?[.weight] as? NSNumber)?.doubleValue
        style.fontWeight = weight.map(cssWeight) ?? (traits.contains(.traitBold) ? 700 : 400)
        if traits.contains(.traitItalic) { style.italic = true }
        style.fontFamily = family(of: font)
        // The system font's widths run from -1 to 1, with 0 for its standard width and -0.2 for condensed.
        if let width = ((descriptor.object(forKey: .traits) as? [UIFontDescriptor.TraitKey: Any])?[.width] as? NSNumber)?.doubleValue,
           abs(width) > 0.01 {
            style.fontStretch = min(200, max(50, CGFloat(100 + width * 125)))
        }
        if let caps = smallCaps(of: descriptor) { style.fontVariant = caps }
    }

    /// `small-caps` or `all-small-caps` for a font whose features draw letters as small capitals.
    static func smallCaps(of descriptor: UIFontDescriptor) -> String? {
        guard let features = descriptor.object(forKey: .featureSettings) as? [[UIFontDescriptor.FeatureKey: Any]] else { return nil }
        var lower = false
        var upper = false
        let tagKey = UIFontDescriptor.FeatureKey(rawValue: kCTFontOpenTypeFeatureTag as String)
        for feature in features {
            if let tag = feature[tagKey] as? String {
                if tag == "smcp" { lower = true }
                if tag == "c2sc" { upper = true }
            }
            let type = (feature[.type] as? NSNumber)?.intValue
            let selector = (feature[.selector] as? NSNumber)?.intValue
            if type == kLowerCaseType, selector == kLowerCaseSmallCapsSelector { lower = true }
            if type == kUpperCaseType, selector == kUpperCaseSmallCapsSelector { upper = true }
        }
        return lower ? (upper ? "all-small-caps" : "small-caps") : nil
    }

    /// `sans-serif`, `serif` or `monospace` for the system font and its designs, the family name for any other font.
    static func family(of font: UIFont) -> String {
        let family = font.familyName
        guard family.hasPrefix(".") else { return family }
        let name = font.fontName
        if name.contains("NewYork") { return "serif" }
        if name.contains("Mono") || font.fontDescriptor.symbolicTraits.contains(.traitMonoSpace) { return "monospace" }
        return "sans-serif"
    }

    /// The CSS weight closest to one of UIKit's, which run from -1 to 1 with 0 for regular.
    static func cssWeight(_ weight: Double) -> Int {
        switch weight {
        case ..<(-0.7): return 100
        case ..<(-0.5): return 200
        case ..<(-0.2): return 300
        case ..<0.15: return 400
        case ..<0.27: return 500
        case ..<0.35: return 600
        case ..<0.48: return 700
        case ..<0.6: return 800
        default: return 900
        }
    }

    /// The properties of `style` that differ from `base`.
    static func difference(from base: Style, to style: Style) -> Style {
        var out = Style()
        if style.color != base.color { out.color = style.color ?? "#000000" }
        if style.fontSize != base.fontSize { out.fontSize = style.fontSize }
        if style.fontWeight != base.fontWeight { out.fontWeight = style.fontWeight ?? 400 }
        if style.italic != base.italic, style.italic == true { out.italic = true }
        if style.fontFamily != base.fontFamily { out.fontFamily = style.fontFamily ?? "sans-serif" }
        if style.letterSpacing != base.letterSpacing { out.letterSpacing = style.letterSpacing }
        if style.textDecoration != base.textDecoration { out.textDecoration = style.textDecoration }
        if style.textDecorationStyle != base.textDecorationStyle { out.textDecorationStyle = style.textDecorationStyle }
        if style.textDecorationColor != base.textDecorationColor { out.textDecorationColor = style.textDecorationColor }
        if style.textDecorationThickness != base.textDecorationThickness { out.textDecorationThickness = style.textDecorationThickness }
        if style.backgroundColor != base.backgroundColor { out.backgroundColor = style.backgroundColor }
        if style.textShadow != base.textShadow { out.textShadow = style.textShadow }
        if style.textStroke != base.textStroke { out.textStroke = style.textStroke }
        if style.fontStretch != base.fontStretch { out.fontStretch = style.fontStretch }
        if style.fontVariant != base.fontVariant { out.fontVariant = style.fontVariant }
        if style.baselineShift != base.baselineShift { out.baselineShift = style.baselineShift }
        return out
    }

    // MARK: Text that flows around a shape

    /// A run of lines that begin and end in the same places.
    struct Block {
        /// The characters of its lines.
        var range: NSRange
        /// Where its lines lie in the text container, without the padding at each end of a line.
        var frame: CGRect
        /// Where each line after the first begins, as an offset from the start of `range`.
        var lineBreaks: [Int]
    }

    /// Lays a text out again as a text container lays it out, around the shapes the text flows around
    /// (`exclusionPaths`), and gives its lines in runs of lines that begin and end in the same places.
    static func blocks(of string: NSAttributedString, width: CGFloat, like given: NSTextContainer) -> [Block] {
        guard string.length > 0, width > 0, width.isFinite else { return [] }
        let height = given.size.height > 0 && given.size.height.isFinite ? given.size.height : CGFloat.greatestFiniteMagnitude
        let storage = NSTextStorage(attributedString: string)
        let layout = NSLayoutManager()
        let container = NSTextContainer(size: CGSize(width: width, height: height))
        container.lineFragmentPadding = given.lineFragmentPadding
        container.exclusionPaths = given.exclusionPaths
        container.maximumNumberOfLines = given.maximumNumberOfLines
        container.lineBreakMode = given.lineBreakMode
        layout.addTextContainer(container)
        storage.addLayoutManager(layout)
        let padding = given.lineFragmentPadding
        var blocks: [Block] = []
        layout.enumerateLineFragments(forGlyphRange: layout.glyphRange(for: container)) { rect, _, _, glyphs, _ in
            let characters = layout.characterRange(forGlyphRange: glyphs, actualGlyphRange: nil)
            guard characters.length > 0 else { return }
            let line = CGRect(x: rect.minX + padding, y: rect.minY, width: max(0, rect.width - 2 * padding), height: rect.height)
            if var last = blocks.last, abs(last.frame.minX - line.minX) < 0.5, abs(last.frame.width - line.width) < 0.5,
               abs(last.frame.maxY - line.minY) < 0.5 {
                last.lineBreaks.append(characters.location - last.range.location)
                last.range.length = NSMaxRange(characters) - last.range.location
                last.frame.size.height = line.maxY - last.frame.minY
                blocks[blocks.count - 1] = last
            } else {
                blocks.append(Block(range: characters, frame: line, lineBreaks: []))
            }
        }
        return blocks
    }

    // MARK: The text the screen showed

    /// A text as the screen showed it.
    struct Shown {
        /// The letters the screen showed: the whole text, or the text cut short with its ellipsis.
        var string: NSAttributedString
        /// Where each line after the first begins, as an offset into `string`. Empty for a text on one
        /// line, and nil where the lines are not known (specs/format/wireframes.md#line-breaks).
        var lineBreaks: [Int]?
        /// The text did not fit and was cut at the edge of its box, with no ellipsis.
        var clipped = false
    }

    /// The texts that were laid out last, so that a text that stays on the screen is laid out once.
    /// Used on the main thread only.
    final class Cache {
        private struct Key: Hashable {
            let string: NSAttributedString
            let width: Int
            let height: Int
            let lineLimit: Int?
            let fit: Fit
        }

        private var entries: [Key: Shown] = [:]
        private let limit = 512

        private struct ScaleKey: Hashable {
            let string: NSAttributedString
            let width: Int
            let height: Int
            let lineLimit: Int?
            let leastSize: Int
        }

        private var scales: [ScaleKey: CGFloat?] = [:]

        /// `TextReader.fittingScale`, found once for a text that stays on the screen.
        func fittingScale(_ string: NSAttributedString, size: CGSize, lineLimit: Int?, leastSize: CGFloat) -> CGFloat? {
            guard size.width.isFinite, size.height.isFinite, leastSize.isFinite else { return nil }
            let tenths = { (value: CGFloat) in Int((value * 10).rounded()) }
            let key = ScaleKey(string: string, width: tenths(size.width), height: tenths(size.height), lineLimit: lineLimit, leastSize: tenths(leastSize))
            if let found = scales[key] { return found }
            let scale = TextReader.fittingScale(string, size: size, lineLimit: lineLimit, leastSize: leastSize)
            if scales.count >= limit { scales.removeAll(keepingCapacity: true) }
            scales[ScaleKey(string: NSAttributedString(attributedString: string), width: key.width, height: key.height, lineLimit: lineLimit, leastSize: key.leastSize)] = scale
            return scale
        }

        private struct GlyphsKey: Hashable {
            let string: NSAttributedString
            let width: Int
            let height: Int
            let side: String?
            let middle: Bool
            let clipped: Bool
            /// A color with a light and a dark value is read in the appearance of the moment.
            let appearance: Int
        }

        private var drawings: [GlyphsKey: Glyphs?] = [:]

        /// `TextReader.glyphs`, made once for an icon that stays on the screen.
        func glyphs(of string: NSAttributedString, in size: CGSize, side: String?, middle: Bool, clipped: Bool) -> Glyphs? {
            guard size.width.isFinite, size.height.isFinite else { return nil }
            let tenths = { (value: CGFloat) in Int((value * 10).rounded()) }
            let appearance = UITraitCollection.current.userInterfaceStyle.rawValue
            let key = GlyphsKey(string: string, width: tenths(size.width), height: tenths(size.height), side: side, middle: middle, clipped: clipped, appearance: appearance)
            if let found = drawings[key] { return found }
            let made = TextReader.glyphs(of: string, in: size, side: side, middle: middle, clipped: clipped)
            if drawings.count >= limit { drawings.removeAll(keepingCapacity: true) }
            drawings[GlyphsKey(string: NSAttributedString(attributedString: string), width: key.width, height: key.height, side: side, middle: middle, clipped: clipped, appearance: appearance)] = made
            return made
        }

        func shown(_ string: NSAttributedString, width: CGFloat, height: CGFloat, lineLimit: Int?, fit: Fit) -> Shown {
            guard width.isFinite, height.isFinite else { return TextReader.shown(string, width: width, height: height, lineLimit: lineLimit, fit: fit) }
            let tenths = { (value: CGFloat) in Int((value * 10).rounded()) }
            let key = Key(string: string, width: tenths(width), height: tenths(height), lineLimit: lineLimit, fit: fit)
            if let found = entries[key] { return found }
            let shown = TextReader.shown(string, width: width, height: height, lineLimit: lineLimit, fit: fit)
            if entries.count >= limit { entries.removeAll(keepingCapacity: true) }
            // The string may be one that its owner changes later. The key is a copy that does not change.
            entries[Key(string: NSAttributedString(attributedString: string), width: key.width, height: key.height, lineLimit: lineLimit, fit: fit)] = shown
            return shown
        }
    }

    /// The ellipsis a text is cut short with.
    static let ellipsis = "\u{2026}"
    private static let ellipsisMark = NSAttributedString.Key("RRMobileEllipsis")

    /// Lays the text out again in the same box, with the system's own text layout, and gives the text the
    /// screen showed: where each line after the first begins, and where the text was cut short when it did
    /// not fit (specs/platforms/ios.md#text). A text that cannot be laid out comes back whole.
    static func shown(_ string: NSAttributedString, width: CGFloat, height: CGFloat, lineLimit: Int?, fit: Fit = Fit()) -> Shown {
        var out = Shown(string: string)
        guard width > 0, width.isFinite, string.length > 0 else { return out }
        // One letter is one line.
        guard string.length > 1 else {
            out.lineBreaks = []
            return out
        }
        let text = string.string as NSString
        let paragraph = string.attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle
        if fit.cut == false {
            // The view says the whole text was shown. A text on one line has no line breaks to look for.
            if lineLimit == 1 {
                out.lineBreaks = []
                return out
            }
            // A line is as high as its font, or as its paragraph makes it where that is less.
            if let font = string.attribute(.font, at: 0, effectiveRange: nil) as? UIFont,
               height < (paragraph.flatMap { $0.maximumLineHeight > 0 ? min($0.maximumLineHeight, font.lineHeight) : nil } ?? font.lineHeight) * 1.5,
               text.rangeOfCharacter(from: .newlines).location == NSNotFound {
                out.lineBreaks = []
                return out
            }
        }

        // A paragraph that is set to be cut short lays out as one line, so the layout wraps by word instead.
        let wrapped = NSMutableAttributedString(attributedString: string)
        wrapped.enumerateAttribute(.paragraphStyle, in: NSRange(location: 0, length: wrapped.length)) { value, range, _ in
            guard let paragraph = (value as? NSParagraphStyle)?.mutableCopy() as? NSMutableParagraphStyle,
                  paragraph.lineBreakMode != .byWordWrapping, paragraph.lineBreakMode != .byCharWrapping else { return }
            paragraph.lineBreakMode = .byWordWrapping
            wrapped.addAttribute(.paragraphStyle, value: paragraph, range: range)
        }
        let storage = NSTextStorage(attributedString: wrapped)
        let layout = NSLayoutManager()
        let container = NSTextContainer(size: CGSize(width: width + 0.5, height: .greatestFiniteMagnitude))
        container.lineFragmentPadding = 0
        layout.addTextContainer(container)
        storage.addLayoutManager(layout)
        layout.ensureLayout(for: container)

        var lines: [(start: Int, middle: CGFloat)] = []
        layout.enumerateLineFragments(forGlyphRange: layout.glyphRange(for: container)) { rect, _, _, lineGlyphs, _ in
            lines.append((layout.characterRange(forGlyphRange: lineGlyphs, actualGlyphRange: nil).location, rect.midY))
        }
        guard !lines.isEmpty else { return out }

        // The lines the screen had room for: no more than the view allows, and no more than fit its height.
        var room = lines.count
        if let lineLimit, lineLimit > 0 { room = min(room, lineLimit) }
        if fit.cutsAtHeight, height > 0, height.isFinite {
            room = min(room, max(1, lines.prefix { $0.middle <= height }.count))
        }
        if lines.count <= room {
            out.lineBreaks = lines.dropFirst().map(\.start)
            return out
        }
        // The text did not fit. Where the view says nothing was cut, the layout here differs from the
        // screen's, and where the lines break is not known.
        guard fit.cut != false else { return out }

        let type: CTLineTruncationType
        switch fit.truncation ?? paragraph?.lineBreakMode ?? .byWordWrapping {
        case .byTruncatingTail: type = .end
        case .byTruncatingHead: type = .start
        case .byTruncatingMiddle: type = .middle
        default:
            out.clipped = true
            return out
        }

        // The last line the screen had room for holds the rest of its paragraph, cut short.
        let start = lines[room - 1].start
        var paragraphEnd = 0
        var end = 0
        text.getLineStart(nil, end: &paragraphEnd, contentsEnd: &end, for: NSRange(location: start, length: 0))
        let follows = paragraphEnd < text.length
        let piece = NSMutableAttributedString(attributedString: string.attributedSubstring(from: NSRange(location: start, length: end - start)))
        let whole = NSRange(location: 0, length: piece.length)
        piece.removeAttribute(.paragraphStyle, range: whole)
        let count = piece.length

        func mark(at index: Int) -> [NSAttributedString.Key: Any] {
            guard string.length > 0 else { return [:] }
            var attributes = string.attributes(at: min(max(index, 0), string.length - 1), effectiveRange: nil)
            attributes[.link] = nil
            attributes[.attachment] = nil
            return attributes
        }
        func natural(_ line: NSAttributedString) -> CGFloat {
            let line = CTLineCreateWithAttributedString(line)
            return CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil) - CTLineGetTrailingWhitespaceWidth(line))
        }

        // `head` letters are kept at the start of the line and the letters from `tail` on at its end.
        var head = count
        var tail = count
        var cut = false
        if count > 0 {
            var tokenAttributes = mark(at: type == .start ? end - 1 : start)
            tokenAttributes[.paragraphStyle] = nil
            tokenAttributes[ellipsisMark] = true
            let token = CTLineCreateWithAttributedString(NSAttributedString(string: ellipsis, attributes: tokenAttributes))
            let line = CTLineCreateWithAttributedString(piece)
            if let shortened = CTLineCreateTruncatedLine(line, Double(width) + 0.5, type, token) {
                var kept = IndexSet()
                for run in (CTLineGetGlyphRuns(shortened) as? [CTRun]) ?? [] {
                    if (CTRunGetAttributes(run) as NSDictionary)[ellipsisMark] != nil {
                        cut = true
                    } else {
                        let range = CTRunGetStringRange(run)
                        if range.length > 0 { kept.insert(integersIn: max(0, range.location)..<min(count, range.location + range.length)) }
                    }
                }
                if cut {
                    head = 0
                    while head < count, kept.contains(head) { head += 1 }
                    tail = count
                    while tail > head, kept.contains(tail - 1) { tail -= 1 }
                    if type == .end { tail = count } else if type == .start { head = 0 }
                }
            }
        }
        if !cut {
            // The rest of the paragraph fits the line. More text follows it only after a new line.
            guard follows, type == .end else {
                // With nothing after it, the whole text was shown, on the lines the screen had room for.
                if !follows { out.lineBreaks = lines.prefix(room).dropFirst().map(\.start) }
                return out
            }
            cut = true
        }
        if type == .end {
            // The white space before the ellipsis is not shown.
            while head > 0, Unicode.Scalar(piece.mutableString.character(at: head - 1)).map(CharacterSet.whitespaces.contains) ?? false { head -= 1 }
        }

        /// The line with `head` letters kept at its start and the letters from `tail` on at its end.
        func line(_ head: Int, _ tail: Int) -> NSAttributedString {
            let line = NSMutableAttributedString(attributedString: piece.attributedSubstring(from: NSRange(location: 0, length: head)))
            if head < tail || follows, count > 0 {
                var attributes = piece.attributes(at: min(max(type == .start ? tail : head - 1, 0), count - 1), effectiveRange: nil)
                attributes[.link] = nil
                attributes[.attachment] = nil
                line.append(NSAttributedString(string: ellipsis, attributes: attributes))
            }
            if tail < count { line.append(piece.attributedSubstring(from: NSRange(location: tail, length: count - tail))) }
            return line
        }
        func space(at index: Int) -> Bool {
            Unicode.Scalar(piece.mutableString.character(at: index)).map(CharacterSet.whitespaces.contains) ?? false
        }

        // SwiftUI's box is as wide as the line it drew. Where the line found here is narrower, the screen
        // kept a letter more: the widest line that is no wider than the box is the one shown.
        var drawn = natural(line(head, tail))
        if fit.measured, room == 1, start == 0, count > 0 {
            for _ in 0..<4 where drawn < width - 1 {
                var longer: [(head: Int, tail: Int)] = []
                if type != .end, tail - 1 > head { longer.append((head, tail - 1)) }
                if type != .start, head + 1 < tail { longer.append((head + 1, tail)) }
                // The box is the width of the line, rounded up to a whole pixel.
                let fitting = longer.map { ($0, natural(line($0.head, $0.tail))) }.filter { $0.1 <= width + 0.1 }
                guard let best = fitting.max(by: { $0.1 < $1.1 }) else { break }
                (head, tail) = best.0
                drawn = best.1
            }
            if type == .end { while head > 0, space(at: head - 1) { head -= 1 } }
        }

        // A text whose letters may move closer shows more of them than fit at their own width: the line
        // that is no narrower than the box is the one shown, with its letters that much closer.
        var spacing: CGFloat = 0
        if fit.tightens, fit.measured, room == 1, start == 0, type == .end {
            var grown = head
            while drawn < width - 1, grown < count, grown - head < 24 {
                grown += 1
                if space(at: grown - 1) { continue }
                drawn = natural(line(grown, count))
            }
            if drawn >= width - 1, grown > head {
                head = grown
                cut = grown < count || follows
                let letters = line(grown, count).length
                if drawn > width, letters > 0 { spacing = (width - drawn) / CGFloat(letters) }
            }
        }

        let result = NSMutableAttributedString(attributedString: string.attributedSubstring(from: NSRange(location: 0, length: start + head)))
        if cut {
            result.append(NSAttributedString(string: ellipsis, attributes: mark(at: type == .start ? start + tail : start + head - 1)))
            if tail < count { result.append(string.attributedSubstring(from: NSRange(location: start + tail, length: count - tail))) }
        }
        if spacing != 0 {
            result.enumerateAttribute(.kern, in: NSRange(location: 0, length: result.length)) { value, range, _ in
                let kern = (value as? NSNumber)?.doubleValue ?? 0
                result.addAttribute(.kern, value: NSNumber(value: kern + Double(spacing)), range: range)
            }
        }
        out.string = result
        out.lineBreaks = lines.prefix(room).dropFirst().map(\.start)
        return out
    }
}
