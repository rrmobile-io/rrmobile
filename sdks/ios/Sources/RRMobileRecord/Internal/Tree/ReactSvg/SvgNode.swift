import UIKit

/// The names the SDK reads react-native-svg by (feature spec 010, rules 34 to 39), as the library's
/// Objective-C classes have them. The SDK does not link to the library: an app without it has none.
/// Main thread only.
enum SvgNode {
  /// What a view of the library stands for in a drawing.
  enum Kind {
    /// An `<Svg>`, the view all the others are in, or one inside another.
    case svg
    case group
    /// A path, a circle, an ellipse, a line or a rectangle.
    case shape
    /// A text or a part of one, which is never recorded (rule 36).
    case text
    case use
    case symbol
    /// What shows nothing where it is, such as `<Defs>`, or is left out of a drawing (rule 37).
    case leftOut
  }

  /// Something the reader knows how to read is not there, or cannot be recorded: the whole `<Svg>`
  /// is then a placeholder (rules 37 and 39).
  struct Unreadable: Error {}

  private static let names: [String: Kind] = [
    "RNSVGSvgView": .svg, "RNSVGText": .text, "RNSVGUse": .use, "RNSVGSymbol": .symbol,
    "RNSVGDefs": .leftOut, "RNSVGClipPath": .leftOut, "RNSVGMask": .leftOut,
    "RNSVGMarker": .leftOut, "RNSVGPattern": .leftOut, "RNSVGLinearGradient": .leftOut,
    "RNSVGRadialGradient": .leftOut, "RNSVGFilter": .leftOut, "RNSVGImage": .leftOut,
    "RNSVGForeignObject": .leftOut, "RNSVGGroup": .group, "RNSVGPath": .shape,
    "RNSVGRenderable": .shape,
    "RNSVGNode": .leftOut,
  ]

  private static var kinds: [ObjectIdentifier: Kind?] = [:]

  /// What `view` is, by the nearest of its classes that has a name of the library's. Nil for a view
  /// that is not the library's.
  static func kind(of view: UIView) -> Kind? {
    let viewClass: AnyClass = type(of: view)
    let key = ObjectIdentifier(viewClass)
    if let known = kinds[key] { return known }
    var found: Kind?
    var current: AnyClass? = viewClass
    while found == nil, let checked = current, checked != UIView.self {
      found = names[NSStringFromClass(checked)]
      current = class_getSuperclass(checked)
    }
    kinds[key] = found
    return found
  }

  // MARK: Members

  // Nothing here reads by key: a key that is missing, or whose getter returns something that is no
  // object, stops the app (rule 39). Each getter is called as the type it says it returns.

  /// The getter `name`, and the type it returns as Objective-C writes it.
  private static func getter(_ name: String, of object: NSObject) -> (
    call: IMP, selector: Selector, type: String
  )? {
    let selector = NSSelectorFromString(name)
    guard let method = class_getInstanceMethod(type(of: object), selector),
      method_getNumberOfArguments(method) == 2
    else { return nil }
    let type = method_copyReturnType(method)
    defer { free(type) }
    return (method_getImplementation(method), selector, String(cString: type))
  }

  /// The object a property holds, or the field that keeps it when it has no getter. Nil for none.
  static func object(_ name: String, of object: NSObject) throws -> NSObject? {
    if let getter = getter(name, of: object) {
      guard getter.type.hasPrefix("@") else { throw Unreadable() }
      return object.perform(getter.selector)?.takeUnretainedValue() as? NSObject
    }
    guard let field = class_getInstanceVariable(type(of: object), "_" + name),
      let type = ivar_getTypeEncoding(field), String(cString: type).hasPrefix("@")
    else { throw Unreadable() }
    return object_getIvar(object, field) as? NSObject
  }

  static func text(_ name: String, of object: NSObject) throws -> String? {
    try self.object(name, of: object) as? String
  }

  static func number(_ name: String, of object: NSObject) throws -> CGFloat {
    guard let (call, selector, type) = getter(name, of: object) else { throw Unreadable() }
    let value: CGFloat
    switch type {
    case "d":
      value = CGFloat(
        unsafeBitCast(call, to: (@convention(c) (NSObject, Selector) -> Double).self)(
          object, selector))
    case "f":
      value = CGFloat(
        unsafeBitCast(call, to: (@convention(c) (NSObject, Selector) -> Float).self)(
          object, selector))
    case "q":
      value = CGFloat(
        unsafeBitCast(call, to: (@convention(c) (NSObject, Selector) -> Int64).self)(
          object, selector))
    case "Q":
      value = CGFloat(
        unsafeBitCast(call, to: (@convention(c) (NSObject, Selector) -> UInt64).self)(
          object, selector))
    case "i":
      value = CGFloat(
        unsafeBitCast(call, to: (@convention(c) (NSObject, Selector) -> Int32).self)(
          object, selector))
    case "I":
      value = CGFloat(
        unsafeBitCast(call, to: (@convention(c) (NSObject, Selector) -> UInt32).self)(
          object, selector))
    case "s":
      value = CGFloat(
        unsafeBitCast(call, to: (@convention(c) (NSObject, Selector) -> Int16).self)(
          object, selector))
    case "S":
      value = CGFloat(
        unsafeBitCast(call, to: (@convention(c) (NSObject, Selector) -> UInt16).self)(
          object, selector))
    default: throw Unreadable()
    }
    guard value.isFinite else { throw Unreadable() }
    return value
  }

