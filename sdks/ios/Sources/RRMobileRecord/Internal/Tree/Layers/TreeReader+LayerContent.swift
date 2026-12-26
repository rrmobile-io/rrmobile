import UIKit

/// What a layer of a class of its own shows: a path, a gradient, a text or a picture.
extension TreeReader {
  /// A shape layer's path, as an image whose drawing holds it.
  func shape(of layer: CAShapeLayer, id: Int, traits: UITraitCollection) -> Node? {
    guard let path = layer.path, !path.isEmpty else { return nil }
    let stroke = layer.strokeColor.flatMap { Colors.hex($0) }.flatMap {
      Colors.alpha(of: $0) > 0 && layer.lineWidth > 0 ? $0 : nil
    }
    let fill = layer.fillColor.flatMap { Colors.hex($0) }.flatMap {
      Colors.alpha(of: $0) > 0 ? $0 : nil
    }
    guard stroke != nil || fill != nil else { return nil }
    // The outline reaches half its width past the path.
    let reach = stroke == nil ? 0 : layer.lineWidth / 2
    let extent = path.boundingBoxOfPath.insetBy(dx: -reach, dy: -reach)
    guard extent.width.isFinite, extent.height.isFinite else { return nil }
    let space =
      extent.width > 0 || extent.height > 0
      ? extent : CGRect(origin: .zero, size: layer.bounds.size)
    let key = ItemKey(host: id, identity: 0, parent: id, index: 0, kind: "shape")
    let node = Node(id: ids.id(for: key), type: .image, frame: space)
    node.fit = "fill"
    guard let data = Pictures.pathData(path, longest: options.maxDrawingLength) else { return node }
    var drawn: [String: JSONValue] = ["type": "path", "d": .string(data)]
    if let fill { drawn["fill"] = .string(fill) }
    if layer.fillRule == .evenOdd { drawn["fillRule"] = "evenodd" }
    if let stroke {
      drawn["stroke"] = .string(stroke)
      if layer.lineWidth != 1 { drawn["strokeWidth"] = .number(r2(layer.lineWidth)) }
      switch layer.lineCap {
      case .round: drawn["lineCap"] = "round"
      case .square: drawn["lineCap"] = "square"
      default: break
      }
      switch layer.lineJoin {
      case .round: drawn["lineJoin"] = "round"
      case .bevel: drawn["lineJoin"] = "bevel"
      default: if layer.miterLimit != 4 { drawn["miterLimit"] = .number(r2(layer.miterLimit)) }
      }
      if layer.strokeStart > 0 || layer.strokeEnd < 1 {
        drawn["trim"] = [.number(r2(layer.strokeStart)), .number(r2(layer.strokeEnd)), .number(0)]
      }
    }
    var children: [JSONValue] = [.object(drawn)]
    if space.minX != 0 || space.minY != 0 {
      children = [
        [
          "type": "group",
          "transform": [1, 0, 0, 1, .number(r2(-space.minX)), .number(r2(-space.minY))],
          "children": .array(children),
        ]
      ]
    }
    node.vector = [
      "width": .number(r2(space.width)), "height": .number(r2(space.height)),
      "children": .array(children),
    ]
    return node
  }

  /// A gradient layer fills its box: axial and radial ones as a gradient, a conic one with its first color.
  func gradient(of layer: CAGradientLayer, into node: Node, traits: UITraitCollection) {
    let colors = (layer.colors ?? []).compactMap { value -> String? in
      let object = value as AnyObject
      guard CFGetTypeID(object) == CGColor.typeID else { return nil }
      return Colors.hex(object as! CGColor)
    }
    guard let first = colors.first else { return }
    guard colors.count > 1, layer.type != .conic else {
      node.style.backgroundColor = first
      return
    }
    let locations = layer.locations?.map { CGFloat($0.doubleValue) }
    let stops = colors.enumerated().map { index, color in
      GradientStop(
        offset: locations.flatMap { index < $0.count ? $0[index] : nil } ?? CGFloat(index)
          / CGFloat(colors.count - 1), color: color)
    }
    if layer.type == .radial {
      let size = layer.bounds.size
      var gradient = Gradient(linear: false, stops: stops)
      gradient.center = layer.startPoint
      gradient.radius = max(
        abs(layer.endPoint.x - layer.startPoint.x) * size.width,
        abs(layer.endPoint.y - layer.startPoint.y) * size.height)
      node.style.backgroundGradient = gradient
    } else {
      var gradient = Gradient(linear: true, stops: stops)
      gradient.from = layer.startPoint
      gradient.to = layer.endPoint
      node.style.backgroundGradient = gradient
    }
  }

