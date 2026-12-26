import CoreText
import UIKit

/// The letters of icon fonts.
extension TextReader {
  /// True when the text has letters and every one is a letter of an icon font: a character of
  /// Unicode's private use areas, which has no meaning of its own and no shape in any font but the
  /// app's (feature spec 009, rule 34).
  static func isIconLetters(_ text: String) -> Bool {
    guard !text.isEmpty else { return false }
    return text.unicodeScalars.allSatisfy {
      (0xE000...0xF8FF).contains($0.value) || (0xF0000...0xFFFFD).contains($0.value)
        || (0x100000...0x10FFFD).contains($0.value)
    }
  }

  /// The outlines of the letters of an icon, laid out by the system's own text layout in a box of
  /// `size`: each run of letters in one color is a path in that color, where the layout put it. Nil
  /// for any other text, for a letter its font has no shape for, and for outlines too long to record.
  /// - Parameters:
  ///   - side: the side the lines sit on, as the text wireframe says it.
  ///   - middle: the lines are drawn in the middle of the box's height.
  ///   - clipped: the text is cut off at its box, so the drawing stays in it.
  ///   - longest: the option `maxDrawingLength`.
  static func glyphs(
    of string: NSAttributedString, in size: CGSize, side: String?, middle: Bool, clipped: Bool,
    longest: Int
  ) -> Glyphs? {
    guard size.width > 0, size.height > 0, size.width.isFinite, size.height.isFinite,
      isIconLetters(string.string)
    else { return nil }
    let whole = NSRange(location: 0, length: string.length)
    let sided = NSMutableAttributedString(attributedString: string)
    let alignment: NSTextAlignment = side == "center" ? .center : side == "right" ? .right : .left
    string.enumerateAttribute(.paragraphStyle, in: whole) { value, range, _ in
      let paragraph =
        ((value as? NSParagraphStyle)?.mutableCopy() as? NSMutableParagraphStyle)
        ?? NSMutableParagraphStyle()
      paragraph.alignment = alignment
      paragraph.lineBreakMode = .byWordWrapping
      sided.addAttribute(.paragraphStyle, value: paragraph, range: range)
    }
    let storage = NSTextStorage(attributedString: sided)
    let layout = NSLayoutManager()
    // A line as wide as the box must not wrap for a fraction of a point. The room that adds is
    // taken off again where the lines sit in the middle or on the right.
    let room: CGFloat = 0.5
    let container = NSTextContainer(
      size: CGSize(width: size.width + room, height: .greatestFiniteMagnitude))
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
      guard at < string.length,
        let font = string.attribute(.font, at: at, effectiveRange: nil) as? UIFont
      else { return nil }
      var units = Array(
        (string.string as NSString).substring(
          with: (string.string as NSString).rangeOfComposedCharacterSequence(at: at)
        ).utf16)
      var own = [CGGlyph](repeating: 0, count: units.count)
      guard CTFontGetGlyphsForCharacters(font as CTFont, &units, &own, units.count) else {
        return nil
      }
      let line = layout.lineFragmentRect(forGlyphAt: index, effectiveRange: nil)
      let place = layout.location(forGlyphAt: index)
      // A glyph's outline has its baseline at 0 and grows upwards.
      var placed = CGAffineTransform(
        a: 1, b: 0, c: 0, d: -1, tx: line.minX + place.x - back, ty: line.minY + place.y + down)
      guard
        let outline = CTFontCreatePathForGlyph(font as CTFont, layout.cgGlyph(at: index), &placed)
      else { return nil }
      let color =
        (string.attribute(.foregroundColor, at: at, effectiveRange: nil) as? UIColor).flatMap {
          Colors.hex($0)
        } ?? "#000000"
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
      guard let path = run.path.copy(using: &moved),
        let data = Pictures.pathData(path, longest: longest)
      else {
        return nil
      }
      length += data.utf8.count
      guard length <= longest else { return nil }
      paths.append(["type": "path", "d": .string(data), "fill": .string(run.color)])
    }
    return Glyphs(
      frame: box,
      vector: [
        "width": .number(r2(box.width)), "height": .number(r2(box.height)),
        "children": .array(paths),
      ])
  }
}
