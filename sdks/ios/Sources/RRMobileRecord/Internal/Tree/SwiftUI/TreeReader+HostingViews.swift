import UIKit

/// The views that SwiftUI draws in.
extension TreeReader {
  /// What is known about each class of view met so far. Main thread only.
  private static var hostingClasses: [ObjectIdentifier: Bool] = [:]

  /// True for a view that keeps a display list: its class, or one it comes from, is a hosting view of SwiftUI's.
  static func isHostingView(_ view: UIView) -> Bool {
    let viewClass: AnyClass = type(of: view)
    let key = ObjectIdentifier(viewClass)
    if let known = hostingClasses[key] { return known }
    var current: AnyClass? = viewClass
    var found = false
    while let checked = current, checked != UIView.self, !found {
      found = isHostingViewName(String(reflecting: checked))
      current = checked.superclass()
    }
    hostingClasses[key] = found
    return found
  }

  /// True for a hosting view of the app's SwiftUI, and not one that UIKit draws a control of its own in.
  static func isAppsHostingView(_ view: UIView) -> Bool {
    isHostingView(view) && !String(reflecting: type(of: view)).hasPrefix("UIKit.")
  }

  /// True for the name of a class of SwiftUI's whose own name, without what it is generic over and
  /// without what it is nested in, holds the word.
  static func isHostingViewName(_ name: String) -> Bool {
    // UIKit draws some controls of its own with SwiftUI, in a hosting view of UIKit's.
    guard name.hasPrefix("SwiftUI.") || name.hasPrefix("UIKit.") else { return false }
    var own = ""
    var depth = 0
    for character in name {
      switch character {
      case "<", "(": depth += 1
      case ">", ")": depth -= 1
      case "." where depth == 0: own = ""
      default: if depth == 0 { own.append(character) }
      }
    }
    return own.contains(SwiftUINames.hostingView)
  }

  /// The list of what a hosting view last drew. Nil when it has not drawn yet.
  func displayList(of host: UIView) throws -> Any? {
    var paths = SwiftUINames.listPaths.map(\.path)
    if let listPath { paths.insert(listPath, at: 0) }
    var notDrawnYet = false
    for path in paths {
      switch Reflect.path(host, path) {
      case .value(let list):
        guard Reflect.typeName(list).hasSuffix(SwiftUINames.listType) else { continue }
        listPath = path
        return list
      case .empty: notDrawnYet = true
      case .missing: continue
      }
    }
    if notDrawnYet { return nil }
    // A hosting view of UIKit's own is part of one control. Where its list is not found, the control
    // is missing from the recording and the screen is still read.
    if String(reflecting: type(of: host)).hasPrefix("UIKit.") { return nil }
    throw ReadFailure(
      unreadable: true,
      text: "no list of what was drawn in \(String(describing: type(of: host)).prefix(60))")
  }
}
