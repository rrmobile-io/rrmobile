import WebKit

/// What the SDK adds to a web view's content controller.
extension WebViewRegistry {
  /// Adds the handlers and the script to a content controller, or the script anew when the list of
  /// origins of the web views that share the controller changed.
  func attach(to controller: WKUserContentController) {
    let bridge: Bridge
    if let known = bridges.object(forKey: controller) {
      bridge = known
    } else {
      bridge = Bridge()
      controller.addScriptMessageHandler(bridge, contentWorld: .page, name: WebPageScript.bridge)
      controller.add(bridge, contentWorld: .page, name: WebPageScript.events)
      bridges.setObject(bridge, forKey: controller)
    }
    setScript(of: bridge, on: controller)
  }

  /// Takes away what the SDK added to a content controller when none of its web views is recorded any more.
  func detach(from controller: WKUserContentController) {
    guard let bridge = bridges.object(forKey: controller) else { return }
    setScript(of: bridge, on: controller)
    guard bridge.script == nil else { return }
    controller.removeScriptMessageHandler(forName: WebPageScript.bridge, contentWorld: .page)
    controller.removeScriptMessageHandler(forName: WebPageScript.events, contentWorld: .page)
    bridges.removeObject(forKey: controller)
  }

  private func setScript(of bridge: Bridge, on controller: WKUserContentController) {
    var rules: [WebOrigins.Rule] = []
    for entry in entries where entry.controller === controller && entry.webView != nil {
      for rule in entry.origins.rules where !rules.contains(rule) { rules.append(rule) }
    }
    // An app that takes all scripts off the controller takes the SDK's too.
    if let old = bridge.script, !controller.userScripts.contains(where: { $0 === old }) {
      bridge.script = nil
    }
    guard rules != bridge.rules || (bridge.script == nil) != rules.isEmpty else { return }
    if let old = bridge.script {
      // WebKit takes away all scripts or none. The app's own are added again, in their order.
      let others = controller.userScripts.filter { $0 !== old && $0.source != old.source }
      controller.removeAllUserScripts()
      others.forEach(controller.addUserScript)
    }
    bridge.rules = rules
    bridge.script = nil
    guard !rules.isEmpty else { return }
    let script = WKUserScript(
      source: WebPageScript.source(origins: rules), injectionTime: .atDocumentStart,
      forMainFrameOnly: false, in: .page)
    controller.addUserScript(script)
    bridge.script = script
  }

  /// Forgets the web views that are gone.
  func sweep() {
    let gone = entries.filter { $0.webView == nil }
    guard !gone.isEmpty else { return }
    entries.removeAll { $0.webView == nil }
    for entry in gone {
      if let controller = entry.controller { detach(from: controller) }
      end(entry)
      if let recording, entry.shown, let id = entry.id {
        Recorder.shared.webLeft(recording, id: id)
      }
    }
  }

  /// Adds the SDK's script again to a content controller whose scripts the app took off, as
  /// react-native-webview does when some of its props change (specs/platforms/ios.md, "Web
  /// views", rule 8). The page that is showing has lost nothing; the next one is recorded.
  func restoreScripts() {
    var seen: [ObjectIdentifier] = []
    for entry in entries where entry.webView != nil {
      guard let controller = entry.controller else { continue }
      let id = ObjectIdentifier(controller)
      guard !seen.contains(id) else { continue }
      seen.append(id)
      guard let bridge = bridges.object(forKey: controller), let script = bridge.script,
        !controller.userScripts.contains(where: { $0 === script })
      else { continue }
      setScript(of: bridge, on: controller)
    }
  }
}
