import RRMobileRecorder
import RRMobileUploader
import SwiftUI
import WebKit

/// The only file that talks to the iOS SDK in `sdks/ios`: the recorder and the uploader.
///
/// The app records through the uploader, which sends each recording to the collector service of
/// this repo. The uploader also hands every event to `emitted`, which writes it to a file, one
/// event per line, which the export hands out.
nonisolated enum Recording {
    static let available = true

    /// Where recordings are sent. `{recordingId}` is where the uploader puts the recording's ID.
    static let serverURL = collectorURL + "/recordings/{recordingId}/events/ws"

    /// The collector service's address: the build setting `COLLECTOR_URL`, in `Config.xcconfig`.
    private static let collectorURL: String = {
        var text = (Bundle.main.object(forInfoDictionaryKey: "CollectorURL") as? String ?? "")
            .trimmingCharacters(in: .whitespaces)
        while text.hasSuffix("/") { text.removeLast() }
        return text.isEmpty ? "http://localhost:4100" : text
    }()

    /// Made up. The collector service stores which key a recording used and does not check it.
    private static let publicAPIKey = "public_key_ios"

    /// The origin the bundled page of PLC-03 is given as its base URL, so that the recorder can list it.
    /// The name is made up, and nothing is loaded from it.
    static let pageOrigin = "https://catalog.rrmobile.example"

    /// The real website of PLC-10, loaded from the network.
    static let website = "https://example.com"

    /// Records the pages a web view shows, with rrweb inside the page, when they are of this origin.
    /// A page of any other origin is not recorded. Call it before the web view loads its first page.
    @MainActor static func recordPages(of webView: WKWebView, origin: String) {
        RRMobile.recordWebView(webView, options: WebViewOptions(allowedOrigins: [origin]))
    }

    @MainActor static var statusText: String {
        let state = RecordingState.shared
        if let problem = state.problem { return "\(state.phase.rawValue). \(problem)" }
        switch state.phase {
        case .idle: return "Not recording."
        case .recording: return "Recording: \(state.eventCount) events."
        case .paused: return "Paused at \(state.eventCount) events."
        case .stopped: return "Stopped at \(state.eventCount) events."
        }
    }

    @MainActor static var isRecording: Bool { RecordingState.shared.phase == .recording }

    /// The ID of the current recording, which is its name in the collector service. Nil before the first one.
    @MainActor static var recordingID: String? { RecordingState.shared.recordingID }

    /// The name of the screen now on top, such as "catalog/TXT" or "shop/login".
    static func setScreenName(_ name: String) {
        RRMobile.setScreenName(name)
    }

    /// Starts recording when the app starts, unless it was launched with "-record NO".
    @MainActor static func startAtLaunch() {
        let defaults = UserDefaults.standard
        if defaults.object(forKey: "record") == nil || defaults.bool(forKey: "record") { start() }
    }

    /// The four buttons of SDK-01. Start begins a new recording, unless one is paused: then it carries on.
    @MainActor static func start() {
        let state = RecordingState.shared
        guard state.phase != .recording else { return }
        state.problem = nil

        var record = RecordOptions()
        // An address can carry a token, as the signed picture of GFX-04 does. Nothing after the "?" is recorded.
        record.transformImageUrlFn = { url, _ in String(url.prefix { $0 != "?" }) }
        record.errorHandler = { error in
            let text = "\(error)"
            Task { @MainActor in RecordingState.shared.problem = text }
        }
        RRMobileUploader.start(UploaderOptions(
            serverUrl: serverURL,
            publicApiKey: publicAPIKey,
            meta: ["app": "ios", "appVersion": .string(appVersion)],
            record: record,
            emit: emitted
        ))
        // A paused recording keeps its ID, so its file carries on. Any other start has a new one.
        let id = RRMobileUploader.getRecordingId()
        if file.begin(id) {
            state.eventCount = 0
            state.byteCount = 0
            state.recent = []
        }
        state.recordingID = id
        state.phase = .recording
    }

    /// Joins the recording to the website's live demo (`DemoMode`): starts recording if it is not,
    /// and puts the demo's token in the recording's metadata as `demo`.
    @MainActor static func joinDemo(_ token: String) {
        if RecordingState.shared.phase != .recording { start() }
        RRMobileUploader.addMeta(["demo": .string(token)])
    }

    /// Stops recording for now. Resume carries on with the same recording.
    @MainActor static func pause() {
        guard RecordingState.shared.phase == .recording else { return }
        RRMobileUploader.stop(resetRecordingId: false)
        RecordingState.shared.phase = .paused
    }

    @MainActor static func resume() {
        guard RecordingState.shared.phase == .paused else { return }
        start()
    }

    /// Ends the recording. The next Start begins a new one.
    @MainActor static func stop() {
        let state = RecordingState.shared
        guard state.phase == .recording || state.phase == .paused else { return }
        RRMobileUploader.stop(resetRecordingId: true)
        state.phase = .stopped
    }

    /// A custom event with a name and a few values.
    static func addCustomEvent(_ tag: String, payload: [String: any Sendable] = [:]) {
        RRMobileUploader.addCustomEvent(tag, payload: .object(payload.mapValues(json)))
    }

    /// The custom event the SDK panel sends (SDK-04).
    static func sendDemoEvent() {
        addCustomEvent("demo-event", payload: ["source": "sdk-panel"])
    }

    /// A marker on the player's timeline (SDK-04).
    static func addTimelineMarker() {
        RRMobileUploader.addAnnotation(.timelineMarker("Marker from the SDK section"))
    }

    /// Asks the recorder for a full snapshot now (SDK-04).
    static func takeFullSnapshot() {
        RRMobile.takeFullSnapshot()
    }

    /// The events the recorder emitted so far, and their size (SDK-05 and SDK-07).
    @MainActor static var eventCount: Int { RecordingState.shared.eventCount }
    @MainActor static var byteCount: Int { RecordingState.shared.byteCount }

    /// The newest events, newest first (SDK-05).
    @MainActor static var recentEvents: [String] { RecordingState.shared.recent }

    /// The file with the events of the current recording, one event per line (SDK-06). Nil when there are none.
    @MainActor static func export() -> URL? {
        RecordingState.shared.eventCount > 0 ? file.url : nil
    }

    // MARK: The uploader

    private static let file = EventFile()

    private static let appVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""

    /// Called by the uploader for every event of the recorder, on the SDK's own thread.
    private static func emitted(_ event: Event, _ isCheckout: Bool, _ sequenceId: Int64?) {
        // The uploader began a new recording by itself, after a long time in the background.
        if sequenceId == 0 {
            let id = RRMobileUploader.getRecordingId()
            if file.begin(id) {
                Task { @MainActor in
                    let state = RecordingState.shared
                    state.recordingID = id
                    state.recent = []
                }
            }
        }
        let line = event.json()
        let totals = file.append(line)
        let summary = "\(name(of: event.type)), \(line.utf8.count) B"
        Task { @MainActor in
            let state = RecordingState.shared
            state.eventCount = totals.count
            state.byteCount = totals.bytes
            state.recent = Array(([summary] + state.recent).prefix(8))
        }
    }

    private static func name(of type: Int) -> String {
        switch type {
        case 2: return "full snapshot"
        case 3: return "change"
        case 4: return "meta"
        case 5: return "custom event"
        case 6: return "plugin event"
        case 8: return "annotation"
        default: return "event \(type)"
        }
    }

    private static func json(_ value: any Sendable) -> JSONValue {
        switch value {
        case let value as String: return .string(value)
        case let value as Bool: return .bool(value)
        case let value as Int: return .number(Double(value))
        case let value as Double: return .number(value)
        default: return .string(String(describing: value))
        }
    }
}