  /// A text layer's string, laid out as the layer lays it out.
  func text(of layer: CATextLayer, id: Int, context: Context, traits: UITraitCollection) -> Node? {
    let string: NSAttributedString
    if let attributed = layer.string as? NSAttributedString {
      string = Layers.withUIKitColors(attributed)
    } else if let plain = layer.string as? String, !plain.isEmpty {
      var attributes: [NSAttributedString.Key: Any] = [.font: TreeReader.font(of: layer)]
      if let color = layer.foregroundColor {
        attributes[.foregroundColor] = UIColor(cgColor: color)
      }
      string = NSAttributedString(string: plain, attributes: attributes)
    } else {
      return nil
    }
    guard string.length > 0 else { return nil }
    let key = ItemKey(host: id, identity: 0, parent: id, index: 0, kind: "text")
    let node = Node(
      id: ids.id(for: key), type: .text, frame: CGRect(origin: .zero, size: layer.bounds.size))
    node.maskDecision = context.mask
    let alignment: NSTextAlignment? =
      switch layer.alignmentMode {
      case .center: .center
      case .right: .right
      case .left: .left
      case .justified: .justified
      default: nil
      }
    let truncation: NSLineBreakMode =
      switch layer.truncationMode {
      case .start: .byTruncatingHead
      case .middle: .byTruncatingMiddle
      case .end: .byTruncatingTail
      default: layer.isWrapped ? .byWordWrapping : .byClipping
      }
    traits.performAsCurrent {
      // A text layer lays out by the direction of its text's script, not by the view's.
      TextReader.fill(
        node, from: string, lineLimit: layer.isWrapped ? nil : 1,
        rightToLeft: Layers.isRightToLeft(string.string),
        alignment: alignment, fit: TextReader.Fit(truncation: truncation), cache: texts
      )
    }
    return node
  }

  /// The font a text layer draws a plain string with: its `font`, a font or a font's name, at its `fontSize`.
  static func font(of layer: CATextLayer) -> UIFont {
    let size = layer.fontSize
    guard let font = layer.font else { return .systemFont(ofSize: size) }
    if let name = font as? String {
      return UIFont(name: name, size: size) ?? .systemFont(ofSize: size)
    }
    if let given = font as? UIFont { return given.withSize(size) }
    let object = font as AnyObject
    if CFGetTypeID(object) == CTFontGetTypeID() {
      return UIFont(name: CTFontCopyPostScriptName(object as! CTFont) as String, size: size)
        ?? .systemFont(ofSize: size)
    }
    if CFGetTypeID(object) == CGFont.typeID, let name = (object as! CGFont).postScriptName {
      return UIFont(name: name as String, size: size) ?? .systemFont(ofSize: size)
    }
    return .systemFont(ofSize: size)
  }

  /// A picture set as a layer's contents: an image, placed as the layer places it. Its pixels are not read.
  func picture(of layer: CALayer, id: Int, context: Context) -> Node? {
    if context.leavesPicturesOut { return nil }
    let key = ItemKey(host: id, identity: 0, parent: id, index: 0, kind: "picture")
    let node = Node(
      id: ids.id(for: key), type: .image, frame: CGRect(origin: .zero, size: layer.bounds.size))
    switch layer.contentsGravity {
    case .resize: node.fit = "fill"
    case .resizeAspectFill: node.fit = "cover"
    default: break
    }
    node.maskDecision = context.mask
    return node
  }
}
