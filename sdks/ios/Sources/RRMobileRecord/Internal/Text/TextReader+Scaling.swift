import CoreText
import UIKit

/// Texts that are drawn smaller than their fonts say.
extension TextReader {
  /// The attribute that draws a part of a text at a smaller scale, as SwiftUI's `textScale(.secondary)` does.
  /// Core Text reads it as it lays the text out.
  static let textScaleKey = NSAttributedString.Key("NSTextScale")

  /// The text with each part drawn at a text scale in the font Core Text draws it in, and without the
  /// scale, which that font holds (specs/platforms/ios.md#text, rule 17).
  static func withScaledFonts(_ string: NSAttributedString) -> NSAttributedString {
    var scaled: [NSRange] = []
    string.enumerateAttribute(textScaleKey, in: NSRange(location: 0, length: string.length)) {
      value, range, _ in
      if value != nil { scaled.append(range) }
    }
    guard !scaled.isEmpty else { return string }
    let out = NSMutableAttributedString(attributedString: string)
    for run in (CTLineGetGlyphRuns(CTLineCreateWithAttributedString(string)) as? [CTRun]) ?? [] {
      let found = CTRunGetStringRange(run)
      let range = NSRange(location: found.location, length: found.length)
      guard scaled.contains(where: { NSIntersectionRange($0, range).length > 0 }),
        let font = (CTRunGetAttributes(run) as NSDictionary)[kCTFontAttributeName] as? UIFont
      else { continue }
      out.addAttribute(.font, value: font, range: range)
    }
    for range in scaled { out.removeAttribute(textScaleKey, range: range) }
    return out
  }

  /// The string as it is drawn at a scale: every font, letter spacing and line height times the scale.
  /// With `fontsOnly`, the letter spacing and the line heights stay as they are, and no font is
  /// smaller than `leastSize`: as React Native shrinks a text.
  static func scaled(
    _ string: NSAttributedString, by scale: CGFloat, fontsOnly: Bool = false, leastSize: CGFloat = 0
  ) -> NSAttributedString {
    guard scale.isFinite, scale > 0, scale != 1 else { return string }
    let out = NSMutableAttributedString(attributedString: string)
    string.enumerateAttributes(in: NSRange(location: 0, length: string.length)) {
      attributes, range, _ in
      if let font = attributes[.font] as? UIFont {
        out.addAttribute(
          .font, value: font.withSize(max(font.pointSize * scale, min(leastSize, font.pointSize))),
          range: range)
      }
      guard !fontsOnly else { return }
      if let kern = attributes[.kern] as? NSNumber, kern.doubleValue != 0 {
        out.addAttribute(
          .kern, value: NSNumber(value: kern.doubleValue * Double(scale)), range: range)
      }
      if let paragraph = attributes[.paragraphStyle] as? NSParagraphStyle,
        paragraph.minimumLineHeight > 0 || paragraph.maximumLineHeight > 0
          || paragraph.lineSpacing != 0,
        let smaller = paragraph.mutableCopy() as? NSMutableParagraphStyle
      {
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
  static func fittingScale(_ string: NSAttributedString, width: CGFloat, least: CGFloat) -> CGFloat?
  {
    guard width > 0, width.isFinite, string.length > 0 else { return nil }
    let line = NSMutableAttributedString(attributedString: string)
    line.removeAttribute(.paragraphStyle, range: NSRange(location: 0, length: line.length))
    let typeset = CTLineCreateWithAttributedString(line)
    let natural = CGFloat(
      CTLineGetTypographicBounds(typeset, nil, nil, nil) - CTLineGetTrailingWhitespaceWidth(typeset)
    )
    guard natural.isFinite, natural > width + 0.5 else { return nil }
    let scale = max(width / natural, min(max(least, 0), 1))
    return scale < 0.999 ? scale : nil
  }

  /// The scale React Native draws a text at that shrinks to fit its box (`adjustsFontSizeToFit`): the
  /// largest at which the whole text is shown on the lines it may take, with no font under
  /// `leastSize`. React Native does not say the scale. Nil for a text that fits as it is.
  static func fittingScale(
    _ string: NSAttributedString, size: CGSize, lineLimit: Int?, leastSize: CGFloat
  ) -> CGFloat? {
    guard size.width > 0, size.height > 0, size.width.isFinite, size.height.isFinite,
      string.length > 0
    else { return nil }
    var largest: CGFloat = 0
    string.enumerateAttribute(.font, in: NSRange(location: 0, length: string.length)) {
      value, _, _ in
      if let font = value as? UIFont { largest = max(largest, font.pointSize) }
    }
    guard largest > 0 else { return nil }
    func fits(_ scale: CGFloat) -> Bool {
      let drawn = scaled(string, by: scale, fontsOnly: true, leastSize: leastSize)
      let shown = TextReader.shown(
        drawn, width: size.width, height: size.height, lineLimit: lineLimit,
        fit: Fit(truncation: .byTruncatingTail))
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
}
