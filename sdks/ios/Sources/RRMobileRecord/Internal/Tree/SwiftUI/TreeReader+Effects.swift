import SwiftUI
import UIKit

/// The effects of a display list: what SwiftUI does to the items inside one.
extension TreeReader {
  func effect(
    _ name: String, _ inner: Any?, list: Any?, frame: CGRect, id: Int, host: Int, context: Context
  ) throws -> Node? {
    let node = Node(id: id, type: .view, frame: frame)
    var context = context
    let unmaskedItself = context.unmaskedItself
    context.unmaskedItself = false
    var shadow: Shadow?
    var shift = CGPoint.zero
    // What lies over a scrolling view and does not scroll with it, and whether the view has any such thing.
    var over: [Node] = []
    var held = false

    switch name {
    case "opacity":
      if let opacity = inner as? Float {
        if opacity <= 0.001 { return nil }
        if opacity < 1 { node.style.opacity = Double(opacity) }
      }
    case "clip":
      node.style.clip = true
      if let inner, let path = Reflect.child(inner, ".0"),
        let radius = TreeReader.cornerRadius(of: path, in: frame.size)
      {
        node.style.borderRadius = [radius]
      }
    case "transform":
      if let inner {
        let (kind, data) = Reflect.enumCase(inner)
        if kind == "rotation", let data,
          let radians = Reflect.value(data, "angle", "radians") as? Double,
          let anchor = Reflect.child(data, "anchor") as? CGPoint, frame.width > 0, frame.height > 0
        {
          node.style.transform = Transform(
            rotation: radians * 180 / .pi, originX: Double(anchor.x / frame.width),
            originY: Double(anchor.y / frame.height)
          )
        } else if kind == "affine", let affine = data as? CGAffineTransform {
          let (transform, move) = Geometry.split(affine, size: frame.size)
          node.frame.origin.x += move.x
          node.frame.origin.y += move.y
          if !transform.isIdentity { node.style.transform = transform }
        }
      }
    case "filter":
      if let inner {
        let (kind, data) = Reflect.enumCase(inner)
        if kind == "shadow", let data, let color = Colors.resolved(Reflect.child(data, "color")),
          color.opacity > 0,
          let radius = Reflect.child(data, "radius") as? CGFloat
        {
          let offset = Reflect.child(data, "offset") as? CGSize ?? .zero
          shadow = Shadow(
            color: Colors.hex(color), offsetX: offset.width, offsetY: offset.height,
            blur: radius * 2)
        } else if kind == SwiftUINames.blurFilter, let data,
          let radius = Reflect.child(data, SwiftUINames.blurRadius) as? CGFloat,
          radius.isFinite, radius > 0
        {
          node.style.blur = radius * 2
        } else if kind == SwiftUINames.colorMultiplyFilter, let color = Colors.resolved(data) {
          // The color of a text or a symbol in the style of its place, such as on a material.
          context.filters.append(
            .multiply(
              DrawnText.Tone(
                red: CGFloat(color.red), green: CGFloat(color.green), blue: CGFloat(color.blue),
                alpha: CGFloat(color.opacity)
              )))
        } else if kind == SwiftUINames.vibrantFilter, let data,
          let matrix = TreeReader.colorMatrix(data)
        {
          context.filters.append(.vibrant(matrix))
        }
      }
    case SwiftUINames.glassShape:
      // From iOS 26: a shape drawn in a style, which glass is one of.
      if let inner, Blur.isGlass(Reflect.child(inner, SwiftUINames.shapeStyle)) {
        node.style.backdropBlur = 2 * Blur.glassRadius
        node.style.backgroundColor = Blur.glassTint(dark: dark)
        if case .value(let elements) = Reflect.path(inner, SwiftUINames.glassShapePath),
          let first = Mirror(reflecting: elements).children.first?.value,
          let path = Reflect.child(first, SwiftUINames.glassShapeElementPath),
          let radius = TreeReader.cornerRadius(of: path, in: frame.size)
        {
          node.style.borderRadius = [radius]
        }
      }
    case "properties":
      // The bits are kept in 8 bits on iOS 17 and 18, and in 32 on iOS 26.
      if let inner, let raw = Reflect.bits(Reflect.child(inner, "rawValue")) {
        // A lazy stack or grid keeps an item that scrolled away to use it again. It stays in the
        // list, at a place where it is not, and is not drawn.
        if raw & SwiftUINames.hiddenForReuseBit != 0 { return nil }
        // `rrUnmask()` on the same view wins.
        if raw & SwiftUINames.privacySensitiveBit != 0, !unmaskedItself { context.mask = true }
      }
    case "platformGroup":
      // The view SwiftUI draws a group of items in. A scrolling view's items are placed in its content.
      if let container = inner as? UIView,
        let scroll = (container as? UIScrollView)
          ?? container.subviews.lazy.compactMap({ $0 as? UIScrollView }).first
      {
        let inset = scroll.adjustedContentInset
        node.id = ids.id(for: scroll)
        node.scroll = CGPoint(
          x: max(0, scroll.contentOffset.x + inset.left),
          y: max(0, scroll.contentOffset.y + inset.top))
        node.contentSize = TreeReader.contentSize(of: scroll)
        shift = CGPoint(x: inset.left, y: inset.top)
        for edge in Blur.scrollEdges(in: scroll) {
          // An edge that is not shown now is shown once the view scrolls. The view is held from
          // the start, so that it does not move in the tree then.
          held = true
          let place = edge.convert(edge.bounds.origin, to: scroll)
          let origin = CGPoint(x: place.x - scroll.bounds.minX, y: place.y - scroll.bounds.minY)
          if let read = try view(edge, at: origin, context: context) { over.append(read) }
        }
      }
    default:
      // An effect that changes nothing the format records, or one the SDK does not know, is a plain view.
      break
    }

    if let list { node.children = try items(of: list, host: host, parent: id, context: context) }
    // A fill cut to the letters of a text, as `foregroundStyle` with a gradient draws a text
    // (specs/platforms/ios.md#text, rule 21).
    if name == "mask", let mask = inner.flatMap({ Reflect.child($0, ".0") }),
      let letters = TreeReader.filledLetters(
        content: node.children, mask: try items(of: mask, host: host, parent: id, context: context))
    {
      node.children = letters
    }
    if name == "clip", node.children.count == 1, let material = node.children.first,
      material.type == .view,
      material.children.isEmpty, let strength = material.style.backdropBlur,
      material.frame.origin == .zero, material.frame.size == frame.size
    {
      // A material that fills the shape it is cut to is one wireframe: the shape, which blurs what is behind it.
      node.style.backdropBlur = strength
      node.style.backgroundColor = material.style.backgroundColor
      node.children = []
    }
    if node.children.count == 1, node.children[0].edge != nil {
      // An effect SwiftUI put around a marker's view. The view belongs to the list this effect is in.
      let only = node.children[0]
      only.frame.origin.x += node.frame.minX + shift.x
      only.frame.origin.y += node.frame.minY + shift.y
      return only
    }
    for child in node.children {
      if shift != .zero {
        child.frame.origin.x += shift.x
        child.frame.origin.y += shift.y
      }
      guard let shadow else { continue }
      if child.type == .text {
        child.style.textShadow = shadow
      } else if child.style.backgroundColor != nil || child.style.backgroundGradient != nil
        || child.type == .image
      {
        child.style.shadow = shadow
      }
    }
    // A pinned header and whatever else kept its place while the view scrolled lies over it too.
    let pinned = keptPlaces.staying(in: node)
    guard held else {
      return pinned.isEmpty ? TreeReader.simplify(node) : TreeReader.held(node, with: pinned)
    }
    // The scrolling view and what lies over it are held by one view, so that only the first scrolls.
    let holder = Node(
      id: ids.id(for: ItemKey(host: host, identity: 0, parent: id, index: 0, kind: "over")),
      type: .view, frame: node.frame)
    node.frame.origin = .zero
    holder.children = [node] + pinned + over
    return holder
  }

