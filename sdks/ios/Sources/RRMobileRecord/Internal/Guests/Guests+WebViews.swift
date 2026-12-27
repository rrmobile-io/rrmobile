import UIKit
import WebKit

/// Web views inside what a guest shows (feature spec 012, rule 42). Main thread.
extension Guests {
  /// A web view inside what a guest shows, whose pages are recorded.
  final class Web {
    let native: GuestNativeView
    let since: CFTimeInterval
    weak var view: WKWebView?
    var handle: WebViewHandle?
    var reported = false

    init(native: GuestNativeView, since: CFTimeInterval) {
      self.native = native
      self.since = since
    }
  }

  /// A web view the guest had recorded before it named it (feature spec 012, rule 52), or one it named
  /// before and does not name now (rule 43): no wireframe of the guest's stands for it.
  final class Prepared {
    weak var view: WKWebView?
    let options: WebViewOptions
    let handle: WebViewHandle
    /// When a reading first saw it unnamed while the guest's subtree was here, or 0.
    var since: CFTimeInterval = 0

    init(view: WKWebView, options: WebViewOptions, handle: WebViewHandle) {
      self.view = view
      self.options = options
      self.handle = handle
    }
  }

  /// Main thread.
  func prepareWebView(in view: UIView, options: WebViewOptions, of guest: Guest) -> Bool {
    guard !locked({ guest.left }), let web = Guests.firstWebView(in: view) else { return false }
    // Named already: its pages are recorded.
    if webIds.object(forKey: web) != nil { return true }
    let key = ObjectIdentifier(web)
    if let prepared = guest.prepared[key], prepared.view === web, prepared.options == options {
      return true
    }
    guest.prepared[key] = Prepared(
      view: web, options: options, handle: WebViewRegistry.shared.record(web, options: options))
    return true
  }

  /// Main thread.
  func forgetWebView(in view: UIView, of guest: Guest) {
    guard let web = Guests.firstWebView(in: view) else { return }
    guest.prepared.removeValue(forKey: ObjectIdentifier(web))?.handle.stop()
  }

  /// Main thread. True for a web view a guest prepared and has not named: what its page sends waits,
  /// since the wireframe it belongs to is not known (rule 53).
  func holds(_ webView: WKWebView) -> Bool {
    let key = ObjectIdentifier(webView)
    return locked({ joined }).contains { $0.prepared[key]?.view === webView }
  }

  /// The ID a web view's page events carry, when the web view is inside what a guest shows.
  func webId(_ webView: WKWebView) -> Int? {
    webIds.count == 0 ? nil : webIds.object(forKey: webView)?.intValue
  }

  /// In each reading that finds the guest's view. Starts recording the pages of the web views that
  /// could not be found before, and notes each one in `found`, blocked while the guest's own view is
  /// hidden: their pages are then not recorded, as those of a web view in a blocked view are not.
  func readWebs(_ guest: Guest, hidden: Bool, into found: inout [ObjectIdentifier: Bool]) {
    guard !guest.webs.isEmpty || !guest.prepared.isEmpty else { return }
    let now = CACurrentMediaTime()
    if !guest.prepared.isEmpty {
      let hasTree = locked { guest.hasTree }
      for (key, prepared) in guest.prepared {
        guard prepared.view != nil else {
          guest.prepared[key] = nil
          continue
        }
        // A prepared web view the guest does not name within two seconds of its subtree is one
        // it does not record, such as one inside a block marker: its pages are not recorded.
        if hidden {
          found[key] = true
        } else if !hasTree {
          prepared.since = 0
        } else {
          if prepared.since == 0 { prepared.since = now }
          if now - prepared.since >= Guests.webWait { found[key] = true }
        }
      }
    }
    for web in guest.webs.values {
      if web.handle == nil { find(web, of: guest) }
      if let view = web.view {
        found[ObjectIdentifier(view)] = hidden
      } else if !web.reported, now - web.since >= Guests.webWait {
        web.reported = true
        WebViewRegistry.shared.report(
          .webView(
            "RRWebView: no web view was found inside the native view, so its pages are not recorded"
          ))
      }
    }
  }

  /// The first web view inside the native view, and the recording of its pages.
  func find(_ web: Web, of guest: Guest) {
    guard let options = web.native.web, let view = Guests.firstWebView(in: web.native.view) else {
      return
    }
    web.view = view
    webIds.setObject(NSNumber(value: web.native.id), forKey: view)
    // One the guest prepared with the same options is recorded already, and stays so (rule 52).
    if let prepared = guest.prepared.removeValue(forKey: ObjectIdentifier(view)),
      prepared.view === view, prepared.options == options
    {
      web.handle = prepared.handle
      WebViewRegistry.shared.resume(view)
    } else {
      web.handle = WebViewRegistry.shared.record(view, options: options)
    }
  }

  /// The guest no longer names `web`, as when another page covers it. Its page is paused and not let
  /// go: a page that is loaded could not be recorded again until it loads anew (rule 43).
  func putAside(_ web: Web, of guest: Guest) {
    guard let view = web.view, let handle = web.handle, let options = web.native.web else {
      return stop(web)
    }
    WebViewRegistry.shared.pause(view)
    webIds.removeObject(forKey: view)
    guest.prepared[ObjectIdentifier(view)] = Prepared(view: view, options: options, handle: handle)
  }

  func stop(_ web: Web) {
    web.handle?.stop()
    if let view = web.view { webIds.removeObject(forKey: view) }
  }

  private static func firstWebView(in view: UIView) -> WKWebView? {
    if let webView = view as? WKWebView { return webView }
    for sub in view.subviews {
      if let found = firstWebView(in: sub) { return found }
    }
    return nil
  }
}
