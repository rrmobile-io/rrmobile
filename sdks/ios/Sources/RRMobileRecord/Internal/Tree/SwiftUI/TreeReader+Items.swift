import SwiftUI
import UIKit

/// One item of a display list.
extension TreeReader {
  func item(_ item: Any, host: Int, parent: Int, unnamed: inout Int, context: Context)
    throws -> Node?
  {
    guard let frame = Reflect.child(item, SwiftUINames.frame) as? CGRect,
      frame.minX.isFinite, frame.minY.isFinite, frame.width.isFinite, frame.height.isFinite,
      let value = Reflect.child(item, SwiftUINames.value)
    else { return nil }
    let identity =
      Reflect.bits(Reflect.value(item, SwiftUINames.identity[0], SwiftUINames.identity[1])).map {
        UInt32(truncatingIfNeeded: $0)
      } ?? 0
    let (caseName, payload) = Reflect.enumCase(value)
    guard let payload else { return nil }

    func id(_ kind: String) -> Int {
      if identity != 0 {
        return ids.id(for: ItemKey(host: host, identity: identity, parent: 0, index: 0, kind: kind))
      }
      unnamed += 1
      return ids.id(
        for: ItemKey(host: host, identity: 0, parent: parent, index: unnamed, kind: kind))
    }

    switch caseName {
    case SwiftUINames.content:
      guard let contentValue = Reflect.child(payload, SwiftUINames.value) else { return nil }
      let (kind, inner) = Reflect.enumCase(contentValue)
      guard let inner else { return nil }
      return try content(kind, inner, frame: frame, id: { id(kind) }, context: context)
    case SwiftUINames.effect:
      guard let effect = Reflect.child(payload, ".0") else { return nil }
      let (name, inner) = Reflect.enumCase(effect)
      return try self.effect(
        name, inner, list: Reflect.child(payload, ".1"), frame: frame, id: id("effect"), host: host,
        context: context)
    default:
      return nil
    }
  }

  private func content(_ kind: String, _ inner: Any, frame: CGRect, id: () -> Int, context: Context)
    throws -> Node?
  {
    switch kind {
    case "color":
      guard frame.width > 0, frame.height > 0, let color = Colors.resolved(inner), color.opacity > 0
      else { return nil }
      let node = Node(id: id(), type: .view, frame: frame)
      node.style.backgroundColor = Colors.hex(color)
      return node
    case "shape":
      return shape(inner, frame: frame, id: id)
    case "text":
      guard frame.width > 0, frame.height > 0 else { return nil }
      var string: NSAttributedString?
      for path in SwiftUINames.textString where string == nil {
        if case .value(let found) = Reflect.path(inner, path) {
          string = found as? NSAttributedString
        }
      }
      guard var string, string.length > 0 else { return nil }
      var lineLimit: Int?
      if case .value(let limit) = Reflect.path(inner, SwiftUINames.textLineLimit) {
        lineLimit = limit as? Int
      }
      // A text that shrinks to fit its box keeps its font as the app set it. SwiftUI draws it smaller.
      var whole: Bool?
      if let shrink = TreeReader.textShrink(inner, size: frame.size) {
        string = TextReader.scaled(string, by: shrink.scale)
        // A text that fits by shrinking is shown whole. One that stops at its smallest scale may still be cut.
        if shrink.scale > shrink.least + 0.001 { whole = true }
      }
      let node = Node(id: id(), type: .text, frame: frame)
      node.maskDecision = context.mask
      // SwiftUI gives a text the box it drew it in, and from iOS 26 says whether it cut the text short.
      var fit = TextReader.Fit(
        measured: true, cut: TreeReader.textMeasure(inner, size: frame.size)?.cut)
      if fit.cut == nil, whole == true { fit.cut = false }
      fit.tightens =
        (string.attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)?
        .allowsDefaultTighteningForTruncation ?? false
      if let shown = TextReader.fill(
        node, from: string, lineLimit: lineLimit, rightToLeft: rightToLeft, fit: fit, cache: texts)
      {
        node.inline = inlineBoxes(in: shown, context: context, traits: UITraitCollection.current)
      }
      return node
    case "image":
      guard frame.width > 0, frame.height > 0 else { return nil }
      let node = Node(id: id(), type: .image, frame: frame)
      node.fit = "fill"
      // The color it is drawn in, as the effects around it change it.
      let tint = Colors.resolved(Reflect.child(inner, "maskColor")).map {
        DrawnText.tinted(
          DrawnText.Tone(
            red: CGFloat($0.red), green: CGFloat($0.green), blue: CGFloat($0.blue),
            alpha: CGFloat($0.opacity)),
          by: context.filters, dark: dark
        )
      }
      node.isOneColor = tint != nil
      node.maskDecision = context.mask
      if context.mask != true, let tint,
        let contents = Reflect.child(inner, "contents"),
        let mask = TreeReader.cgImage(Reflect.enumCase(contents).payload)
      {
        let color = CGColor(
          srgbRed: tint.red, green: tint.green, blue: tint.blue, alpha: tint.alpha)
        node.src = picture(mask: mask, tint: color, tintHex: tint.hex, box: frame.size)
      }
      return node
    case "platformView":
      guard let view = Reflect.child(inner, "platformView") as? UIView else { return nil }
      if let marker = (view as? MarkerView)
        ?? view.subviews.lazy.compactMap({ $0 as? MarkerView }).first
      {
        // One of a marker's two views. It is no wireframe: the list that holds it reads it as the
        // start or the end of what the marker marks.
        let node = Node(id: 0, type: .view, frame: frame)
        node.edge = marker
        return node
      }
      // SwiftUI turns, scales and moves the view that hosts a UIKit view by that view's own
      // transform, and its display list says the same in the effects around this item, which
      // are read already. The host's transform is not read again (specs/platforms/ios.md#one-tree, rule 1).
      let before = placedByDisplayList
      placedByDisplayList = ObjectIdentifier(view)
      defer { placedByDisplayList = before }
      return try self.view(view, at: frame.origin, context: context)
    case "drawing":
      guard frame.width > 0, frame.height > 0 else { return nil }
      let id = id()
      // A text in a style that takes its color from what is behind it, and a picture in one color
      // such as a symbol in a glass button, are handed over as drawings.
      if let text = drawings.read(
        inner, frame: frame, id: id, context: context, dark: dark, rightToLeft: rightToLeft)
      {
        return text
      }
      let node = Node(id: id, type: .placeholder, frame: frame)
      node.label = "drawing"
      return node
    case SwiftUINames.backdrop:
      // A material. The effect around it gives it its shape.
      guard frame.width > 0, frame.height > 0 else { return nil }
      let material = Blur.material(inner)
      let node = Node(id: id(), type: .view, frame: frame)
      node.style.backdropBlur = material.blur
      node.style.backgroundColor = material.tint
      return node
    default:
      // A kind the SDK does not know is left out.
      return nil
    }
  }

