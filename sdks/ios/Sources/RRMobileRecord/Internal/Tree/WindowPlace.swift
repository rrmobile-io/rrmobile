import UIKit

/// Where the app's windows are, measured in their scene (specs/platforms/ios.md#window-size). An app
/// can move its window, such as to make room for the keyboard: then the window is somewhere else in
/// the area it takes, and the area stays. Main thread only.
enum WindowPlace {
  /// The top left corner of a window's box without its transform, which the reading adds itself. The
  /// frame of a window has the transform in it.
  static func box(of window: UIWindow) -> CGPoint {
    let anchor = window.layer.anchorPoint
    return CGPoint(
      x: window.center.x - anchor.x * window.bounds.width,
      y: window.center.y - anchor.y * window.bounds.height)
  }

  /// The top left corner of the area that is recorded, from which everything is measured. For a key
  /// window as large as its scene it is the scene's, wherever the app moved the window. A smaller key
  /// window is an area of its own.
  static func area(of key: UIWindow) -> CGPoint {
    let scene = key.windowScene?.coordinateSpace.bounds ?? key.screen.bounds
    let fills =
      abs(key.bounds.width - scene.width) < 1 && abs(key.bounds.height - scene.height) < 1
    return fills ? scene.origin : box(of: key)
  }

  /// Where a point of a window is in the scene, with what the window's transform and bounds do to it.
  static func point(_ point: CGPoint, of window: UIWindow) -> CGPoint {
    let bounds = window.bounds
    let anchor = window.layer.anchorPoint
    let turned = CGPoint(
      x: point.x - bounds.minX - anchor.x * bounds.width,
      y: point.y - bounds.minY - anchor.y * bounds.height
    ).applying(window.transform)
    return CGPoint(x: window.center.x + turned.x, y: window.center.y + turned.y)
  }

  /// How much of the area that is recorded the keyboard covers. Its frame is given on the screen.
  static func height(coveredBy keyboard: CGRect, of key: UIWindow) -> CGFloat {
    let inScene =
      key.windowScene?.coordinateSpace.convert(keyboard, from: key.screen.coordinateSpace)
      ?? keyboard
    return inScene.intersection(CGRect(origin: area(of: key), size: key.bounds.size)).height
  }
}
