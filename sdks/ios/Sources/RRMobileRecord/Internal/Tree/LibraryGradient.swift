import UIKit

/// Reads the gradient of the two libraries React Native apps fade with, react-native-linear-gradient and
/// expo-linear-gradient (feature spec 010, rules 32 and 33). Each has a layer that draws the gradient
/// into a picture of its own, and keeps what the app gave it in properties. The SDK does not depend on
/// either: the layers are told by class name, and a property that cannot be read leaves the view to the
/// rules for a drawing. Main thread only.
enum LibraryGradient {
  enum Library {
    /// `BVLinearGradientLayer`, written in Objective-C: its properties are read by key.
    case community
    /// Expo's `LinearGradientLayer`, written in Swift: its stored properties are read by name.
    case expo
  }

  private static var libraries: [ObjectIdentifier: Library?] = [:]

  static func read(_ layer: CALayer) -> Gradient? {
    let layerClass: AnyClass = type(of: layer)
    guard layerClass != CALayer.self else { return nil }
    let key = ObjectIdentifier(layerClass)
    let library: Library?
    if let known = libraries[key] {
      library = known
    } else {
      library = self.library(NSStringFromClass(layerClass))
      libraries[key] = library
    }
    return library.flatMap { read(layer, of: $0) }
  }

  static func read(_ layer: CALayer, of library: Library) -> Gradient? {
    let size = layer.bounds.size
    guard size.width > 0, size.height > 0 else { return nil }
    let value: (String) -> Any? = { name in
      switch library {
      case .community:
        return layer.responds(to: NSSelectorFromString(name)) ? layer.value(forKey: name) : nil
      case .expo: return Reflect.child(layer, name)
      }
    }
    guard let colors = value("colors") as? [UIColor], colors.count > 1,
      var from = point(value("startPoint")), var to = point(value("endPoint"))
    else { return nil }
    let given = value("locations")
    let locations = (given as? [CGFloat]) ?? (given as? [NSNumber])?.map { CGFloat($0.doubleValue) }
    if library == .community, (value("useAngle") as? NSNumber)?.boolValue == true {
      guard let angle = (value("angle") as? NSNumber)?.doubleValue,
        let middle = point(value("angleCenter"))
      else { return nil }
      (from, to) = ends(angle: angle, middle: middle, size: size)
    }
    guard [from.x, from.y, to.x, to.y].allSatisfy(\.isFinite) else { return nil }
    let stops = colors.enumerated().compactMap { index, color -> GradientStop? in
      guard let hex = Colors.hex(color.cgColor) else { return nil }
      let even = CGFloat(index) / CGFloat(colors.count - 1)
      let offset = locations.flatMap { index < $0.count ? $0[index] : nil } ?? even
      return offset.isFinite ? GradientStop(offset: offset, color: hex) : nil
    }
    guard stops.count == colors.count else { return nil }
    var gradient = Gradient(linear: true, stops: stops)
    gradient.from = from
    gradient.to = to
    return gradient
  }

  private static func library(_ name: String) -> Library? {
    switch name {
    case "BVLinearGradientLayer": return .community
    case "ExpoLinearGradient.LinearGradientLayer": return .expo
    default: return nil
    }
  }

  private static func point(_ value: Any?) -> CGPoint? {
    if let point = value as? CGPoint { return point }
    guard let value = value as? NSValue, String(cString: value.objCType).hasPrefix("{CGPoint")
    else { return nil }
    return value.cgPointValue
  }

  /// Where a gradient at an angle, in degrees clockwise from one that runs up, starts and ends, as
  /// fractions of its box. Its line is as long as makes the first and the last color meet the corners,
  /// as in CSS.
  static func ends(angle: Double, middle: CGPoint, size: CGSize) -> (from: CGPoint, to: CGPoint) {
    let turn = angle * .pi / 180
    let x = CGFloat(sin(turn))
    let y = CGFloat(-cos(turn))
    let half = (abs(size.width * x) + abs(size.height * y)) / 2
    let dx = x * half / size.width
    let dy = y * half / size.height
    return (
      CGPoint(x: middle.x - dx, y: middle.y - dy), CGPoint(x: middle.x + dx, y: middle.y + dy)
    )
  }
}
