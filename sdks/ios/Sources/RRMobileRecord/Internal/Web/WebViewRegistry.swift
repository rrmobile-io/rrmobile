import WebKit

/// The web views passed to `recordWebView`, and the bridge to the pages they show (feature 004,
/// specs/platforms/ios.md#web-views). Everything here runs on the main thread.
///
/// The script of a page asks the SDK what to do when its document starts, and again after each
/// answer. The registry answers the top frame with the recording's options when a recording is active,
/// and a frame of another listed origin once the top frame's page sends events. The top frame's events
/// go to the active recording, which emits them as web page events that carry the `id` of the web
/// view's `web` wireframe.
///
/// A web view inside a blocked view is not recorded. Whether it is, is known only once the UI has been
/// read, so the events of a web view that no reading has looked at yet are held until the next reading.
final class WebViewRegistry {
  static let shared = WebViewRegistry()

  static let maxHeld = 2_000
  static let maxPendingErrors = 20
  static let maxReported = 50
  static let maxFrames = 32
  static let maxErrorLength = 500

  typealias Reply = (Any?, String?) -> Void

  var entries: [Entry] = []
  let bridges = NSMapTable<WKUserContentController, Bridge>(
    keyOptions: .weakMemory, valueOptions: .strongMemory)
  private var nextToken = 1
  private(set) var recording: Recorder.Session?
  /// Errors from a time when no recording was active. The next recording reports them.
  private var pendingErrors: [RRMobileError] = []

  // MARK: The app's calls

  func record(_ webView: WKWebView, options: WebViewOptions) -> WebViewHandle {
    sweep()
    // A second call for the same web view replaces the first.
    if let old = entry(for: webView) { stop(old) }

    let origins: WebOrigins
    switch WebOrigins.parse(options.allowedOrigins) {
    case .success(let parsed): origins = parsed
    case .failure(let invalid):
      report(.webView(invalid.text))
      return WebViewHandle(token: 0)
    }
    let url = options.scriptUrl.flatMap { $0.isEmpty ? nil : $0 }
    let integrity = options.scriptIntegrity.flatMap { $0.isEmpty ? nil : $0 }
    guard (url == nil) == (integrity == nil) else {
      report(.webView("scriptUrl and scriptIntegrity must be set together"))
      return WebViewHandle(token: 0)
    }
    let entry = Entry(
      token: nextToken, webView: webView, origins: origins,
      scriptUrl: url ?? WebViewOptions.defaultScriptUrl,
      scriptIntegrity: integrity ?? WebViewOptions.defaultScriptIntegrity,
      keepDataUrls: options.keepDataUrls
    )
    nextToken += 1
    let controller = webView.configuration.userContentController
    entry.controller = controller
    entries.append(entry)
    attach(to: controller)
    changed()
    return WebViewHandle(token: entry.token)
  }

  func stop(token: Int) {
    if let entry = entries.first(where: { $0.token == token }) { stop(entry) }
  }

  /// Stops recording the pages of a web view, if they are recorded.
  func stop(_ webView: WKWebView) {
    if let entry = entry(for: webView) { stop(entry) }
  }

  /// Whether the pages of a web view are recorded: it is a `web` wireframe.
  func isRecorded(_ webView: WKWebView) -> Bool {
    entry(for: webView)?.paused == false
  }

  /// Stops the page of a web view and keeps the script in it, so that `resume` can start it again.
  func pause(_ webView: WKWebView) {
    guard let entry = entry(for: webView), !entry.paused else { return }
    entry.paused = true
    stopPage(entry)
    if let recording { left(recording, entry) }
    entry.reset()
    changed()
  }

  /// Starts the page a web view shows now, which begins with a full snapshot of it.
  func resume(_ webView: WKWebView) {
    guard let entry = entry(for: webView), entry.paused else { return }
    entry.paused = false
    startPage(entry)
    changed()
  }

  func startPage(_ entry: Entry) {
    guard let recording, !entry.paused, let top = entry.top else { return }
    send(top, start(entry, in: recording))
  }

