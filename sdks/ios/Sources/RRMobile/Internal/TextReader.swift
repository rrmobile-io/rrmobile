import UIKit

/// Turns an attributed string into the text, style, spans and line breaks of a wireframe
/// (specs/platforms/ios.md#text).
enum TextReader {
    /// Fills in `node.text`, the style of the whole text, its spans and its line breaks.
    /// - Parameters:
    ///   - lineLimit: the most lines the text may take, or nil.
    ///   - alignment: the side the lines sit on when the string itself does not say.
    static func fill(_ node: Node, from string: NSAttributedString, lineLimit: Int?, rightToLeft: Bool, alignment: NSTextAlignment? = nil) {
        node.text = string.string
        guard string.length > 0 else { return }

        var runs: [(range: NSRange, style: Style, link: Bool)] = []
        var paragraphAlignment: NSTextAlignment?
        string.enumerateAttributes(in: NSRange(location: 0, length: string.length)) { attributes, range, _ in
            runs.append((range, style(of: attributes), attributes[.link] != nil))
            if paragraphAlignment == nil, let paragraph = attributes[.paragraphStyle] as? NSParagraphStyle {
                paragraphAlignment = paragraph.alignment
            }
        }
        // The style of the whole text is that of its longest run; every other run that differs is a span.
        guard let base = runs.max(by: { $0.range.length < $1.range.length })?.style else { return }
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
        node.style.textAlign = side(alignment ?? paragraphAlignment ?? .natural, rightToLeft: rightToLeft)

        var spans: [Span] = []
        for run in runs {
            let difference = difference(from: base, to: run.style)
            if !difference.isEmpty || run.link {
                spans.append(Span(start: run.range.location, end: run.range.location + run.range.length, style: difference, link: run.link))
            }
        }
        node.spans = spans.isEmpty ? nil : spans
        node.lineBreaks = lineBreaks(of: string, width: node.frame.width, height: node.frame.height, lineLimit: lineLimit)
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

    /// Where each line after the first begins, found by laying the text out again in the same box with
    /// the system's text layout. Nil for a text on one line, and for a text that was cut short.
    static func lineBreaks(of string: NSAttributedString, width: CGFloat, height: CGFloat, lineLimit: Int?) -> [Int]? {
        guard width > 0, string.length > 1, lineLimit != 1 else { return nil }
        let hasNewline = string.string.contains { $0.isNewline }
        if !hasNewline, let font = string.attribute(.font, at: 0, effectiveRange: nil) as? UIFont, height < font.lineHeight * 1.5 {
            return nil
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

        var starts: [Int] = []
        let glyphs = layout.glyphRange(for: container)
        layout.enumerateLineFragments(forGlyphRange: glyphs) { _, _, _, lineGlyphs, _ in
            starts.append(layout.characterRange(forGlyphRange: lineGlyphs, actualGlyphRange: nil).location)
        }
        guard starts.count > 1 else { return nil }
        // More lines than the text may take means it was cut short on the screen: where is not known.
        if let lineLimit, lineLimit > 0, starts.count > lineLimit { return nil }
        return Array(starts.dropFirst())
    }
}
