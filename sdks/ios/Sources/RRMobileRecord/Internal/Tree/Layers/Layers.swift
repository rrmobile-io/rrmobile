import AVFoundation
import ObjectiveC
import QuartzCore
import UIKit

/// What a layer is to the reader: the layers an app adds to its views, and what a view or a layer draws
/// in code (specs/feature-specs/009-uikit.md, rules 12 to 21). Main thread only.
enum Layers {
  enum Kind: Equatable {
    /// A layer that is recorded as a view, with its sublayers as children.
    case plain
    case shape
    case gradient
    case text
    /// A layer whose contents is a picture.
    case picture
    case video
    case camera
    /// A layer that draws what the SDK does not read: a placeholder labelled `drawing`.
    case drawing
    /// A layer of a class of Apple's that is not public, such as one UIKit blurs with.
    case leftOut
  }

  /// The public layer classes the reader knows, by name, and what each is. A class that comes from one
  /// of them in the app is read as it.
  private static let known: [String: Kind] = [
    "CALayer": .plain,
    "CATransformLayer": .plain,
    "CAScrollLayer": .plain,
    "CAShapeLayer": .shape,
    "CAGradientLayer": .gradient,
    "CATextLayer": .text,
    "AVPlayerLayer": .video,
    "AVSampleBufferDisplayLayer": .video,
    "AVCaptureVideoPreviewLayer": .camera,
    "CAReplicatorLayer": .drawing,
    "CAEmitterLayer": .drawing,
    "CATiledLayer": .drawing,
    "CAMetalLayer": .drawing,
    "CAEAGLLayer": .drawing,
  ]

  private static var kinds: [ObjectIdentifier: Kind] = [:]
  private static var apples: [ObjectIdentifier: Bool] = [:]
  private static var drawingViews: [ObjectIdentifier: Bool] = [:]

