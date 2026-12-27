import WebKit

extension WebViewRegistry {
  /// One document that asked the SDK what to do.
  final class Frame {
    /// The name the document gave itself.
    let id: String
    /// What answers the document's last question, while it waits for an answer.
    var reply: Reply?
    /// What the SDK has to say while the document is not waiting. Only the last word counts.
    var pending: String?

    init(id: String) {
      self.id = id
    }
  }

  final class Entry {
    let token: Int
    weak var webView: WKWebView?
    weak var controller: WKUserContentController?
    let origins: WebOrigins
    let scriptUrl: String
    let scriptIntegrity: String
    let keepDataUrls: Bool

    /// The top frame of the page the web view shows, once its script asked.
    var top: Frame?
    /// The top frame's page has sent events since its script first asked, during this recording.
    var started = false
    /// Frames of other listed origins in the page: started ones, and ones that wait for the top frame.
    var frames: [Frame] = []
    var waiting: [Frame] = []
    /// Events of the page are in the recording, and no `left` has followed them.
    var shown = false
    /// Whether the web view is in a blocked view. Nil until a reading looks during this recording.
    var blocked: Bool?
    /// Messages that wait for a reading to say whether the web view is blocked. Nil stands for `left`.
    var held: [(message: String?, timestamp: Int64)] = []
    /// Errors the page reported during this recording, so a page that reloads does not report the same one again.
    var reported: Set<String> = []
    /// The `id` of the web view's wireframe in this recording, once an event carried it.
    var id: Int?
    /// The web view's URL has an origin that is not listed. Nothing of a page is taken meanwhile, so
    /// that a page which is still shown while the next one loads does not come back after it left.
    var away = false
    /// The guest that shows the web view does not show it now (feature spec 012, rule 43): its page is
    /// not recorded.
    var paused = false

    init(
      token: Int, webView: WKWebView, origins: WebOrigins, scriptUrl: String,
      scriptIntegrity: String, keepDataUrls: Bool
    ) {
      self.token = token
      self.webView = webView
      self.origins = origins
      self.scriptUrl = scriptUrl
      self.scriptIntegrity = scriptIntegrity
      self.keepDataUrls = keepDataUrls
    }

    func reset() {
      started = false
      shown = false
      blocked = nil
      held.removeAll()
      reported.removeAll()
      id = nil
    }
  }

  /// What the SDK added to one content controller: the two message handlers and the script. Web views
  /// that share a configuration share their content controller, and a name can be added to it once.
  final class Bridge: NSObject, WKScriptMessageHandlerWithReply, WKScriptMessageHandler {
    var script: WKUserScript?
    var rules: [WebOrigins.Rule] = []

    func userContentController(
      _ userContentController: WKUserContentController, didReceive message: WKScriptMessage,
      replyHandler: @escaping @MainActor @Sendable (Any?, String?) -> Void
    ) {
      WebViewRegistry.shared.ask(
        message,
        reply: { answer, error in MainActor.assumeIsolated { replyHandler(answer, error) } })
    }

    func userContentController(
      _ userContentController: WKUserContentController, didReceive message: WKScriptMessage
    ) {
      WebViewRegistry.shared.receive(message)
    }
  }
}
