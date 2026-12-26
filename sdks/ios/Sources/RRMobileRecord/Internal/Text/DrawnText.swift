import CoreText
import UIKit

/// Reads a text that SwiftUI hands to its renderer as a drawing, which it does for a text in a style
/// that takes its color from what is behind it, such as any text over a material
/// (specs/platforms/ios.md#text, rules 10 to 15).
///
/// The drawing is an object of the renderer's, and the SDK asks it for one thing only: its
/// `debugDescription`, which every object has. The description lists what the drawing draws: for a text,
/// the font, the names of the glyphs and where each one is. Nothing here is a promise of Apple's, so
/// whatever is not understood, down to one word, gives nil, and the drawing stays a placeholder.
enum DrawnText {
  /// A drawing whose description is longer than this is not a text, and is not asked again.
  static let longest = 64_000

  // MARK: The text

  /// A text as a drawing showed it.
  struct Read {
    var string: NSAttributedString
    /// Where each line after the first begins.
    var lineBreaks: [Int]
    /// The side its lines sit on, when it has two lines or more that say: `left`, `right` or `center`.
    var side: String?
  }

  /// The text a description draws. `tint` gives the color that is seen for the color a glyph is drawn in.
  static func read(_ description: String, tint: (Tone) -> Tone) -> Read? {
    guard let (runs, strokes) = drawn(description) else { return nil }
    let out = NSMutableAttributedString()
    var lineBreaks: [Int] = []
    var baseline = runs[0].baseline
    // Where each line starts and ends, without the space at its end.
    var edges: [(left: CGFloat, right: CGFloat)] = []
    var edge: (left: CGFloat, right: CGFloat)?
    // Where each character starts, to find those a line was drawn under or through.
    var places: [(x: CGFloat, baseline: CGFloat)] = []
    for run in runs {
      guard let font = font(named: run.font, size: run.size) else { return nil }
      if abs(run.baseline - baseline) > 0.5 {
        // The next line. A line that the text itself ended, and not its box, ends in a line break.
        guard run.baseline > baseline else { return nil }
        if let last = out.string.unicodeScalars.last, !last.properties.isWhitespace, last != "-",
          last != "\u{2010}", last != "\u{2013}", last != "\u{2014}"
        {
          out.append(
            NSAttributedString(
              string: "\n", attributes: out.attributes(at: out.length - 1, effectiveRange: nil)))
          places.append((.infinity, baseline))
        }
        lineBreaks.append(out.length)
        baseline = run.baseline
        if let edge { edges.append(edge) }
        edge = nil
      }
      var text = String.UnicodeScalarView()
      // How much further each glyph stands from the one before it than the font places it.
      var wider: [CGFloat] = []
      for (index, name) in run.glyphs.enumerated() {
        guard let found = character(named: name, in: font as CTFont, key: run.font),
          isRead(found.character)
        else { return nil }
        text.append(found.character)
        let x = run.x + run.offsets[index]
        for _ in 0..<String(found.character).utf16.count { places.append((x, baseline)) }
        var glyph = found.glyph
        let advance =
          glyph == 0
          ? nil : CGFloat(CTFontGetAdvancesForGlyphs(font as CTFont, .horizontal, &glyph, nil, 1))
        if let advance, index + 1 < run.offsets.count {
          wider.append(run.offsets[index + 1] - run.offsets[index] - advance)
        }
        guard !found.character.properties.isWhitespace else { continue }
        edge = (min(edge?.left ?? x, x), max(edge?.right ?? x, x + (advance ?? 0)))
      }
      var attributes: [NSAttributedString.Key: Any] = [
        .font: font, .foregroundColor: tint(run.color).color,
      ]
      // Letter spacing the app set moves every glyph by as much. The middle one of the distances is
      // taken, which two letters that the font itself moves together do not change, and only a
      // point or more: the system font is set a little tighter or wider at each size by itself.
      if wider.count >= 2, case let middle = wider.sorted()[wider.count / 2], abs(middle) >= 1 {
        attributes[.kern] = (middle * 10).rounded() / 10
      }
      out.append(NSAttributedString(string: String(text), attributes: attributes))
    }
    if let edge { edges.append(edge) }
    guard out.length == places.count else { return nil }

    for stroke in strokes {
      // The line belongs to the nearest line of text: under it, or through it.
      guard let near = places.map(\.baseline).min(by: { abs($0 - stroke.y) < abs($1 - stroke.y) })
      else { return nil }
      let key: NSAttributedString.Key = stroke.y > near ? .underlineStyle : .strikethroughStyle
      for (index, place) in places.enumerated()
      where place.baseline == near && place.x >= stroke.from - 0.5 && place.x < stroke.to {
        out.addAttribute(
          key, value: NSUnderlineStyle.single.rawValue, range: NSRange(location: index, length: 1))
      }
    }

    // Two lines or more say which side they sit on: the side, or the middle, that they share.
    var side: String?
    if edges.count > 1, let first = edges.first {
      let near: CGFloat = 1.5
      let left = edges.allSatisfy { abs($0.left - first.left) < near }
      let right = edges.allSatisfy { abs($0.right - first.right) < near }
      let middle = edges.allSatisfy {
        abs(($0.left + $0.right) - (first.left + first.right)) < 2 * near
      }
      side = left && right ? nil : left ? "left" : right ? "right" : middle ? "center" : nil
    }
    return Read(string: out, lineBreaks: lineBreaks, side: side)
  }

  // MARK: Color

  /// What SwiftUI does to the color of what it draws inside an effect.
  enum Filter: Hashable {
    /// Every part of the color is multiplied.
    case multiply(Tone)
    /// The color is made from what is behind, with a matrix of four rows of five numbers.
    case vibrant([CGFloat])
  }

  /// The color that is seen for `tone` inside `filters`, from the outside in. `dark` says what is
  /// behind when the color is made from it: black in the dark appearance, white in the light one. The
  /// SDK does not read what really is behind.
  static func tinted(_ tone: Tone, by filters: [Filter], dark: Bool) -> Tone {
    var out = tone
    for filter in filters.reversed() {
      switch filter {
      case .multiply(let by):
        out = Tone(
          red: out.red * by.red, green: out.green * by.green, blue: out.blue * by.blue,
          alpha: out.alpha * by.alpha)
      case .vibrant(let matrix):
        guard matrix.count == 20 else { continue }
        let behind: [CGFloat] = dark ? [0, 0, 0, 1, 1] : [1, 1, 1, 1, 1]
        func row(_ index: Int) -> CGFloat {
          let sum = (0..<5).reduce(CGFloat(0)) { $0 + matrix[index * 5 + $1] * behind[$1] }
          return sum.isFinite ? min(max(sum, 0), 1) : 0
        }
        out = Tone(red: row(0), green: row(1), blue: row(2), alpha: out.alpha * row(3))
      }
    }
    return out
  }
}