  /// What a layer is, by its class, by whether it draws in code, and, unless `contents` is false, by
  /// its contents.
  static func kind(of layer: CALayer, contents: Bool = true) -> Kind {
    let kind = classKind(of: type(of: layer))
    if kind == .drawing || kind == .leftOut { return kind }
    // A layer whose delegate draws its content in code, and is not a view: a view's drawing is the view's.
    if let delegate = layer.delegate, !(delegate is UIView),
      delegate.responds(to: #selector(CALayerDelegate.draw(_:in:)))
    {
      return .drawing
    }
    if contents, kind == .plain, let contents = layer.contents {
      return CFGetTypeID(contents as CFTypeRef) == CGImage.typeID ? .picture : .drawing
    }
    return kind
  }

  private static func classKind(of layerClass: AnyClass) -> Kind {
    let key = ObjectIdentifier(layerClass)
    if let known = kinds[key] { return known }
    var current: AnyClass? = layerClass
    var draws = false
    // The app's own classes, down to the first class of Apple's.
    while let checked = current, !isApples(checked) {
      if overrides(checked, #selector(CALayer.draw(in:))) { draws = true }
      current = class_getSuperclass(checked)
    }
    let kind: Kind = draws ? .drawing : current.flatMap { known[NSStringFromClass($0)] } ?? .leftOut
    kinds[key] = kind
    return kind
  }

  /// True when a view draws in `draw(_:)`: its class, or a class between it and the first class of
  /// Apple's, has a `draw(_:)` of its own.
  static func drawsItself(_ view: UIView) -> Bool {
    let viewClass: AnyClass = type(of: view)
    let key = ObjectIdentifier(viewClass)
    if let known = drawingViews[key] { return known }
    var current: AnyClass? = viewClass
    var found = false
    while let checked = current, !isApples(checked), !found {
      found = overrides(checked, #selector(UIView.draw(_:)))
      current = class_getSuperclass(checked)
    }
    drawingViews[key] = found
    return found
  }

  /// True for a view the app made its own: a plain `UIView`, or a view of a class of the app's. The
  /// layers inside such a view are the app's; those inside a view of Apple's are UIKit's own.
  static func isApps(_ view: UIView) -> Bool {
    let viewClass: AnyClass = type(of: view)
    // A table cell's content view is UIKit's class, but what is in it is the app's.
    return viewClass == UIView.self || !isApples(viewClass)
      || NSStringFromClass(viewClass) == "UITableViewCellContentView"
  }

  /// An attributed string of a text layer with Core Text's color key also under UIKit's, which the
  /// text reader reads: a text layer draws with either.
  static func withUIKitColors(_ string: NSAttributedString) -> NSAttributedString {
    let coreText = NSAttributedString.Key(kCTForegroundColorAttributeName as String)
    var found = false
    string.enumerateAttribute(coreText, in: NSRange(location: 0, length: string.length)) {
      value, _, stop in
      if value != nil {
        found = true
        stop.pointee = true
      }
    }
    guard found else { return string }
    let copy = NSMutableAttributedString(attributedString: string)
    string.enumerateAttribute(coreText, in: NSRange(location: 0, length: string.length)) {
      value, range, _ in
      guard let value, CFGetTypeID(value as CFTypeRef) == CGColor.typeID else { return }
      if copy.attribute(.foregroundColor, at: range.location, effectiveRange: nil) == nil {
        copy.addAttribute(
          .foregroundColor, value: UIColor(cgColor: value as! CGColor), range: range)
      }
    }
    return copy
  }

  /// True when a text is written from right to left: when the language it is most likely in is.
  static func isRightToLeft(_ text: String) -> Bool {
    guard !text.isEmpty,
      let language = CFStringTokenizerCopyBestStringLanguage(
        text as CFString, CFRange(location: 0, length: min(200, (text as NSString).length)))
    else { return false }
    return NSLocale.characterDirection(forLanguage: language as String) == .rightToLeft
  }

  /// True for one of UIKit's controls, pickers and bars, which build themselves from plain views of
  /// UIKit's: a wheel keeps its fade in a gradient layer of one.
  static func isUIKitPart(_ view: UIView) -> Bool {
    view is UIControl || view is UIPickerView || view is UINavigationBar || view is UIToolbar
      || view is UITabBar
      || view is UISearchBar
  }

  /// True for a class of Apple's: its code is in one of the system's frameworks, not in the app.
  static func isApples(_ someClass: AnyClass) -> Bool {
    let key = ObjectIdentifier(someClass)
    if let known = apples[key] { return known }
    let found: Bool
    if let file = class_getImageName(someClass) {
      found = isSystems(file)
    } else if hasCodeOfApps(someClass) {
      found = false
    } else {
      // A class made while the app runs with no code of the app's, such as the one key-value
      // observing puts in front of a view's own, is what it comes from.
      found = class_getSuperclass(someClass).map(isApples) ?? true
    }
    apples[key] = found
    return found
  }

  private static func isSystems(_ file: UnsafePointer<CChar>) -> Bool {
    let path = String(cString: file)
    return path.contains("/System/Library/") || path.hasPrefix("/usr/lib/")
      || path.contains("/RuntimeRoot/usr/lib/")
  }

  /// True when a method of the class itself is code of the app's. This tells a class that no file
  /// holds because it is made while the app runs, as Kotlin makes those an app writes in it.
  private static func hasCodeOfApps(_ someClass: AnyClass) -> Bool {
    var count: UInt32 = 0
    guard let methods = class_copyMethodList(someClass, &count) else { return false }
    defer { free(methods) }
    return UnsafeBufferPointer(start: methods, count: Int(count)).contains { method in
      var place = Dl_info()
      guard dladdr(UnsafeRawPointer(method_getImplementation(method)), &place) != 0,
        let file = place.dli_fname
      else { return false }
      return !isSystems(file)
    }
  }

  /// True when a class has a method of its own for the selector, and does not only take its parent's.
  static func overrides(_ someClass: AnyClass, _ selector: Selector) -> Bool {
    guard let own = class_getInstanceMethod(someClass, selector) else { return false }
    guard let parent = class_getSuperclass(someClass),
      let inherited = class_getInstanceMethod(parent, selector)
    else { return true }
    return method_getImplementation(own) != method_getImplementation(inherited)
  }

  /// The radius of the corners a mask cuts, when it cuts a rectangle with rounded corners or a circle,
  /// in the box of what it masks. Nil for a mask of any other shape, which cuts at the box only.
  static func maskRadius(_ mask: CALayer, box: CGSize) -> CGFloat? {
    guard let shape = mask as? CAShapeLayer, let path = shape.path, mask.sublayers?.isEmpty ?? true
    else {
      // A plain layer that fills the box with a color and rounds its corners.
      if type(of: mask) == CALayer.self, mask.contents == nil, mask.backgroundColor != nil,
        mask.frame.insetBy(dx: -0.5, dy: -0.5).contains(CGRect(origin: .zero, size: box))
      {
        return mask.cornerRadius
      }
      return nil
    }
    let bounds = path.boundingBoxOfPath.offsetBy(dx: mask.frame.minX, dy: mask.frame.minY)
    guard abs(bounds.minX) < 0.5, abs(bounds.minY) < 0.5, abs(bounds.width - box.width) < 0.5,
      abs(bounds.height - box.height) < 0.5
    else { return nil }
    let local = path.boundingBoxOfPath
    let rule: CGPathFillRule = shape.fillRule == .evenOdd ? .evenOdd : .winding
    // The middle of each side is inside a rounded rectangle and a circle.
    let inset: CGFloat = 0.5
    let sides = [
      CGPoint(x: local.midX, y: local.minY + inset), CGPoint(x: local.midX, y: local.maxY - inset),
      CGPoint(x: local.minX + inset, y: local.midY), CGPoint(x: local.maxX - inset, y: local.midY),
      CGPoint(x: local.midX, y: local.midY),
    ]
    guard sides.allSatisfy({ path.contains($0, using: rule) }) else { return nil }
    // Along the diagonal from a corner, a corner of radius r begins at r(1 - 1/√2).
    let largest = min(local.width, local.height) / 2
    var low: CGFloat = 0
    var high = largest
    for _ in 0..<12 {
      let middle = (low + high) / 2
      if path.contains(CGPoint(x: local.minX + middle, y: local.minY + middle), using: rule) {
        high = middle
      } else {
        low = middle
      }
    }
    let radius = high / (1 - 1 / 2.0.squareRoot())
    return radius < 0.5 ? 0 : min(radius, largest)
  }
}
