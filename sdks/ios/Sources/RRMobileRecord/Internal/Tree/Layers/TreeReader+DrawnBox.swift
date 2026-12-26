import UIKit

/// What the React Native SDK says a view draws itself.
extension TreeReader {
  /// The background, corners and border a view draws itself, as the React Native SDK gave them
  /// (feature spec 010, rule 20). They take the place of what its layer says.
  func drawn(_ box: DrawnBox, view: UIView, largest: CGFloat, into node: Node) {
    let traits = view.traitCollection
    if let color = box.backgroundColor, let hex = Colors.hex(color, in: traits),
      Colors.alpha(of: hex) > 0
    {
      node.style.backgroundColor = hex
    }
    // A gradient over the color, read as any gradient layer is.
    if let gradient = box.backgroundGradient {
      self.gradient(of: gradient, into: node, traits: traits)
    }
    if box.cornerRadii.count == 4 {
      let radii = box.cornerRadii.map { $0.isFinite && $0 > 0 ? min($0, largest) : 0 }
      if radii.contains(where: { $0 > 0 }) {
        node.style.borderRadius = Set(radii).count == 1 ? [radii[0]] : radii
      }
    }
    // A border that is the same on every side is the box's; any other is a drawing (`sides`).
    if let (width, hex) = TreeReader.evenBorder(of: box, traits: traits) {
      node.style.borderWidth = width
      node.style.borderColor = hex
    }
  }

  /// The width and color of a border that is the same on every side and can be seen. Nil when there
  /// is none, or when its sides differ.
  static func evenBorder(of box: DrawnBox, traits: UITraitCollection) -> (CGFloat, String)? {
    guard box.borderWidths.count == 4, box.borderColors.count == 4 else { return nil }
    let width = box.borderWidths[0]
    guard width > 0, width.isFinite, box.borderWidths.allSatisfy({ $0 == width }) else {
      return nil
    }
    let colors = box.borderColors.map { $0.flatMap { Colors.hex($0, in: traits) } }
    guard let hex = colors[0], colors.allSatisfy({ $0 == hex }), Colors.alpha(of: hex) > 0 else {
      return nil
    }
    return (width, hex)
  }

  /// A border whose sides differ, as React Native draws it: each side from the outer edge to the
  /// inner one, in its own color, cut to the ring between the two edges (feature spec 010, rule 20).
  /// Nil when the border is the same all around, none of it can be seen, or its paths are longer than
  /// the option `maxDrawingLength`.
  func sides(of box: DrawnBox, layer: CALayer, view: UIView, traits: UITraitCollection)
    -> Node?
  {
    guard box.borderWidths.count == 4, box.borderColors.count == 4,
      TreeReader.evenBorder(of: box, traits: traits) == nil
    else { return nil }
    let size = view.bounds.size
    guard size.width > 0, size.height > 0 else { return nil }
    let w = box.borderWidths.map { $0.isFinite ? max($0, 0) : 0 }
    let (top, right, bottom, left) = (w[0], w[1], w[2], w[3])
    let width = size.width
    let height = size.height
    // Where the inner edge's corners are.
    let inner = CGRect(
      x: left, y: top, width: max(width - left - right, 0), height: max(height - top - bottom, 0))
    let corners: [[CGPoint]] = [
      [
        CGPoint(x: 0, y: 0), CGPoint(x: width, y: 0), CGPoint(x: inner.maxX, y: inner.minY),
        CGPoint(x: inner.minX, y: inner.minY),
      ],
      [
        CGPoint(x: width, y: 0), CGPoint(x: width, y: height),
        CGPoint(x: inner.maxX, y: inner.maxY), CGPoint(x: inner.maxX, y: inner.minY),
      ],
      [
        CGPoint(x: width, y: height), CGPoint(x: 0, y: height),
        CGPoint(x: inner.minX, y: inner.maxY), CGPoint(x: inner.maxX, y: inner.maxY),
      ],
      [
        CGPoint(x: 0, y: height), CGPoint(x: 0, y: 0), CGPoint(x: inner.minX, y: inner.minY),
        CGPoint(x: inner.minX, y: inner.maxY),
      ],
    ]
    let longest = options.maxDrawingLength
    var length = 0
    var paths: [JSONValue] = []
    for side in 0..<4 where w[side] > 0 {
      guard let color = box.borderColors[side], let hex = Colors.hex(color, in: traits),
        Colors.alpha(of: hex) > 0
      else { continue }
      let path = CGMutablePath()
      path.addLines(between: corners[side])
      path.closeSubpath()
      guard let data = Pictures.pathData(path, longest: longest) else { return nil }
      length += data.utf8.count
      paths.append(["type": "path", "d": .string(data), "fill": .string(hex)])
    }
    guard !paths.isEmpty else { return nil }
    let largest = min(width, height) / 2
    let radii =
      box.cornerRadii.count == 4
      ? box.cornerRadii.map { $0.isFinite && $0 > 0 ? min($0, largest) : 0 } : [0, 0, 0, 0]
    var children: [JSONValue] = paths
    if radii.contains(where: { $0 > 0 }) {
      // Round corners: the sides are cut to the ring, whose inner corners are rounder by less.
      let ring = TreeReader.roundedRect(CGRect(origin: .zero, size: size), radii: radii)
      let innerRadii = [
        max(radii[0] - max(left, top), 0), max(radii[1] - max(right, top), 0),
        max(radii[2] - max(right, bottom), 0), max(radii[3] - max(left, bottom), 0),
      ]
      if inner.width > 0, inner.height > 0 {
        ring.addPath(TreeReader.roundedRect(inner, radii: innerRadii))
      }
      guard let clip = Pictures.pathData(ring, longest: longest) else { return nil }
      length += clip.utf8.count
      children = [
        [
          "type": "group", "clip": .string(clip), "clipRule": "evenodd",
          "children": .array(paths),
        ]
      ]
    }
    guard length <= longest else { return nil }
    let node = Node(id: ids.id(for: layer), type: .image, frame: CGRect(origin: .zero, size: size))
    node.fit = "fill"
    node.vector = [
      "width": .number(r2(width)), "height": .number(r2(height)), "children": .array(children),
    ]
    return node
  }

