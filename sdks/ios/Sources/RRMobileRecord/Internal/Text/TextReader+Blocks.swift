import UIKit

/// Text that flows around a shape.
extension TextReader {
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
  static func blocks(of string: NSAttributedString, width: CGFloat, like given: NSTextContainer)
    -> [Block]
  {
    guard string.length > 0, width > 0, width.isFinite else { return [] }
    let height =
      given.size.height > 0 && given.size.height.isFinite
      ? given.size.height : CGFloat.greatestFiniteMagnitude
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
    layout.enumerateLineFragments(forGlyphRange: layout.glyphRange(for: container)) {
      rect, _, _, glyphs, _ in
      let characters = layout.characterRange(forGlyphRange: glyphs, actualGlyphRange: nil)
      guard characters.length > 0 else { return }
      let line = CGRect(
        x: rect.minX + padding, y: rect.minY, width: max(0, rect.width - 2 * padding),
        height: rect.height)
      if var last = blocks.last, abs(last.frame.minX - line.minX) < 0.5,
        abs(last.frame.width - line.width) < 0.5,
        abs(last.frame.maxY - line.minY) < 0.5
      {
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
}
