import CoreText
import UIKit

/// The style of a text's letters, from the attributes of its string.
extension TextReader {
  static func style(of attributes: [NSAttributedString.Key: Any]) -> Style {
    var style = Style()
    if let font = attributes[.font] as? UIFont { apply(font, to: &style) }
    if let color = attributes[.foregroundColor] as? UIColor { style.color = Colors.hex(color) }
    // Kerning and tracking both add space after letters.
    let spacing = number(attributes[.kern]) + number(attributes[.tracking])
    if spacing != 0 { style.letterSpacing = spacing }
    let font = attributes[.font] as? UIFont
    decorations(attributes, font: font, into: &style)
    if let background = attributes[.backgroundColor] as? UIColor {
      style.backgroundColor = Colors.hex(background)
    }
    if let shadow = attributes[.shadow] as? NSShadow,
      let color = (shadow.shadowColor as? UIColor).flatMap({ Colors.hex($0) })
    {
      style.textShadow = Shadow(
        color: color, offsetX: shadow.shadowOffset.width, offsetY: shadow.shadowOffset.height,
        blur: shadow.shadowBlurRadius)
    }
    // The shift is a part of the size the letters are drawn at (feature spec 008, rule 2). With no
    // font there is no size, and the shift is left out.
    let shift = number(attributes[.baselineOffset])
    if shift != 0, let size = font?.pointSize, size > 0 { style.baselineShift = shift / size }
    // A stroke width is a percentage of the font's size: above 0 the letters are only outlined, below 0 filled too.
    let stroke = number(attributes[.strokeWidth])
    if stroke != 0, let size = font?.pointSize {
      let color =
        (attributes[.strokeColor] as? UIColor).flatMap { Colors.hex($0) } ?? style.color
        ?? "#000000"
      style.textStroke = TextStroke(width: abs(stroke) / 100 * size, color: color)
      if stroke > 0 { style.color = String((style.color ?? "#000000").prefix(7)) + "00" }
    }
    // Letters slanted by the string are drawn as italic letters.
    if number(attributes[.obliqueness]) != 0 { style.italic = true }
    // Letters stretched by the string. The expansion is the logarithm of the factor.
    let expansion = number(attributes[.expansion])
    if expansion != 0 {
      style.fontStretch = min(
        200, max(50, (style.fontStretch ?? 100) * CGFloat(exp(Double(expansion)))))
    }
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
    if paragraph.minimumLineHeight > 0, paragraph.minimumLineHeight == paragraph.maximumLineHeight {
      return paragraph.minimumLineHeight
    }
    guard let font, paragraph.lineHeightMultiple > 0 || paragraph.lineSpacing > 0 else {
      return nil
    }
    var height =
      font.lineHeight * (paragraph.lineHeightMultiple > 0 ? paragraph.lineHeightMultiple : 1)
    if paragraph.minimumLineHeight > 0 { height = max(height, paragraph.minimumLineHeight) }
    if paragraph.maximumLineHeight > 0 { height = min(height, paragraph.maximumLineHeight) }
    return height + max(0, paragraph.lineSpacing)
  }

  /// The underline and the line through, how they are drawn and in which color. Where both are drawn,
  /// the underline's look is recorded (specs/format/wireframes.md#for-text-and-inputs, rule 2).
  static func decorations(
    _ attributes: [NSAttributedString.Key: Any], font: UIFont?, into style: inout Style
  ) {
    // The lines React Native draws itself, which it does not give UIKit's attributes (feature spec 010, rule 24).
    if let own = attributes[ReactNativeNames.customDecoration] as? [String: Any],
      case let lines = (own["lines"] as? [String] ?? []).filter({
        $0 == "underline" || $0 == "line-through"
      }), !lines.isEmpty
    {
      style.textDecoration = lines.joined(separator: " ")
      if let look = own["style"] as? String, ["dotted", "dashed", "wavy", "double"].contains(look) {
        style.textDecorationStyle = look
      }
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
    let color =
      (underline != 0 ? attributes[.underlineColor] : attributes[.strikethroughColor]) as? UIColor
    if let color { style.textDecorationColor = Colors.hex(color) }
  }

  static func apply(_ font: UIFont, to style: inout Style) {
    style.fontSize = font.pointSize
    let descriptor = font.fontDescriptor
    let traits = descriptor.symbolicTraits
    let weight =
      ((descriptor.object(forKey: .traits) as? [UIFontDescriptor.TraitKey: Any])?[.weight]
      as? NSNumber)?.doubleValue
    style.fontWeight = weight.map(cssWeight) ?? (traits.contains(.traitBold) ? 700 : 400)
    if traits.contains(.traitItalic) { style.italic = true }
    style.fontFamily = family(of: font)
    // The system font's widths run from -1 to 1, with 0 for its standard width and -0.2 for condensed.
    if let width =
      ((descriptor.object(forKey: .traits) as? [UIFontDescriptor.TraitKey: Any])?[.width]
      as? NSNumber)?.doubleValue,
      abs(width) > 0.01
    {
      style.fontStretch = min(200, max(50, CGFloat(100 + width * 125)))
    }
    if let caps = smallCaps(of: descriptor) { style.fontVariant = caps }
  }

  /// `small-caps` or `all-small-caps` for a font whose features draw letters as small capitals.
  static func smallCaps(of descriptor: UIFontDescriptor) -> String? {
    guard
      let features = descriptor.object(forKey: .featureSettings)
        as? [[UIFontDescriptor.FeatureKey: Any]]
    else { return nil }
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
    if name.contains("Mono") || font.fontDescriptor.symbolicTraits.contains(.traitMonoSpace) {
      return "monospace"
    }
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
    if style.textDecorationStyle != base.textDecorationStyle {
      out.textDecorationStyle = style.textDecorationStyle
    }
    if style.textDecorationColor != base.textDecorationColor {
      out.textDecorationColor = style.textDecorationColor
    }
    if style.textDecorationThickness != base.textDecorationThickness {
      out.textDecorationThickness = style.textDecorationThickness
    }
    if style.backgroundColor != base.backgroundColor { out.backgroundColor = style.backgroundColor }
    if style.textShadow != base.textShadow { out.textShadow = style.textShadow }
    if style.textStroke != base.textStroke { out.textStroke = style.textStroke }
    if style.fontStretch != base.fontStretch { out.fontStretch = style.fontStretch }
    if style.fontVariant != base.fontVariant { out.fontVariant = style.fontVariant }
    if style.baselineShift != base.baselineShift { out.baselineShift = style.baselineShift }
    return out
  }
}
