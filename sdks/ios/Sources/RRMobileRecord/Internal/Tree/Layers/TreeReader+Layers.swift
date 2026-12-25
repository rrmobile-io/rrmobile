import UIKit

extension TreeReader {
  /// The wireframe of a layer the app added, with its sublayers; nil for one that shows nothing.
  func layer(_ layer: CALayer, at origin: CGPoint, context: Context, traits: UITraitCollection)
    -> Node?
  {
    guard !layer.isHidden, layer.opacity > 0.01, origin.x.isFinite, origin.y.isFinite else {
      return nil
    }
    let kind = Layers.kind(of: layer)
    guard kind != .leftOut else { return nil }
    let size = layer.bounds.size
    // A shape layer draws its path whatever its size; any other layer needs one.
    guard kind == .shape || (size.width > 0 && size.height > 0) else { return nil }
    let id = ids.id(for: layer)
    let node = Node(id: id, type: .view, frame: CGRect(origin: origin, size: size))

    switch kind {
    case .video, .camera, .drawing:
      guard size.width > 0, size.height > 0 else { return nil }
      node.type = .placeholder
      node.label = kind == .video ? "video" : kind == .camera ? "camera" : "drawing"
      placeLayer(layer, node: node)
      return node
    default:
      break
    }

    style(of: layer, into: node, traits: traits)
    var content: Node?
    switch kind {
    case .shape:
      content = shape(of: layer as! CAShapeLayer, id: id, traits: traits)
    case .gradient:
      gradient(of: layer as! CAGradientLayer, into: node, traits: traits)
    case .text:
      content = text(of: layer as! CATextLayer, id: id, context: context, traits: traits)
    case .picture:
      guard let picture = picture(of: layer, id: id, context: context) else { return nil }
      content = picture
    default:
      break
    }
    if content == nil, let mask = layer.mask, TreeReader.holdsNothing(layer),
      let letters = letters(
        of: mask, filling: node, box: layer.bounds, context: context, traits: traits)
    {
      node.children = [letters]
      return node
    }
    if let content { node.children.append(content) }
    node.children += sublayers(of: layer, context: context, traits: traits)
    return TreeReader.simplify(node)
  }

  /// The layers inside a layer the app added, from back to front, as Core Animation draws them.
  func sublayers(of layer: CALayer, context: Context, traits: UITraitCollection) -> [Node] {
    guard let sublayers = layer.sublayers, !sublayers.isEmpty else { return [] }
    let bounds = layer.bounds.origin
    return TreeReader.drawOrder(sublayers).compactMap { sub in
      self.layer(sub, at: TreeReader.origin(of: sub, in: bounds), context: context, traits: traits)
    }
  }

  /// The layers in the order they are drawn: by `zPosition`, and in their order where it is the same.
  static func drawOrder(_ layers: [CALayer]) -> [CALayer] {
    guard layers.contains(where: { $0.zPosition != 0 }) else { return layers }
    return layers.enumerated().sorted {
      ($0.element.zPosition, $0.offset) < ($1.element.zPosition, $1.offset)
    }.map(\.element)
  }

  /// Where a layer's box lies in the layer around it, before its own transform.
  static func origin(of layer: CALayer, in bounds: CGPoint) -> CGPoint {
    let anchor = layer.anchorPoint
    let size = layer.bounds.size
    return CGPoint(
      x: layer.position.x - size.width * anchor.x - bounds.x,
      y: layer.position.y - size.height * anchor.y - bounds.y)
  }

  /// What a layer says of its look, as a view's layer says it (specs/platforms/ios.md#uikit-views).
  private func style(of layer: CALayer, into node: Node, traits: UITraitCollection) {
    let size = layer.bounds.size
    if layer is CAShapeLayer == false, let color = layer.backgroundColor,
      let hex = Colors.hex(color), Colors.alpha(of: hex) > 0
    {
      node.style.backgroundColor = hex
    }
    let largest = min(size.width, size.height) / 2
    if layer.cornerRadius > 0, largest > 0 {
      let radius = min(layer.cornerRadius, largest)
      let corners = layer.maskedCorners
      if corners == [
        .layerMinXMinYCorner, .layerMaxXMinYCorner, .layerMinXMaxYCorner, .layerMaxXMaxYCorner,
      ] {
        node.style.borderRadius = [radius]
      } else {
        node.style.borderRadius = [
          corners.contains(.layerMinXMinYCorner) ? radius : 0,
          corners.contains(.layerMaxXMinYCorner) ? radius : 0,
          corners.contains(.layerMaxXMaxYCorner) ? radius : 0,
          corners.contains(.layerMinXMaxYCorner) ? radius : 0,
        ]
      }
    }
    if layer.borderWidth > 0, let border = layer.borderColor, let hex = Colors.hex(border),
      Colors.alpha(of: hex) > 0
    {
      node.style.borderWidth = layer.borderWidth
      node.style.borderColor = hex
    }
    if layer.opacity < 1 { node.style.opacity = Double(layer.opacity) }
    if layer.masksToBounds { node.style.clip = true }
    clip(by: layer.mask, size: size, into: node)
    if layer.shadowOpacity > 0, let color = layer.shadowColor,
      let hex = Colors.hex(color, opacity: CGFloat(layer.shadowOpacity)),
      Colors.alpha(of: hex) > 0
    {
      node.style.shadow = Shadow(
        color: hex, offsetX: layer.shadowOffset.width, offsetY: layer.shadowOffset.height,
        blur: layer.shadowRadius * 2)
    }
    if node.style.borderRadius != nil, node.style.backgroundColor == nil,
      node.style.borderWidth == nil, !node.style.clip
    {
      node.style.borderRadius = nil
    }
    placeLayer(layer, node: node)
  }

