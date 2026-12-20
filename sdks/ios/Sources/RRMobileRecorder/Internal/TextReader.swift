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
    /// one the screen showed: a text that was cut short is cut the same way, with its ellipsis.
    /// - Parameters:
    ///   - lineLimit: the most lines the text may take, or nil.
    ///   - alignment: the side the lines sit on when the string itself does not say.
    static func fill(
        _ node: Node, from full: NSAttributedString, lineLimit: Int?, rightToLeft: Bool, alignment: NSTextAlignment? = nil,
        fit: Fit = Fit(), cache: Cache? = nil
    ) {
        node.text = full.string
        guard full.length > 0 else { return }
        let shown = cache?.shown(full, width: node.frame.width, height: node.frame.height, lineLimit: lineLimit, fit: fit)
            ?? TextReader.shown(full, width: node.frame.width, height: node.frame.height, lineLimit: lineLimit, fit: fit)
        let string = shown.string
        node.text = string.string
        // A pattern is matched against the whole text, so a text does not get past it because its end was cut.
        node.wholeText = string.string == full.string ? nil : full.string

        guard let paragraphAlignment = style(node, by: string) else { return }
        node.style.textAlign = side(alignment ?? paragraphAlignment ?? .natural, rightToLeft: rightToLeft)
        node.lineBreaks = shown.lineBreaks
        if shown.clipped { node.style.clip = true }
    }

    /// Fills in a text that was read as the screen showed it, with its lines
    /// (specs/platforms/ios.md#text, rule 11).
    /// - Parameter side: the side its lines sit on, or nil where they do not say.
    static func fill(_ node: Node, shown string: NSAttributedString, lineBreaks: [Int], side: String?, rightToLeft: Bool) {
        node.text = string.string
        guard string.length > 0, style(node, by: string) != nil else { return }
        node.style.textAlign = side ?? TextReader.side(.natural, rightToLeft: rightToLeft)
        node.lineBreaks = lineBreaks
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
        // The style of the whole text is that of its longest run; every other run that differs is a span.
        guard let base = runs.max(by: { $0.range.length < $1.range.length })?.style else { return nil }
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

    /// The string as it is drawn at a scale: every font, letter spacing and line height times the scale.
    static func scaled(_ string: NSAttributedString, by scale: CGFloat) -> NSAttributedString {
        guard scale.isFinite, scale > 0, scale != 1 else { return string }
        let out = NSMutableAttributedString(attributedString: string)
        string.enumerateAttributes(in: NSRange(location: 0, length: string.length)) { attributes, range, _ in
            if let font = attributes[.font] as? UIFont {
                out.addAttribute(.font, value: font.withSize(font.pointSize * scale), range: range)
            }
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
        if let kern = attributes[.kern] as? NSNumber, kern.doubleValue != 0 { style.letterSpacing = CGFloat(kern.doubleValue) }
        var decoration: [String] = []
        if let underline = attributes[.underlineStyle] as? NSNumber, underline.intValue != 0 { decoration.append("underline") }
        if let strike = attributes[.strikethroughStyle] as? NSNumber, strike.intValue != 0 { decoration.append("line-through") }
        if !decoration.isEmpty { style.textDecoration = decoration.joined(separator: " ") }
        if let background = attributes[.backgroundColor] as? UIColor { style.backgroundColor = Colors.hex(background) }
        if let shadow = attributes[.shadow] as? NSShadow, let color = (shadow.shadowColor as? UIColor).flatMap({ Colors.hex($0) }) {
            style.textShadow = Shadow(color: color, offsetX: shadow.shadowOffset.width, offsetY: shadow.shadowOffset.height, blur: shadow.shadowBlurRadius)
        }
        if let paragraph = attributes[.paragraphStyle] as? NSParagraphStyle,
           paragraph.minimumLineHeight > 0, paragraph.minimumLineHeight == paragraph.maximumLineHeight {
            style.lineHeight = paragraph.minimumLineHeight
        }
        return style
    }

    static func apply(_ font: UIFont, to style: inout Style) {
        style.fontSize = font.pointSize
        let descriptor = font.fontDescriptor
        let traits = descriptor.symbolicTraits
        let weight = ((descriptor.object(forKey: .traits) as? [UIFontDescriptor.TraitKey: Any])?[.weight] as? NSNumber)?.doubleValue
        style.fontWeight = weight.map(cssWeight) ?? (traits.contains(.traitBold) ? 700 : 400)
        if traits.contains(.traitItalic) { style.italic = true }
        style.fontFamily = family(of: font)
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
        if style.backgroundColor != base.backgroundColor { out.backgroundColor = style.backgroundColor }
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
            if let font = string.attribute(.font, at: 0, effectiveRange: nil) as? UIFont, height < font.lineHeight * 1.5,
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