  /// Stops the page of an entry. Its frames wait for it to be started again.
  private func stopPage(_ entry: Entry) {
    for frame in [entry.top].compactMap({ $0 }) + entry.frames { send(frame, WebPageOptions.stop) }
    entry.waiting += entry.frames
    entry.frames = []
  }

  /// The recorded web views that are alive.
  var recorded: [WKWebView] {
    entries.compactMap(\.webView)
  }

  func entry(for webView: WKWebView) -> Entry? {
    entries.first { $0.webView === webView }
  }

  private func stop(_ entry: Entry) {
    entries.removeAll { $0 === entry }
    if let controller = entry.controller { detach(from: controller) }
    end(entry)
    if let recording, entry.blocked != true { left(recording, entry) }
    changed()
  }

  /// Tells every document of the entry's page that the SDK will say nothing more to it.
  func end(_ entry: Entry) {
    for frame in [entry.top].compactMap({ $0 }) + entry.frames + entry.waiting {
      send(frame, WebPageOptions.end)
    }
    entry.top = nil
    entry.frames = []
    entry.waiting = []
  }

  // MARK: The recording

  /// Right after `recording` started.
  func recordingStarted(_ recording: Recorder.Session) {
    self.recording = recording
    for error in pendingErrors { Recorder.shared.report(error, in: recording) }
    pendingErrors.removeAll()
    sweep()
    for entry in entries {
      entry.reset()
      startPage(entry)
    }
  }

  /// After `recording` stopped.
  func recordingStopped(_ recording: Recorder.Session) {
    guard self.recording === recording else { return }
    self.recording = nil
    for entry in entries {
      stopPage(entry)
      entry.reset()
    }
  }

  /// At the end of each reading of `recording`. `found` holds the recorded web views the reading
  /// found, and whether each is blocked. A web view the reading did not find keeps what an earlier
  /// reading said, or is not blocked when none has.
  func afterRead(_ recording: Recorder.Session, found: [ObjectIdentifier: Bool]) {
    guard self.recording === recording else { return }
    for entry in entries where !entry.paused {
      guard let webView = entry.webView else { continue }
      // A guest has not said yet which wireframe the web view is (feature spec 012, rule 53).
      if found[ObjectIdentifier(webView)] == nil, entry.blocked == nil, Guests.shared.holds(webView)
      {
        continue
      }
      let blocked = found[ObjectIdentifier(webView)] ?? entry.blocked ?? false
      if blocked, entry.blocked != true { left(recording, entry) }
      entry.blocked = blocked
      if !entry.held.isEmpty {
        let held = entry.held
        entry.held.removeAll()
        if !blocked {
          for (message, timestamp) in held {
            if let message {
              event(recording, entry, message, timestamp)
            } else {
              failed(recording, entry)
            }
          }
        }
      }
    }
    afterLook(recording)
  }

  /// Each time the recorder looks at the UI: a web view that went to a page whose origin is not
  /// listed, or that is gone, left.
  func afterLook(_ recording: Recorder.Session) {
    guard self.recording === recording else { return }
    var gone = false
    for entry in entries {
      guard let webView = entry.webView else {
        gone = true
        continue
      }
      if !entry.origins.matches(webView.url) {
        left(recording, entry)
        entry.away = true
        // No frame is started inside a page that is not listed.
        entry.started = false
      } else {
        // Also when the web view is back on the page it showed, as after a link that did not load.
        entry.away = false
      }
    }
    if gone { sweep() }
    restoreScripts()
  }

  func start(_ entry: Entry, in recording: Recorder.Session) -> String {
    WebPageOptions.start(
      options: recording.pageOptions, scriptUrl: entry.scriptUrl,
      scriptIntegrity: entry.scriptIntegrity, keepDataUrls: entry.keepDataUrls
    )
  }

  // MARK: Errors and changes

  /// To the active recording's `errorHandler`, or the next one's.
  func report(_ error: RRMobileError) {
    if let recording {
      Recorder.shared.report(error, in: recording)
    } else if pendingErrors.count < WebViewRegistry.maxPendingErrors {
      pendingErrors.append(error)
    }
  }

  /// A web view became recorded, or stopped being: the UI is read again, since its wireframe changed.
  private func changed() {
    if let recording { Recorder.shared.webViewsChanged(recording) }
  }
}
