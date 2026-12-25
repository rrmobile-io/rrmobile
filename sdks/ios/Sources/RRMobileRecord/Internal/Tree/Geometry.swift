import CoreGraphics

enum Geometry {
  /// The turn and the scale of a transform, with no move.
  static func transform(of affine: CGAffineTransform) -> Transform {
    let scaleX = (affine.a * affine.a + affine.b * affine.b).squareRoot()
    guard scaleX > 0 else { return Transform() }
    let determinant = affine.a * affine.d - affine.b * affine.c
    return Transform(
      rotation: Double(atan2(affine.b, affine.a)) * 180 / .pi, scaleX: Double(scaleX),
      scaleY: Double(determinant / scaleX)
    )
  }

  /// Splits a transform that SwiftUI applies from the top left corner of a box into the format's
  /// transform, around a point of the box, and a move of the box.
  static func split(_ affine: CGAffineTransform, size: CGSize) -> (Transform, CGPoint) {
    if affine.a == 1, affine.d == 1, affine.b == 0, affine.c == 0 {
      return (Transform(), CGPoint(x: affine.tx, y: affine.ty))
    }
    var transform = transform(of: affine)
    // The point that stays in place: p = M p + t.
    let determinant = (1 - affine.a) * (1 - affine.d) - affine.b * affine.c
    if abs(determinant) > 1e-6, size.width > 0, size.height > 0 {
      let x = ((1 - affine.d) * affine.tx + affine.c * affine.ty) / determinant
      let y = (affine.b * affine.tx + (1 - affine.a) * affine.ty) / determinant
      transform.originX = Double(x / size.width)
      transform.originY = Double(y / size.height)
      return (transform, .zero)
    }
    // No single point stays in place: turn and scale around the middle, and move the box by the rest.
    let middle = CGPoint(x: size.width / 2, y: size.height / 2)
    let moved = CGPoint(
      x: affine.a * middle.x + affine.c * middle.y + affine.tx,
      y: affine.b * middle.x + affine.d * middle.y + affine.ty
    )
    return (transform, CGPoint(x: moved.x - middle.x, y: moved.y - middle.y))
  }
}
