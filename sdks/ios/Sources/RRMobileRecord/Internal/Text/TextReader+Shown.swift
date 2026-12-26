import CoreText
import UIKit

/// The text the screen showed.
extension TextReader {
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

  /// The ellipsis a text is cut short with.
  static let ellipsis = "\u{2026}"
  private static let ellipsisMark = NSAttributedString.Key("RRMobileEllipsis")

  /// Lays the text out again in the same box, with the system's own text layout, and gives the text the
  /// screen showed: where each line after the first begins, and where the text was cut short when it did
  /// not fit (specs/platforms/ios.md#text). A text that cannot be laid out comes back whole.
  static func shown(
    _ string: NSAttributedString, width: CGFloat, height: CGFloat, lineLimit: Int?, fit: Fit = Fit()
  ) -> Shown {
    var out = Shown(string: string)
    guard width > 0, width.isFinite, string.length > 0 else { return out }
    // One letter is one line.
    guard string.length > 1 else {
      out.lineBreaks = []
      return out
    }
    let text = string.string as NSString
    let paragraph =
      string.attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle
    if fit.cut == false {
      // The view says the whole text was shown. A text on one line has no line breaks to look for.
      if lineLimit == 1 {
        out.lineBreaks = []
        return out
      }
      // A line is as high as its font, or as its paragraph makes it where that is less.
      if let font = string.attribute(.font, at: 0, effectiveRange: nil) as? UIFont,
        height
          < (paragraph.flatMap {
            $0.maximumLineHeight > 0 ? min($0.maximumLineHeight, font.lineHeight) : nil
          } ?? font.lineHeight) * 1.5,
        text.rangeOfCharacter(from: .newlines).location == NSNotFound
      {
        out.lineBreaks = []
        return out
      }
    }

    // A paragraph that is set to be cut short lays out as one line, so the layout wraps by word instead.
    let wrapped = NSMutableAttributedString(attributedString: string)
    wrapped.enumerateAttribute(.paragraphStyle, in: NSRange(location: 0, length: wrapped.length)) {
      value, range, _ in
      guard let paragraph = (value as? NSParagraphStyle)?.mutableCopy() as? NSMutableParagraphStyle,
        paragraph.lineBreakMode != .byWordWrapping, paragraph.lineBreakMode != .byCharWrapping
      else { return }
      paragraph.lineBreakMode = .byWordWrapping
      wrapped.addAttribute(.paragraphStyle, value: paragraph, range: range)
    }
    let storage = NSTextStorage(attributedString: wrapped)
    let layout = NSLayoutManager()
    let container = NSTextContainer(
      size: CGSize(width: width + 0.5, height: .greatestFiniteMagnitude))
    container.lineFragmentPadding = 0
    layout.addTextContainer(container)
    storage.addLayoutManager(layout)
    layout.ensureLayout(for: container)

    var lines: [(start: Int, middle: CGFloat)] = []
    layout.enumerateLineFragments(forGlyphRange: layout.glyphRange(for: container)) {
      rect, _, _, lineGlyphs, _ in
      lines.append(
        (
          layout.characterRange(forGlyphRange: lineGlyphs, actualGlyphRange: nil).location,
          rect.midY
        ))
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
    text.getLineStart(
      nil, end: &paragraphEnd, contentsEnd: &end, for: NSRange(location: start, length: 0))
    let follows = paragraphEnd < text.length
    let piece = NSMutableAttributedString(
      attributedString: string.attributedSubstring(
        from: NSRange(location: start, length: end - start)))
    let whole = NSRange(location: 0, length: piece.length)
    piece.removeAttribute(.paragraphStyle, range: whole)
    let count = piece.length

    func mark(at index: Int) -> [NSAttributedString.Key: Any] {
      guard string.length > 0 else { return [:] }
      var attributes = string.attributes(
        at: min(max(index, 0), string.length - 1), effectiveRange: nil)
      attributes[.link] = nil
      attributes[.attachment] = nil
      return attributes
    }
    func natural(_ line: NSAttributedString) -> CGFloat {
      let line = CTLineCreateWithAttributedString(line)
      return CGFloat(
        CTLineGetTypographicBounds(line, nil, nil, nil) - CTLineGetTrailingWhitespaceWidth(line))
    }

    // `head` letters are kept at the start of the line and the letters from `tail` on at its end.
    var head = count
    var tail = count
    var cut = false
    if count > 0 {
      var tokenAttributes = mark(at: type == .start ? end - 1 : start)
      tokenAttributes[.paragraphStyle] = nil
      tokenAttributes[ellipsisMark] = true
      let token = CTLineCreateWithAttributedString(
        NSAttributedString(string: ellipsis, attributes: tokenAttributes))
      let line = CTLineCreateWithAttributedString(piece)
      if let shortened = CTLineCreateTruncatedLine(line, Double(width) + 0.5, type, token) {
        var kept = IndexSet()
        for run in (CTLineGetGlyphRuns(shortened) as? [CTRun]) ?? [] {
          if (CTRunGetAttributes(run) as NSDictionary)[ellipsisMark] != nil {
            cut = true
          } else {
            let range = CTRunGetStringRange(run)
            if range.length > 0 {
              kept.insert(
                integersIn: max(0, range.location)..<min(count, range.location + range.length))
            }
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
      while head > 0,
        Unicode.Scalar(piece.mutableString.character(at: head - 1)).map(
          CharacterSet.whitespaces.contains) ?? false
      { head -= 1 }
    }

    /// The line with `head` letters kept at its start and the letters from `tail` on at its end.
    func line(_ head: Int, _ tail: Int) -> NSAttributedString {
      let line = NSMutableAttributedString(
        attributedString: piece.attributedSubstring(from: NSRange(location: 0, length: head)))
      if head < tail || follows, count > 0 {
        var attributes = piece.attributes(
          at: min(max(type == .start ? tail : head - 1, 0), count - 1), effectiveRange: nil)
        attributes[.link] = nil
        attributes[.attachment] = nil
        line.append(NSAttributedString(string: ellipsis, attributes: attributes))
      }
      if tail < count {
        line.append(piece.attributedSubstring(from: NSRange(location: tail, length: count - tail)))
      }
      return line
    }
    func space(at index: Int) -> Bool {
      Unicode.Scalar(piece.mutableString.character(at: index)).map(
        CharacterSet.whitespaces.contains) ?? false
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
        let fitting = longer.map { ($0, natural(line($0.head, $0.tail))) }.filter {
          $0.1 <= width + 0.1
        }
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

    let result = NSMutableAttributedString(
      attributedString: string.attributedSubstring(from: NSRange(location: 0, length: start + head))
    )
    if cut {
      result.append(
        NSAttributedString(
          string: ellipsis, attributes: mark(at: type == .start ? start + tail : start + head - 1)))
      if tail < count {
        result.append(
          string.attributedSubstring(from: NSRange(location: start + tail, length: count - tail)))
      }
    }
    if spacing != 0 {
      result.enumerateAttribute(.kern, in: NSRange(location: 0, length: result.length)) {
        value, range, _ in
        let kern = (value as? NSNumber)?.doubleValue ?? 0
        result.addAttribute(.kern, value: NSNumber(value: kern + Double(spacing)), range: range)
      }
    }
    out.string = result
    out.lineBreaks = lines.prefix(room).dropFirst().map(\.start)
    return out
  }
}
