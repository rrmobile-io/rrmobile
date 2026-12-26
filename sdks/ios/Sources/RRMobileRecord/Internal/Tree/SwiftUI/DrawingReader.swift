import UIKit

/// Reads what SwiftUI hands to its renderer as a drawing. Used on the main thread only.
final class DrawingReader {
  /// The option `maxDrawingLength`.
  private let longest: Int
  /// The text of each drawing that was read, kept while SwiftUI keeps the drawing.
  private let drawings = NSMapTable<AnyObject, DrawnRead>.weakToStrongObjects()
  /// The drawings that are too long to be a text, by the ID of their wireframe.
  private var longDrawings: Set<Int> = []

  init(longest: Int) { self.longest = longest }

  /// What was read from a drawing, and what it was read with.
  final class DrawnRead {
    let filters: [DrawnText.Filter]
    let dark: Bool
    let read: DrawnText.Read?
    /// The drawing as paths, for one that is not a text.
    let picture: DrawnPaths.Picture?

    init(
      filters: [DrawnText.Filter], dark: Bool, read: DrawnText.Read?, picture: DrawnPaths.Picture?
    ) {
      self.filters = filters
      self.dark = dark
      self.read = read
      self.picture = picture
    }
  }

  /// The text a drawing draws, when it draws a text and nothing else that the SDK does not know
  /// (specs/platforms/ios.md#text, rules 10 to 15). The drawing is asked for its description once.
  func read(
    _ inner: Any, frame: CGRect, id: Int, context: TreeReader.Context, dark: Bool, rightToLeft: Bool
  ) -> Node? {
    guard !longDrawings.contains(id), let object = Reflect.child(inner, ".0") as? NSObject,
      NSStringFromClass(type(of: object)).contains(SwiftUINames.drawingContents)
    else { return nil }
    // The drawing's box is the part of the text's box that has ink in it. The glyphs are placed in the
    // text's box, which begins this much before.
    let moved = Reflect.child(inner, ".1") as? CGPoint ?? .zero
    guard abs(moved.x) < 4096, abs(moved.y) < 4096 else { return nil }
    let box = CGRect(
      x: frame.minX - moved.x, y: frame.minY - moved.y, width: frame.width + moved.x,
      height: frame.height + moved.y)
    guard box.width > 0, box.height > 0 else { return nil }
    var kept = drawings.object(forKey: object)
    if kept == nil || kept?.filters != context.filters || kept?.dark != dark {
      let description = object.debugDescription
      if description.utf8.count > DrawnText.longest {
        // Something large, such as a canvas. It is not asked again: its description costs time.
        if longDrawings.count > 4096 { longDrawings.removeAll() }
        longDrawings.insert(id)
        return nil
      }
      let filters = context.filters
      let read = DrawnText.read(description) { DrawnText.tinted($0, by: filters, dark: dark) }
      // A drawing that is no text may be a picture in one color, drawn as paths.
      let picture =
        read != nil
        ? nil
        : DrawnPaths.picture(description, size: box.size, longest: longest) {
          DrawnText.tinted($0, by: filters, dark: dark)
        }
      let fresh = DrawnRead(filters: filters, dark: dark, read: read, picture: picture)
      drawings.setObject(fresh, forKey: object)
      kept = fresh
    }
    if let picture = kept?.picture {
      let node = Node(id: id, type: .image, frame: box)
      node.fit = "fill"
      node.isOneColor = true
      node.maskDecision = context.mask
      // In a masked view a picture is an empty image box, as an icon is there.
      if context.mask != true { node.vector = picture.vector }
      return node
    }
    guard let read = kept?.read else { return nil }
    let node = Node(id: id, type: .text, frame: box)
    node.maskDecision = context.mask
    TextReader.fill(
      node, shown: read.string, lineBreaks: read.lineBreaks, side: read.side,
      rightToLeft: rightToLeft)
    return node
  }
}
