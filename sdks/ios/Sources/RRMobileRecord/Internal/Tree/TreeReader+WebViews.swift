import UIKit
import WebKit

/// Recorded web views.
extension TreeReader {
  /// Notes every recorded web view in a blocked view as blocked: its pages are not recorded (feature 004).
  func blockWebViews(in view: UIView) {
    for webView in WebViewRegistry.shared.recorded where webView.isDescendant(of: view) {
      webViews[ObjectIdentifier(webView)] = true
    }
  }

  /// The same for the items of a display list that a block marker hides, which are not read.
  func blockWebViews(in items: ArraySlice<Any>, depth: Int = 0) {
    guard depth < 32, !WebViewRegistry.shared.recorded.isEmpty else { return }
    for item in items {
      guard let value = Reflect.child(item, SwiftUINames.value) else { continue }
      let (caseName, payload) = Reflect.enumCase(value)
      guard let payload else { continue }
      switch caseName {
      case SwiftUINames.content:
        guard let contentValue = Reflect.child(payload, SwiftUINames.value) else { continue }
        let (kind, inner) = Reflect.enumCase(contentValue)
        if kind == "platformView", let inner,
          let view = Reflect.child(inner, "platformView") as? UIView
        {
          blockWebViews(in: view)
        }
      case SwiftUINames.effect:
        guard let list = Reflect.child(payload, ".1"),
          let inner = Reflect.child(list, SwiftUINames.items)
        else { continue }
        blockWebViews(in: Mirror(reflecting: inner).children.map(\.value)[...], depth: depth + 1)
      default:
        continue
      }
    }
  }
}