  static func transform(_ name: String, of object: NSObject) throws -> CGAffineTransform {
    guard let getter = getter(name, of: object), getter.type.hasPrefix("{CGAffineTransform=")
    else { throw Unreadable() }
    typealias Read = @convention(c) (NSObject, Selector) -> CGAffineTransform
    return unsafeBitCast(getter.call, to: Read.self)(object, getter.selector)
  }

  /// An outline the library keeps.
  static func path(_ name: String, of object: NSObject) throws -> CGPath? {
    guard let getter = getter(name, of: object), getter.type.contains("CGPath")
    else { throw Unreadable() }
    guard let found = object.perform(getter.selector)?.takeUnretainedValue() else { return nil }
    guard CFGetTypeID(found) == CGPath.typeID else { throw Unreadable() }
    return (found as! CGPath)
  }

  /// What the `<Svg>` keeps under a name, such as a gradient or a clip.
  static func defined(_ what: String, _ name: String, in svg: NSObject) throws -> NSObject? {
    let getter = NSSelectorFromString("getDefined\(what):")
    guard let method = class_getInstanceMethod(type(of: svg), getter),
      method_getNumberOfArguments(method) == 3
    else { throw Unreadable() }
    return svg.perform(getter, with: name)?.takeUnretainedValue() as? NSObject
  }

  /// A length in the units of the drawing. `whole` is what a percentage is a part of.
  static func length(_ value: Any?, of whole: CGFloat) throws -> CGFloat? {
    guard let length = value as? NSObject else { return nil }
    let number = try number("value", of: length)
    // The library's list of units, and what it makes of each.
    switch Int(try self.number("unit", of: length)) {
    case 2: return number / 100 * whole
    case 3: return number * 12
    case 4: return number * 6
    case 6: return number * 35.43307
    case 7: return number * 3.543307
    case 8: return number * 90
    case 9: return number * 1.25
    case 10: return number * 15
    default: return number
    }
  }

  // MARK: Colors

  /// The one color of a fill or an outline, or nil for none, for a pattern, and for a paint the SDK
  /// does not know. A gradient has its first color (rule 35).
  static func color(of paint: Any?, in svg: NSObject, current: () throws -> UIColor?) throws
    -> UIColor?
  {
    guard let paint = paint as? NSObject else { return nil }
    switch NSStringFromClass(type(of: paint)) {
    case "RNSVGSolidColorBrush":
      return try object("color", of: paint) as? UIColor
    case "RNSVGBrush":
      return try current()
    case "RNSVGPainterBrush":
      guard let name = try text("brushRef", of: paint),
        let painter = try defined("Painter", name, in: svg),
        // Each stop is its place and its color. A pattern has none.
        let stops = try object("colors", of: painter) as? [NSNumber], stops.count > 1
      else { return nil }
      let argb = stops[1].uint64Value
      func part(_ shift: UInt64) -> CGFloat { CGFloat((argb >> shift) & 0xFF) / 255 }
      return UIColor(red: part(16), green: part(8), blue: part(0), alpha: part(24))
    default:
      return nil
    }
  }

  /// The transform that fits a box of the drawing's own units into `size`, as `preserveAspectRatio`
  /// says. Nil when there is no such box.
  static func fit(of symbol: NSObject, into size: CGSize) throws -> CGAffineTransform? {
    guard let align = try text("align", of: symbol) else { return nil }
    let width = try number("vbWidth", of: symbol)
    let height = try number("vbHeight", of: symbol)
    guard width > 0, height > 0 else { return nil }
    var scaleX = size.width / width
    var scaleY = size.height / height
    let slice = try number("meetOrSlice", of: symbol) == 1
    if align != "none" {
      scaleX = slice ? max(scaleX, scaleY) : min(scaleX, scaleY)
      scaleY = scaleX
    }
    func room(_ middle: String, _ end: String, _ free: CGFloat) -> CGFloat {
      align.contains(middle) ? free / 2 : align.contains(end) ? free : 0
    }
    let x = room("xMid", "xMax", size.width - width * scaleX)
    let y = room("YMid", "YMax", size.height - height * scaleY)
    return CGAffineTransform(
      a: scaleX, b: 0, c: 0, d: scaleY,
      tx: x - (try number("minX", of: symbol)) * scaleX,
      ty: y - (try number("minY", of: symbol)) * scaleY)
  }
}