  /// What SwiftUI keeps about a text it laid out in a box: the scale it drew the text at, and from
  /// iOS 26 whether it cut the text short. Nil when SwiftUI keeps nothing for a box of this size.
  static func textMeasure(_ text: Any, size: CGSize) -> (scale: CGFloat, cut: Bool?)? {
    guard case .value(let kept) = Reflect.path(text, SwiftUINames.textMeasurements) else {
      return nil
    }
    var found: [(size: CGSize, scale: CGFloat, cut: Bool?)] = []
    func look(_ value: Any, depth: Int) {
      guard depth < 5, found.count < 8, let value = Reflect.unwrap(value) else { return }
      if let size = Reflect.child(value, SwiftUINames.textMeasuredSize) as? CGSize,
        let scale = Reflect.child(value, SwiftUINames.textMeasuredScale) as? CGFloat
      {
        found.append((size, scale, Reflect.child(value, SwiftUINames.textMeasuredCut) as? Bool))
        return
      }
      for child in Mirror(reflecting: value).children.prefix(8) {
        look(child.value, depth: depth + 1)
      }
    }
    look(kept, depth: 0)
    // The measurement of the box the text was drawn in, or what every measurement agrees on.
    if let drawn = found.first(where: {
      abs($0.size.width - size.width) < 0.5 && abs($0.size.height - size.height) < 0.5
    }) {
      return (drawn.scale, drawn.cut)
    }
    guard let first = found.first, found.allSatisfy({ $0.scale == first.scale }) else { return nil }
    return (first.scale, found.allSatisfy { $0.cut == first.cut } ? first.cut : nil)
  }

  /// The scale SwiftUI drew a text at that may shrink to fit its box, and nil for a text drawn as its font says.
  static func textScale(_ text: Any, size: CGSize) -> CGFloat? {
    textShrink(text, size: size)?.scale
  }

  /// The scale SwiftUI drew a text at that may shrink to fit its box, with the smallest scale it may take.
  static func textShrink(_ text: Any, size: CGSize) -> (scale: CGFloat, least: CGFloat)? {
    guard case .value(let least) = Reflect.path(text, SwiftUINames.textMinimumScale),
      let least = least as? CGFloat, least < 1,
      let scale = textMeasure(text, size: size)?.scale, scale.isFinite, scale > 0.01, scale < 0.999
    else { return nil }
    return (max(scale, least), least)
  }
}
