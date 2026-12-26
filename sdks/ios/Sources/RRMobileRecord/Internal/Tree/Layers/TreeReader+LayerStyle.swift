import UIKit

/// The style a view's own layer gives it.
extension TreeReader {
  func layerStyle(of view: UIView, into node: Node) {
    let layer = view.layer
    let traits = view.traitCollection
    if let color = view.backgroundColor ?? layer.backgroundColor.map({ UIColor(cgColor: $0) }),
      let hex = Colors.hex(color, in: traits), Colors.alpha(of: hex) > 0
    {
      node.style.backgroundColor = hex
    }
    let largest = min(view.bounds.width, view.bounds.height) / 2
    if layer.cornerRadius > 0 {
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
    } else if #available(iOS 26.0, *) {
      // From iOS 26 a view's corners can be set without the layer's radius.
      let radii = [UIRectCorner.topLeft, .topRight, .bottomRight, .bottomLeft].map {
        corner -> CGFloat in
        let radius = view.effectiveRadius(corner: corner)
        return radius.isFinite && radius > 0 ? min(radius, largest) : 0
      }
      if radii.contains(where: { $0 > 0 }) {
        node.style.borderRadius = Set(radii).count == 1 ? [radii[0]] : radii
      } else if layer.cornerRadius.isNaN, largest > 0 {
        // UIKit gives a view of its own that is rounded as far as it goes, such as the thumb of a
        // switch, a radius that is no number.
        node.style.borderRadius = [largest]
      }
    }
    if layer.borderWidth > 0, let border = layer.borderColor, let hex = Colors.hex(border),
      Colors.alpha(of: hex) > 0
    {
      node.style.borderWidth = layer.borderWidth
      node.style.borderColor = hex
    }
    if let box = view.drawnBox { drawn(box, view: view, largest: largest, into: node) }
    if view.alpha < 1 { node.style.opacity = Double(view.alpha) }
    if view.clipsToBounds { node.style.clip = true }
    // A view cut by a mask (specs/feature-specs/009-uikit.md, rule 15).
    clip(by: layer.mask, size: view.bounds.size, into: node)
    if layer.shadowOpacity > 0, let color = layer.shadowColor,
      let hex = Colors.hex(color, opacity: CGFloat(layer.shadowOpacity)),
      Colors.alpha(of: hex) > 0
    {
      node.style.shadow = Shadow(
        color: hex, offsetX: layer.shadowOffset.width, offsetY: layer.shadowOffset.height,
        blur: layer.shadowRadius * 2)
    }
    // Rounded corners show only on something that is drawn or cut off.
    if node.style.borderRadius != nil, node.style.backgroundColor == nil,
      node.style.backgroundGradient == nil, node.style.borderWidth == nil, !node.style.clip
    {
      node.style.borderRadius = nil
    }
    // A view that is turned in three dimensions, such as a row of a wheel, is recorded flat: with what
    // its transform does in the plane of the screen.
    let transform =
      placedByDisplayList == ObjectIdentifier(view)
      ? .identity : TreeReader.flat(layer) ?? view.transform
    if !transform.isIdentity,
      [transform.a, transform.b, transform.c, transform.d, transform.tx, transform.ty].allSatisfy(
        \.isFinite)
    {
      // UIKit turns and scales a view around its anchor point, and its move is a move of the box.
      node.frame.origin.x += transform.tx
      node.frame.origin.y += transform.ty
      var turned = Geometry.transform(
        of: CGAffineTransform(
          a: transform.a, b: transform.b, c: transform.c, d: transform.d, tx: 0, ty: 0))
      turned.originX = Double(layer.anchorPoint.x)
      turned.originY = Double(layer.anchorPoint.y)
      if !turned.isIdentity { node.style.transform = turned }
    }
  }

  /// What a layer's transform does in the plane of the screen, when the layer is turned in three
  /// dimensions or the layer around it moves its sublayers, as each column of a wheel does. Nil for a
  /// layer with neither: its view's own transform says it all.
  ///
  /// The layer is taken where its anchor point lands, as large as it is drawn there: a layer that
  /// stands further back is drawn smaller, and nearer the point the layer around it looks from.
  static func flat(_ layer: CALayer) -> CGAffineTransform? {
    let own = layer.transform
    guard let around = layer.superlayer, !CATransform3DIsIdentity(around.sublayerTransform) else {
      if CATransform3DIsAffine(own) { return nil }
      return CGAffineTransform(
        a: own.m11, b: own.m12, c: own.m21, d: own.m22, tx: own.m41, ty: own.m42)
    }
    let sub = around.sublayerTransform
    // The layer around it moves its sublayers about its own anchor point.
    let anchor = CGPoint(
      x: around.bounds.minX + around.bounds.width * around.anchorPoint.x,
      y: around.bounds.minY + around.bounds.height * around.anchorPoint.y
    )
    let x = layer.position.x - anchor.x + own.m41
    let y = layer.position.y - anchor.y + own.m42
    let z = own.m43
    let depth = x * sub.m14 + y * sub.m24 + z * sub.m34 + sub.m44
    guard depth.isFinite, depth > 0.01 else { return nil }
    let both = CATransform3DConcat(own, sub)
    let landsX = (x * sub.m11 + y * sub.m21 + z * sub.m31 + sub.m41) / depth
    let landsY = (x * sub.m12 + y * sub.m22 + z * sub.m32 + sub.m42) / depth
    return CGAffineTransform(
      a: both.m11 / depth, b: both.m12 / depth, c: both.m21 / depth, d: both.m22 / depth,
      tx: anchor.x + landsX - layer.position.x, ty: anchor.y + landsY - layer.position.y
    )
  }
}
