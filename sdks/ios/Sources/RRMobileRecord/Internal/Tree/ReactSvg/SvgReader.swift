import UIKit

/// Reads the shapes of react-native-svg from the views the library keeps for them, and runs none of
/// its drawing code (feature spec 010, rules 34 to 39). Main thread only.
final class SvgReader {
  enum Result {
    /// The drawing's `vector`, or nil when it is longer than the option `maxDrawingLength`.
    case drawing(JSONValue?)
    /// The library has not drawn the view yet, so it shows nothing (rule 38).
    case nothing
    /// The view is a placeholder (rules 36, 37 and 39).
    case unreadable
  }

  /// What was read, and what it was read from: the library makes the outline of the views right in
  /// the `<Svg>` anew when anything inside them changes. The outlines are held, so that a new one is
  /// never at the address of an old one.
  private final class Kept {
    let tops: [ObjectIdentifier]
    let paths: [CGPath]
    let color: UIColor?
    let transform: CGAffineTransform
    let size: CGSize
    let dark: Bool
    let result: Result

    init(
      tops: [ObjectIdentifier], paths: [CGPath], color: UIColor?, transform: CGAffineTransform,
      size: CGSize, dark: Bool, result: Result
    ) {
      self.tops = tops
      self.paths = paths
      self.color = color
      self.transform = transform
      self.size = size
      self.dark = dark
      self.result = result
    }
  }

  private let longest: Int
  private let kept = NSMapTable<UIView, Kept>.weakToStrongObjects()
  /// How often shapes were read, for the tests.
  private(set) var readings = 0

  /// - Parameter longest: the option `maxDrawingLength`.
  init(longest: Int) {
    self.longest = longest
  }

  /// What `view` shows, or nil when it is not the view of an `<Svg>`.
  /// - Parameter blocks: whether the app blocks a view inside the `<Svg>`.
  func read(_ view: UIView, traits: UITraitCollection, blocks: (UIView) -> Bool) -> Result? {
    guard SvgNode.kind(of: view) == .svg else { return nil }
    // Asked every time: what the app blocks can change with nothing drawn anew (rule 37).
    if holdsBlocked(view, blocks) { return .unreadable }
    do {
      return try refreshed(view, traits: traits)
    } catch {
      return .unreadable
    }
  }

  private func holdsBlocked(_ view: UIView, _ blocks: (UIView) -> Bool) -> Bool {
    view.subviews.contains { blocks($0) || holdsBlocked($0, blocks) }
  }

  private func refreshed(_ view: UIView, traits: UITraitCollection) throws -> Result {
    let tops = view.subviews.filter { SvgNode.kind(of: $0) != nil }
    let before = kept.object(forKey: view)
    var paths: [CGPath] = []
    for top in tops {
      if let path = try SvgNode.path("path", of: top) { paths.append(path) }
    }
    let same = before.map { $0.tops == tops.map(ObjectIdentifier.init) } ?? false
    guard !tops.isEmpty, paths.count == tops.count else {
      // Something changed, and the library has not drawn it yet.
      if same, let before { return before.result }
      kept.removeObject(forKey: view)
      return .nothing
    }
    let color = try SvgNode.object("color", of: view) as? UIColor
    let transform = try SvgNode.transform("viewBoxTransform", of: view)
    let dark = traits.userInterfaceStyle == .dark
    if same, let before, before.color == color, before.transform == transform,
      before.size == view.bounds.size, before.dark == dark,
      zip(before.paths, paths).allSatisfy({ $0 === $1 })
    {
      return before.result
    }
    readings += 1
    var drawing = SvgDrawing(traits: traits, longest: longest)
    let result: Result
    do {
      result = .drawing(try drawing.vector(of: view))
    } catch is SvgDrawing.TooLong {
      result = .drawing(nil)
    } catch {
      result = .unreadable
    }
    kept.setObject(
      Kept(
        tops: tops.map(ObjectIdentifier.init), paths: paths, color: color, transform: transform,
        size: view.bounds.size, dark: dark, result: result), forKey: view)
    return result
  }
}

extension TreeReader {
  /// The shapes of an `<Svg>` of react-native-svg as one drawing with its box. False for any other view.
  func svgContent(of view: UIView, node: Node, traits: UITraitCollection) -> Bool {
    let result = svgs.read(view, traits: traits) { [options] inner in
      UIKitMarkers.words(of: inner).contains(.block)
        || {
          let (first, second) = TreeReader.identifiers(of: inner)
          let both = [first, second].compactMap { $0 }
          return options.blockSelector.contains { matcher in both.contains { matcher.matches($0) } }
        }()
    }
    guard let result else { return false }
    let frame = CGRect(origin: .zero, size: view.bounds.size)
    switch result {
    case .drawing(let vector):
      let drawing = part("svg", of: node, frame: frame)
      drawing.type = .image
      drawing.fit = "fill"
      drawing.vector = vector
      node.children.append(drawing)
    case .nothing:
      break
    case .unreadable:
      let drawing = part("drawing", of: node, frame: frame)
      drawing.type = .placeholder
      drawing.label = "drawing"
      node.children.append(drawing)
    }
    return true
  }
}
