import CoreGraphics

/// Where the children of scrolling views were when they were last read, to know those that do not
/// scroll with their view. Used on the main thread only.
final class KeptPlaces {
  /// Where a child of a scrolling view was when it was last read, how far the view had scrolled then,
  /// and whether the child stays in place on the screen.
  private struct Kept {
    var place: CGPoint
    var scroll: CGPoint
    var stays: Bool
    var reading: Int
  }

  private var kept: [Int: Kept] = [:]
  private var reading = 0

  func startReading() { reading += 1 }

  /// What was not read this time is gone from its scrolling view.
  func endReading() {
    kept = kept.filter { $0.value.reading == reading }
  }

  /// How far a place may be off, in points, and still count as the same place. A scrolling view moves
  /// by a pixel at least, which is a third of a point on most iPhones.
  static let samePlace: CGFloat = 0.1

  /// Takes out of a scrolling view's children those that kept their place on the screen while the view
  /// scrolled, such as a pinned section header (specs/platforms/ios.md#scrolling, rule 3), and gives
  /// them back at their places in the view's box. A child is known by two readings: between them the
  /// view scrolled, and the child moved in the content by as much. A child that kept its place in the
  /// content scrolls with it. One that did neither stays what it was.
  func staying(in node: Node) -> [Node] {
    guard let scroll = node.scroll else { return [] }
    let near = KeptPlaces.samePlace
    var content: [Node] = []
    var over: [Node] = []
    for child in node.children {
      let place = child.frame.origin
      var stays = false
      if let was = kept[child.id] {
        let scrolled = CGPoint(x: scroll.x - was.scroll.x, y: scroll.y - was.scroll.y)
        let moved = CGPoint(x: place.x - was.place.x, y: place.y - was.place.y)
        if abs(scrolled.x) < 2 * near, abs(scrolled.y) < 2 * near {
          stays = was.stays
        } else if abs(moved.x - scrolled.x) < near, abs(moved.y - scrolled.y) < near {
          stays = true
        } else if abs(moved.x) < near, abs(moved.y) < near {
          stays = false
        } else {
          stays = was.stays
        }
      }
      kept[child.id] = Kept(place: place, scroll: scroll, stays: stays, reading: reading)
      if stays {
        child.frame.origin.x -= scroll.x
        child.frame.origin.y -= scroll.y
        over.append(child)
      } else {
        content.append(child)
      }
    }
    node.children = content
    return over
  }
}
