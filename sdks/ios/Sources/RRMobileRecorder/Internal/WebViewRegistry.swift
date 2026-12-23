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

        init(token: Int, webView: WKWebView, origins: WebOrigins, scriptUrl: String, scriptIntegrity: String, keepDataUrls: Bool) {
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
            WebViewRegistry.shared.ask(message, reply: { answer, error in MainActor.assumeIsolated { replyHandler(answer, error) } })
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            WebViewRegistry.shared.receive(message)
        }
    }

    private var entries: [Entry] = []
    private let bridges = NSMapTable<WKUserContentController, Bridge>(keyOptions: .weakMemory, valueOptions: .strongMemory)
    private var nextToken = 1
    private var recording: Recorder.Session?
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
        entry(for: webView) != nil
    }

    /// The recorded web views that are alive.
    var recorded: [WKWebView] {
        entries.compactMap(\.webView)
    }

    private func entry(for webView: WKWebView) -> Entry? {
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
    private func end(_ entry: Entry) {
        for frame in [entry.top].compactMap({ $0 }) + entry.frames + entry.waiting { send(frame, WebPageOptions.end) }
        entry.top = nil
        entry.frames = []
        entry.waiting = []
    }

    // MARK: The content controller

    /// Adds the handlers and the script to a content controller, or the script anew when the list of
    /// origins of the web views that share the controller changed.
    private func attach(to controller: WKUserContentController) {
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
    private func detach(from controller: WKUserContentController) {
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
        if let old = bridge.script, !controller.userScripts.contains(where: { $0 === old }) { bridge.script = nil }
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
        let script = WKUserScript(source: WebPageScript.source(origins: rules), injectionTime: .atDocumentStart, forMainFrameOnly: false, in: .page)
        controller.addUserScript(script)
        bridge.script = script
    }

    /// Forgets the web views that are gone.
    private func sweep() {
        let gone = entries.filter { $0.webView == nil }
        guard !gone.isEmpty else { return }
        entries.removeAll { $0.webView == nil }
        for entry in gone {
            if let controller = entry.controller { detach(from: controller) }
            end(entry)
            if let recording, entry.shown, let id = entry.id { Recorder.shared.webLeft(recording, id: id) }
        }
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
            if let top = entry.top { send(top, start(entry, in: recording)) }
        }
    }

    /// After `recording` stopped.
    func recordingStopped(_ recording: Recorder.Session) {
        guard self.recording === recording else { return }
        self.recording = nil
        for entry in entries {
            if let top = entry.top { send(top, WebPageOptions.stop) }
            for frame in entry.frames { send(frame, WebPageOptions.stop) }
            entry.waiting += entry.frames
            entry.frames = []
            entry.reset()
        }
    }

    /// At the end of each reading of `recording`. `found` holds the recorded web views the reading
    /// found, and whether each is blocked. A web view the reading did not find keeps what an earlier
    /// reading said, or is not blocked when none has.
    func afterRead(_ recording: Recorder.Session, found: [ObjectIdentifier: Bool]) {
        guard self.recording === recording else { return }
        for entry in entries {
            guard let webView = entry.webView else { continue }
            // A guest has not said yet which wireframe the web view is (feature spec 012, rule 53).
            if found[ObjectIdentifier(webView)] == nil, entry.blocked == nil, Guests.shared.holds(webView) { continue }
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

    /// Adds the SDK's script again to a content controller whose scripts the app took off, as
    /// react-native-webview does when some of its props change (specs/platforms/ios.md, "Web
    /// views", rule 8). The page that is showing has lost nothing; the next one is recorded.
    private func restoreScripts() {
        var seen: [ObjectIdentifier] = []
        for entry in entries where entry.webView != nil {
            guard let controller = entry.controller else { continue }
            let id = ObjectIdentifier(controller)
            guard !seen.contains(id) else { continue }
            seen.append(id)
            guard let bridge = bridges.object(forKey: controller), let script = bridge.script,
                  !controller.userScripts.contains(where: { $0 === script }) else { continue }
            setScript(of: bridge, on: controller)
        }
    }

    private func start(_ entry: Entry, in recording: Recorder.Session) -> String {
        WebPageOptions.start(
            options: recording.pageOptions, scriptUrl: entry.scriptUrl, scriptIntegrity: entry.scriptIntegrity, keepDataUrls: entry.keepDataUrls
        )
    }

    // MARK: The page's messages

    /// A document asks what to do: when it starts, and after each answer.
    func ask(_ message: WKScriptMessage, reply: @escaping Reply) {
        guard let webView = message.webView, let entry = entry(for: webView), listed(message.frameInfo, entry),
              let text = message.body as? String, case .object(let asked)? = JSONValue.parse(text),
              case .string(let kind)? = asked["t"], case .string(let id)? = asked["f"], !id.isEmpty, id.count <= 64 else {
            reply(WebPageOptions.end, nil)
            return
        }
        switch kind {
        case "hello":
            if message.frameInfo.isMainFrame {
                hello(entry, id, reply)
            } else if around(asked["a"], entry) {
                frame(entry, id, reply)
            } else {
                reply(WebPageOptions.end, nil)
            }
        case "next":
            guard let frame = ([entry.top].compactMap { $0 } + entry.frames + entry.waiting).first(where: { $0.id == id }) else {
                reply(WebPageOptions.end, nil)
                return
            }
            wait(frame, reply)
        default:
            reply(WebPageOptions.end, nil)
        }
    }

    /// An event or an error of a page.
    func receive(_ message: WKScriptMessage) {
        guard let webView = message.webView, let entry = entry(for: webView), listed(message.frameInfo, entry),
              let text = message.body as? String else { return }
        let isMainFrame = message.frameInfo.isMainFrame
        if text.hasPrefix(WebPages.eventPrefix) {
            // The bridge takes events only from the top frame (specs/platforms/ios.md#web-views, rule 3).
            if isMainFrame { pageEvent(entry, text) }
            return
        }
        guard case .object(let said)? = JSONValue.parse(text), said["t"] == .string("error") else { return }
        var reason = "A recorded page reported an error"
        if case .string(let given)? = said["m"], !given.isEmpty { reason = String(given.prefix(WebViewRegistry.maxErrorLength)) }
        if entry.reported.count < WebViewRegistry.maxReported, entry.reported.insert(reason).inserted { report(.webView(reason)) }
        if isMainFrame, said["left"] == .bool(true) { pageLeft(entry) }
    }

    /// WebKit tells the origin of the frame a message comes from, which a page cannot forge.
    private func listed(_ frame: WKFrameInfo, _ entry: Entry) -> Bool {
        let origin = frame.securityOrigin
        return entry.origins.matches(scheme: origin.protocol, host: origin.host, port: origin.port)
    }

    /// Whether every page around a frame is of an origin this web view lists. The script of a web view
    /// that shares its content controller lists the origins of the others too.
    private func around(_ origins: JSONValue?, _ entry: Entry) -> Bool {
        guard case .array(let list)? = origins, !list.isEmpty, list.count <= 16 else { return false }
        return list.allSatisfy { origin in
            guard case .string(let text) = origin else { return false }
            return entry.origins.matches(URL(string: text))
        }
    }

    /// A new document in the top frame. Frames of the page before it are gone.
    private func hello(_ entry: Entry, _ id: String, _ reply: @escaping Reply) {
        end(entry)
        let frame = Frame(id: id)
        frame.reply = reply
        entry.top = frame
        entry.started = false
        entry.away = false
        if let recording { send(frame, start(entry, in: recording)) }
    }

    /// A frame of another listed origin. It is recorded only while the top frame's page is.
    private func frame(_ entry: Entry, _ id: String, _ reply: @escaping Reply) {
        guard entry.frames.count + entry.waiting.count < WebViewRegistry.maxFrames else {
            reply(WebPageOptions.end, nil)
            return
        }
        let frame = Frame(id: id)
        frame.reply = reply
        if let recording, entry.started, !entry.away {
            entry.frames.append(frame)
            send(frame, start(entry, in: recording))
        } else {
            entry.waiting.append(frame)
        }
    }

    /// A document waits for what the SDK says next.
    private func wait(_ frame: Frame, _ reply: @escaping Reply) {
        frame.reply?(WebPageOptions.end, nil)
        frame.reply = nil
        if let pending = frame.pending {
            frame.pending = nil
            reply(pending, nil)
        } else {
            frame.reply = reply
        }
    }

    private func send(_ frame: Frame, _ command: String) {
        if let reply = frame.reply {
            frame.reply = nil
            reply(command, nil)
        } else {
            frame.pending = command
        }
    }

    private func pageEvent(_ entry: Entry, _ text: String) {
        guard let recording, !entry.away else { return }
        if !entry.started {
            entry.started = true
            let start = start(entry, in: recording)
            for frame in entry.waiting { send(frame, start) }
            entry.frames += entry.waiting
            entry.waiting = []
        }
        switch entry.blocked {
        case nil: if entry.held.count < WebViewRegistry.maxHeld { entry.held.append((text, Recorder.now())) }
        case true?: break
        case false?: event(recording, entry, text, Recorder.now())
        }
    }

    /// The top frame's page stopped being recorded: its script failed.
    private func pageLeft(_ entry: Entry) {
        guard let recording else { return }
        switch entry.blocked {
        case nil: if entry.held.count < WebViewRegistry.maxHeld { entry.held.append((nil, Recorder.now())) }
        case true?: break
        case false?: failed(recording, entry)
        }
    }

    /// Emits `left` also when nothing of the page was shown: the script in it could not load or start.
    private func failed(_ recording: Recorder.Session, _ entry: Entry) {
        guard let webView = entry.webView else { return }
        entry.id = WebViewRegistry.id(of: webView, in: recording)
        entry.shown = true
        left(recording, entry)
    }

    private func event(_ recording: Recorder.Session, _ entry: Entry, _ message: String, _ timestamp: Int64) {
        guard let webView = entry.webView else { return }
        let id = WebViewRegistry.id(of: webView, in: recording)
        entry.id = id
        entry.shown = true
        Recorder.shared.webEvent(recording, id: id, message: message, timestamp: timestamp)
    }

    /// The wireframe a web view's page events belong to: the guest's, for a web view inside what a guest
    /// shows (feature spec 012, rule 42).
    private static func id(of webView: WKWebView, in recording: Recorder.Session) -> Int {
        Guests.shared.webId(webView) ?? recording.ids.id(for: webView)
    }

    private func left(_ recording: Recorder.Session, _ entry: Entry) {
        guard entry.shown, let id = entry.id else { return }
        entry.shown = false
        Recorder.shared.webLeft(recording, id: id)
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