  /// Moves, turns and scales a layer's wireframe as its transform does in the plane of the screen.
  private func placeLayer(_ layer: CALayer, node: Node) {
    let transform = TreeReader.flat(layer) ?? CATransform3DGetAffineTransform(layer.transform)
    guard !transform.isIdentity,
      [transform.a, transform.b, transform.c, transform.d, transform.tx, transform.ty].allSatisfy(
        \.isFinite)
    else { return }
    node.frame.origin.x += transform.tx
    node.frame.origin.y += transform.ty
    guard node.type != .placeholder else { return }
    var turned = Geometry.transform(
      of: CGAffineTransform(
        a: transform.a, b: transform.b, c: transform.c, d: transform.d, tx: 0, ty: 0))
    turned.originX = Double(layer.anchorPoint.x)
    turned.originY = Double(layer.anchorPoint.y)
    if !turned.isIdentity { node.style.transform = turned }
  }

  /// A mask cuts what it masks at its box, and rounds the corners where the mask has round ones
  /// (specs/feature-specs/009-uikit.md, rule 15).
  func clip(by mask: CALayer?, size: CGSize, into node: Node) {
    guard let mask else { return }
    node.style.clip = true
    if node.style.borderRadius == nil, let radius = Layers.maskRadius(mask, box: size), radius > 0 {
      node.style.borderRadius = [radius]
    }
  }

  /// A mask that is a text, a label's or a text layer's, cuts what it masks to the text's letters.
  /// A view or a layer that shows only a fill, one color or an axial or radial gradient, is recorded
  /// as that text, filled with the color or the gradient (specs/feature-specs/009-uikit.md, rule 15).
  /// Returns the text, and leaves the node only what does not show through the letters: its opacity,
  /// its transform and its blur. Nil for any other mask or fill, which clips at the box.
  func letters(
    of mask: CALayer, filling node: Node, box: CGRect, context: Context, traits: UITraitCollection
  ) -> Node? {
    let gradient = node.style.backgroundGradient
    let color = node.style.backgroundColor
    guard gradient != nil || color != nil, !mask.isHidden, mask.opacity > 0.01 else { return nil }
    let origin = TreeReader.origin(of: mask, in: box.origin)
    let text: Node
    if let label = mask.delegate as? UILabel, label.layer === mask {
      guard let read = try? view(label, at: origin, context: context, collapse: false),
        read.type == .text
      else { return nil }
      text = read
    } else if let layer = mask as? CATextLayer {
      guard
        let read = self.text(of: layer, id: ids.id(for: layer), context: context, traits: traits)
      else { return nil }
      read.frame.origin = origin
      text = read
    } else {
      return nil
    }
    // A text with a background masks its whole box, not its letters.
    guard text.style.backgroundColor == nil, text.style.backgroundGradient == nil else {
      return nil
    }
    // The letters show the fill, not the text's own colors.
    text.style.color = nil
    text.spans = text.spans?.compactMap { span in
      var span = span
      span.style.color = nil
      return span.style.isEmpty && !span.link ? nil : span
    }
    if text.spans?.isEmpty == true { text.spans = nil }
    if let gradient {
      text.style.colorGradient = TreeReader.rebased(gradient, from: box.size, to: text.frame)
    } else {
      text.style.color = color
    }
    var kept = Style()
    kept.opacity = node.style.opacity
    kept.transform = node.style.transform
    kept.blur = node.style.blur
    node.style = kept
    return text
  }

  /// A gradient given in fractions of one box, in fractions of another box placed in it.
  static func rebased(_ gradient: Gradient, from size: CGSize, to frame: CGRect) -> Gradient {
    guard frame.width > 0, frame.height > 0 else { return gradient }
    func point(_ fraction: CGPoint) -> CGPoint {
      CGPoint(
        x: (fraction.x * size.width - frame.minX) / frame.width,
        y: (fraction.y * size.height - frame.minY) / frame.height)
    }
    var out = gradient
    if gradient.linear {
      out.from = point(gradient.from)
      out.to = point(gradient.to)
    } else {
      out.center = point(gradient.center)
    }
    return out
  }

  /// True when a layer shows nothing inside it: no sublayer, or none that can be seen.
  static func holdsNothing(_ layer: CALayer) -> Bool {
    (layer.sublayers ?? []).allSatisfy { $0.isHidden || $0.opacity <= 0.01 }
  }
}
