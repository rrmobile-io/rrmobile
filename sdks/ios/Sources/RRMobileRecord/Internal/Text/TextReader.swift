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
    _ node: Node, from full: NSAttributedString, lineLimit: Int?, rightToLeft: Bool,
    alignment: NSTextAlignment? = nil,
    fit: Fit = Fit(), cache: Cache? = nil, middle: Bool = false
  ) -> NSAttributedString? {
    node.text = full.string
    guard full.length > 0 else { return nil }
    let shown =
      cache?.shown(
        full, width: node.frame.width, height: node.frame.height, lineLimit: lineLimit, fit: fit)
      ?? TextReader.shown(
        full, width: node.frame.width, height: node.frame.height, lineLimit: lineLimit, fit: fit)
    let string = shown.string
    node.text = string.string
    // A pattern is matched against the whole text, so a text does not get past it because its end was cut.
    node.wholeText = string.string == full.string ? nil : full.string

    guard let paragraphAlignment = style(node, by: withScaledFonts(string)) else { return nil }
    node.style.textAlign = side(
      alignment ?? paragraphAlignment ?? .natural, rightToLeft: rightToLeft)
    node.lineBreaks = shown.lineBreaks
    if shown.clipped { node.style.clip = true }
    bars(node)
    // A text the screen showed whole, in the letters of an icon font, has their outlines too.
    if node.wholeText == nil, let text = node.text, isIconLetters(text) {
      let scaled = withScaledFonts(string)
      let (side, clipped) = (node.style.textAlign, node.style.clip)
      node.glyphs =
        cache?.glyphs(of: scaled, in: node.frame.size, side: side, middle: middle, clipped: clipped)
        ?? glyphs(of: scaled, in: node.frame.size, side: side, middle: middle, clipped: clipped)
    }
    return string
  }

  /// Fills in a text that was read as the screen showed it, with its lines
  /// (specs/platforms/ios.md#text, rule 11).
  /// - Parameter side: the side its lines sit on, or nil where they do not say.
  static func fill(
    _ node: Node, shown string: NSAttributedString, lineBreaks: [Int], side: String?,
    rightToLeft: Bool
  ) {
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
    guard string.length > 0,
      let font = string.attribute(.font, at: 0, effectiveRange: nil) as? UIFont, font.leading > 0.01
    else { return }
    // A line height the paragraph sets, as a multiple or a minimum or maximum, is kept as it is.
    if let paragraph = string.attribute(.paragraphStyle, at: 0, effectiveRange: nil)
      as? NSParagraphStyle,
      paragraph.lineHeightMultiple > 0 || paragraph.minimumLineHeight > 0
        || paragraph.maximumLineHeight > 0
    {
      return
    }
    node.style.lineHeight = (node.style.lineHeight ?? font.lineHeight) + font.leading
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
    string.enumerateAttributes(in: NSRange(location: 0, length: string.length)) {
      attributes, range, _ in
      runs.append((range, style(of: attributes), attributes[.link] != nil))
      if paragraphAlignment == nil, let paragraph = attributes[.paragraphStyle] as? NSParagraphStyle
      {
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
        spans.append(
          Span(
            start: run.range.location, end: run.range.location + run.range.length,
            style: difference, link: run.link))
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
    func shared<T: Equatable>(_ key: KeyPath<Style, T?>) -> Bool {
      all.allSatisfy { $0[keyPath: key] == base[keyPath: key] }
    }
    if !shared(\.textDecoration) || !shared(\.textDecorationStyle) || !shared(\.textDecorationColor)
      || !shared(\.textDecorationThickness)
    {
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

  static func side(_ alignment: NSTextAlignment, rightToLeft: Bool) -> String {
    switch alignment {
    case .left: return "left"
    case .right: return "right"
    case .center: return "center"
    case .justified: return "justify"
    default: return rightToLeft ? "right" : "left"
    }
  }
}