  /// The texts of a mask filled with what the mask cuts, when that is one fill of a color or a
  /// gradient and the mask holds texts and nothing else that draws. Nil otherwise.
  static func filledLetters(content: [Node], mask: [Node]) -> [Node]? {
    guard content.count == 1, let fill = content.first, fill.type == .view, fill.children.isEmpty,
      fill.style.transform == nil, fill.frame.width > 0, fill.frame.height > 0
    else { return nil }
    let gradient = fill.style.backgroundGradient
    guard let color = fill.style.backgroundColor ?? gradient?.stops.first?.color else { return nil }
    var texts: [Node] = []
    func collect(_ node: Node, at origin: CGPoint) -> Bool {
      let frame = node.frame.offsetBy(dx: origin.x, dy: origin.y)
      switch node.type {
      case .text:
        node.frame = frame
        texts.append(node)
        return true
      case .view:
        // A view around the texts that draws nothing itself.
        var drawn = node.style
        drawn.clip = false
        drawn.opacity = nil
        guard drawn.isEmpty else { return false }
        return node.children.allSatisfy { collect($0, at: frame.origin) }
      default:
        return false
      }
    }
    guard mask.allSatisfy({ collect($0, at: .zero) }), !texts.isEmpty else { return nil }
    for text in texts {
      text.style.color = color
      text.style.colorGradient = gradient.map {
        TreeReader.gradient($0, from: fill.frame, to: text.frame)
      }
      // The colors of the letters of a mask only say where it cuts.
      text.spans = text.spans?.compactMap { span in
        var span = span
        span.style.color = nil
        return span.style.isEmpty && !span.link ? nil : span
      }
      if text.spans?.isEmpty == true { text.spans = nil }
    }
    return texts
  }

  /// A gradient placed in one box, as fractions of another (specs/format/wireframes.md#gradients, rule 1).
  static func gradient(_ gradient: Gradient, from box: CGRect, to other: CGRect) -> Gradient {
    guard other.width > 0, other.height > 0 else { return gradient }
    func place(_ point: CGPoint) -> CGPoint {
      CGPoint(
        x: (box.minX + point.x * box.width - other.minX) / other.width,
        y: (box.minY + point.y * box.height - other.minY) / other.height)
    }
    var out = gradient
    if out.linear {
      out.from = place(out.from)
      out.to = place(out.to)
    } else {
      out.center = place(out.center)
    }
    return out
  }

  /// The twenty numbers of a color matrix of SwiftUI's, row by row.
  static func colorMatrix(_ value: Any) -> [CGFloat]? {
    let matrix = Reflect.child(value, SwiftUINames.vibrantMatrix) ?? value
    var out: [CGFloat] = []
    for row in 1...4 {
      for column in 1...5 {
        guard let number = Reflect.child(matrix, "m\(row)\(column)") as? Float else { return nil }
        out.append(CGFloat(number))
      }
    }
    return out
  }

  /// The corner radius of a path that is a rounded rectangle or an ellipse, and nil for any other path.
  private static func cornerRadius(of path: Any, in size: CGSize) -> CGFloat? {
    guard let storage = Reflect.child(path, "storage") else { return nil }
    let (kind, payload) = Reflect.enumCase(storage)
    let largest = min(size.width, size.height) / 2
    if kind == "roundedRect", let payload,
      let corner = Reflect.child(payload, "cornerSize") as? CGSize
    {
      return min(min(corner.width, corner.height), largest)
    }
    return kind == "ellipse" ? largest : nil
  }
}