/// What the screens show of the recording. Reading it in a view's body keeps the view up to date.
@Observable
final class RecordingState {
    enum Phase: String {
        case idle = "Not recording"
        case recording = "Recording"
        case paused = "Paused"
        case stopped = "Stopped"
    }

    static let shared = RecordingState()

    var phase = Phase.idle
    /// The ID the uploader gave the current recording.
    var recordingID: String?
    var eventCount = 0
    var byteCount = 0
    var recent: [String] = []
    /// The last thing the recorder reported as wrong.
    var problem: String?
}

/// The file the events of one recording are written to, one per line, from the SDK's own thread.
private nonisolated final class EventFile: @unchecked Sendable {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("rrmobile-recording.ndjson")
    private let lock = NSLock()
    private var handle: FileHandle?
    private var id: String?
    private var count = 0
    private var bytes = 0

    /// Empties the file for the recording with this ID. Does nothing, and returns false, when the file is that recording's already.
    func begin(_ id: String) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        guard self.id != id else { return false }
        self.id = id
        try? handle?.close()
        FileManager.default.createFile(atPath: url.path, contents: nil)
        handle = try? FileHandle(forWritingTo: url)
        count = 0
        bytes = 0
        return true
    }

    func append(_ line: String) -> (count: Int, bytes: Int) {
        lock.lock()
        defer { lock.unlock() }
        let data = Data((line + "\n").utf8)
        try? handle?.write(contentsOf: data)
        count += 1
        bytes += data.count
        return (count, bytes)
    }
}

/// What the recorder is asked to do with a view and everything in it (SDK-02 and SDK-03).
/// The names are the app's; `recordingMarker(_:)` turns each into the SDK's marker.
nonisolated enum RecordingMarker: String, CaseIterable, Sendable {
    case none = "No marker"
    case mask = "Mask"
    case unmask = "Unmask"
    case block = "Block"
}

extension View {
    /// Gives the view an identifier that the recording carries, and that UI tests find it by.
    /// `accessibilityIdentifier(_:)` alone names a SwiftUI view for UI tests only.
    func recordingIdentifier(_ identifier: String) -> some View {
        rrIdentifier(identifier)
    }

    /// Tells the recorder the address a network picture was loaded from. The recorder never reads pixels.
    func recordingImageURL(_ url: URL?) -> some View {
        rrImageUrl(url)
    }

    /// Puts the SDK's marker on the view.
    @ViewBuilder
    func recordingMarker(_ marker: RecordingMarker) -> some View {
        switch marker {
        case .none: self
        case .mask: rrMask()
        case .unmask: rrUnmask()
        case .block: rrBlock()
        }
    }
}

extension UIView {
    /// Gives a UIKit view the identifier that the recording carries, and that UI tests find it by:
    /// its accessibility identifier.
    func recordingIdentifier(_ identifier: String) {
        rrIdentifier(identifier)
    }

    /// Tells the recorder the address a network picture in this image view was loaded from. The
    /// recorder never reads pixels. On any other view it marks nothing.
    func recordingImageURL(_ url: URL?) {
        (self as? UIImageView)?.rrImageUrl(url)
    }

    /// Puts the SDK's marker on a UIKit view, in place of the one it had. The same words can be set
    /// in a storyboard, in the view's Rr Class field (SDK-U01).
    func recordingMarker(_ marker: RecordingMarker) {
        rrMask(marker == .mask)
        rrUnmask(marker == .unmask)
        rrBlock(marker == .block)
    }
}