  /// A rectangle with a radius for each corner: top left, top right, bottom right, bottom left.
  static func roundedRect(_ rect: CGRect, radii: [CGFloat]) -> CGMutablePath {
    let most = min(rect.width, rect.height) / 2
    let r = radii.map { min(max($0, 0), most) }
    let path = CGMutablePath()
    path.move(to: CGPoint(x: rect.minX + r[0], y: rect.minY))
    path.addLine(to: CGPoint(x: rect.maxX - r[1], y: rect.minY))
    path.addArc(
      tangent1End: CGPoint(x: rect.maxX, y: rect.minY),
      tangent2End: CGPoint(x: rect.maxX, y: rect.minY + r[1]), radius: r[1])
    path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - r[2]))
    path.addArc(
      tangent1End: CGPoint(x: rect.maxX, y: rect.maxY),
      tangent2End: CGPoint(x: rect.maxX - r[2], y: rect.maxY), radius: r[2])
    path.addLine(to: CGPoint(x: rect.minX + r[3], y: rect.maxY))
    path.addArc(
      tangent1End: CGPoint(x: rect.minX, y: rect.maxY),
      tangent2End: CGPoint(x: rect.minX, y: rect.maxY - r[3]), radius: r[3])
    path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r[0]))
    path.addArc(
      tangent1End: CGPoint(x: rect.minX, y: rect.minY),
      tangent2End: CGPoint(x: rect.minX + r[0], y: rect.minY), radius: r[0])
    path.closeSubpath()
    return path
  }

  /// One box shadow of a React Native view (feature spec 010, rule 25): a box as large as the view
  /// with the shadow, and nothing else. A shadow that is larger than the box all around is a box
  /// that much larger with a border as wide in the shadow's color, and any blur outside it. A shadow
  /// drawn inside the box is not recorded: the format has none.
  func shadow(
    _ shadow: DrawnShadow, of box: DrawnBox, layer: CALayer, view: UIView, traits: UITraitCollection
  ) -> Node? {
    guard !shadow.inset, let color = shadow.color, let hex = Colors.hex(color, in: traits),
      Colors.alpha(of: hex) > 0,
      [shadow.offsetX, shadow.offsetY, shadow.blur, shadow.spread].allSatisfy(\.isFinite)
    else { return nil }
    let spread = max(0, shadow.spread)
    let blur = max(0, shadow.blur)
    var frame = CGRect(origin: .zero, size: view.bounds.size)
    guard frame.width > 0, frame.height > 0 else { return nil }
    let node = Node(id: ids.id(for: layer), type: .view, frame: frame)
    if spread > 0 {
      frame = frame.insetBy(dx: -spread, dy: -spread).offsetBy(
        dx: shadow.offsetX, dy: shadow.offsetY)
      node.frame = frame
      node.style.borderWidth = spread
      node.style.borderColor = hex
      if blur > 0 { node.style.shadow = Shadow(color: hex, offsetX: 0, offsetY: 0, blur: blur) }
    } else {
      guard blur > 0 || shadow.offsetX != 0 || shadow.offsetY != 0 else { return nil }
      node.style.shadow = Shadow(
        color: hex, offsetX: shadow.offsetX, offsetY: shadow.offsetY, blur: blur)
    }
    if box.cornerRadii.count == 4 {
      let radii = box.cornerRadii.map {
        $0.isFinite && $0 > 0 ? min($0 + spread, min(frame.width, frame.height) / 2) : 0
      }
      if radii.contains(where: { $0 > 0 }) {
        node.style.borderRadius = Set(radii).count == 1 ? [radii[0]] : radii
      }
    }
    return node
  }

  /// A view's outline, as a box around it that holds only a border (feature spec 010, rule 20).
  func outline(of box: DrawnBox, layer: CALayer, view: UIView, traits: UITraitCollection)
    -> Node?
  {
    guard box.outlineWidth > 0, box.outlineWidth.isFinite, box.outlineOffset.isFinite,
      let color = box.outlineColor,
      let hex = Colors.hex(color, in: traits), Colors.alpha(of: hex) > 0
    else { return nil }
    let out = box.outlineOffset + box.outlineWidth
    let frame = view.bounds.insetBy(dx: -out, dy: -out).offsetBy(
      dx: -view.bounds.minX, dy: -view.bounds.minY)
    guard frame.width > 0, frame.height > 0 else { return nil }
    let node = Node(id: ids.id(for: layer), type: .view, frame: frame)
    node.style.borderWidth = box.outlineWidth
    node.style.borderColor = hex
    if box.cornerRadii.count == 4 {
      // React Native rounds an outline's corner only where the box's corner is round.
      let radii = box.cornerRadii.map {
        $0.isFinite && $0 > 0 ? min($0 + out, min(frame.width, frame.height) / 2) : 0
      }
      if radii.contains(where: { $0 > 0 }) {
        node.style.borderRadius = Set(radii).count == 1 ? [radii[0]] : radii
      }
    }
    return node
  }
}
