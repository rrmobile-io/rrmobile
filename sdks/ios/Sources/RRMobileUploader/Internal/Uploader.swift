import Foundation
import RRMobileRecorder

/// The recorder, as the uploader uses it. Tests put a made-up recorder behind it.
protocol RecorderPort: AnyObject {
    /// Starts a recording and returns what stops it.
    @MainActor func record(_ options: RecordOptions, emit: @escaping @Sendable (Event, Bool) -> Void) -> () -> Void
    func addCustomEvent(_ tag: String, payload: JSONValue)
    func addAnnotation(_ annotation: Annotation)
    func takeFullSnapshot()
}

/// What the uploader reads from the app and the device.
struct Platform {
    /// The bundle ID.
    var appId: String
    /// The user's first language, such as `en-US`. Read on the main thread, when the uploader starts.
    var language: () -> String?
    /// `visitor`, `timezone`, `screenWidth`, `screenHeight` and `devicePixelRatio`. Read only with
    /// `includePii`, on the main thread, when the uploader starts.
    var personal: () -> [String: JSONValue]
    /// Asks iOS for time to send after the app went to the background. What it returns gives the time back.
    var beginBackgroundWork: () -> (() -> Void)
}

/// Wraps the recorder: owns the recording ID, numbers the events and hands them to a `Transport`
/// (specs/api/uploader.md).
final class Uploader: @unchecked Sendable {
    /// One `start`, until the `stop` that ends it.
    private final class Run {
        let options: UploaderOptions
        let appId: String
        let language: String?
        let personal: [String: JSONValue]
        let beginBackgroundWork: () -> (() -> Void)
        var transport: Transport!
        var recordingMeta: Event!
        var stopRecorder: (() -> Void)?
        /// The recorder emitted an event to the current recording.
        var emitted = false
        /// The recorder emitted its first full snapshot.
        var ready = false
        var backgroundedAt: Int64?

        init(options: UploaderOptions, platform: Platform) {
            self.options = options
            appId = platform.appId
            language = platform.language()
            personal = options.record.includePii ? platform.personal() : [:]
            beginBackgroundWork = platform.beginBackgroundWork
        }
    }

    private struct Numbered {
        let event: Event
        let isCheckout: Bool
        let sequenceId: Int64?
    }

    /// One version number for the recorder and the uploader (decision 0014). The recorder's is `RRMobile.version`.
    static let version = "0.1.0"

    /// What the events are, for the backend: this uploader sends the wireframe format.
    static let eventFormat = "wireframe"

    private let recorder: RecorderPort
    private let network: Network
    private let scheduler: Scheduler
    private let timing: Timing
    private let now: () -> Int64
    private let log: (String) -> Void

    private let lock = NSLock()
    private var recordingId: String?
    private var nextSequenceId: Int64 = 0
    private var run: Run?
    /// Custom events and annotations added before the recorder's first full snapshot.
    private var waiting: [Event] = []
    /// True from the app's `stop` until the next `start`. A call made then is not kept.
    private var stopped = false
    /// The most calls that are kept. The oldest goes first.
    static let mostWaiting = 1000

    init(
        recorder: RecorderPort, network: Network, scheduler: Scheduler, timing: Timing = Timing(),
        now: @escaping () -> Int64 = { Int64(Date().timeIntervalSince1970 * 1000) }, log: @escaping (String) -> Void
    ) {
        self.recorder = recorder
        self.network = network
        self.scheduler = scheduler
        self.timing = timing
        self.now = now
        self.log = log
    }

    @MainActor
    func start(_ options: UploaderOptions, platform: Platform) {
        if let problem = Uploader.problem(with: options) {
            report(RRMobileUploaderError.invalidOption(problem), to: options)
            return
        }
        stop(resetRecordingId: false, keepWaiting: true)
        let run = Run(options: options, platform: platform)
        network.allow(options.allowedRedirects)
        lock.lock()
        stopped = false
        let opened = open(run, at: now())
        if opened { self.run = run }
        lock.unlock()
        guard opened else {
            report(RRMobileUploaderError.invalidOption("serverUrl is not an http, https, ws or wss URL"), to: options)
            return
        }

        let stopRecorder = recorder.record(options.record) { [weak self] event, isCheckout in
            self?.emitted(run, event, isCheckout)
        }
        lock.lock()
        run.stopRecorder = stopRecorder
        let stale = self.run !== run
        lock.unlock()
        // stop was called while the recorder was starting.
        if stale { stopRecorder() }
    }

    func stop(resetRecordingId: Bool) {
        stop(resetRecordingId: resetRecordingId, keepWaiting: false)
        lock.lock()
        stopped = true
        lock.unlock()
    }

    private func stop(resetRecordingId: Bool, keepWaiting: Bool) {
        lock.lock()
        if !keepWaiting { waiting.removeAll() }
        let run = self.run
        self.run = nil
        let stopRecorder = run?.stopRecorder
        lock.unlock()
        // Outside the lock: the recorder waits here for an emit that is running, and that emit takes the lock.
        stopRecorder?()
        lock.lock()
        if let run {
            let tag = resetRecordingId ? "close-permanent" : "close-temporary"
            run.transport.close(run.emitted ? outgoing(Uploader.custom(tag, [:], now()), number()) : nil)
        }
        if resetRecordingId { forget() }
        lock.unlock()
    }

    func getRecordingId() -> String {
        lock.lock()
        defer { lock.unlock() }
        return currentRecordingId()
    }

    func addCustomEvent(_ tag: String, payload: JSONValue) {
        lock.lock()
        if run?.ready != true {
            // The payload is a value, so what the app changes later does not reach this event.
            keep(Uploader.custom(tag, payload, now()))
            lock.unlock()
            return
        }
        lock.unlock()
        recorder.addCustomEvent(tag, payload: payload)
    }

    /// Keeps a call made before the recording is ready (specs/api/uploader.md#before-the-recording-starts).
    /// Called with the lock held.
    private func keep(_ event: Event) {
        guard !stopped else { return }
        if waiting.count >= Uploader.mostWaiting { waiting.removeFirst(waiting.count - Uploader.mostWaiting + 1) }
        waiting.append(event)
    }

    func addAnnotation(_ annotation: Annotation) {
        lock.lock()
        if run?.ready != true {
            // Not a switch: the recorder's XCFramework is built for distribution, where a switch over its
            // enum needs a case for values it may gain, which a build from source warns is never reached.
            if case .caption(let text) = annotation {
                var data: [String: JSONValue] = ["type": "caption"]
                if let text, !text.isEmpty { data["text"] = .string(text) }
                keep(Event(type: Uploader.annotation, data: .object(data), timestamp: now()))
            } else if case .timelineMarker(let text) = annotation, !text.isEmpty {
                // A timeline marker with no text is ignored, as the recorder ignores it.
                keep(Event(type: Uploader.annotation, data: ["type": "timelineMarker", "text": .string(text)], timestamp: now()))
            }
            lock.unlock()
            return
        }
        lock.unlock()
        recorder.addAnnotation(annotation)
    }

    /// The recorder's emit. Called for one event at a time, in order.
    private func emitted(_ run: Run, _ event: Event, _ isCheckout: Bool) {
        var out: [Numbered] = []
        lock.lock()
        guard self.run === run else {
            lock.unlock()
            return
        }
        let state = Uploader.lifecycle(of: event)
        if state == "background" { run.backgroundedAt = event.timestamp }
        if state == "foreground" {
            let since = run.backgroundedAt
            run.backgroundedAt = nil
            if let since, event.timestamp - since > Int64(run.options.sessionTimeout) {
                // The old recording ended when the app left. A new one starts with this event.
                run.transport.close(run.emitted ? outgoing(Uploader.custom("close-permanent", [:], since), number()) : nil)
                forget()
                _ = open(run, at: event.timestamp)
            }
            run.transport.enterForeground()
        }

        out.append(send(run, event, isCheckout))
        if state == "background" { run.transport.enterBackground(done: run.beginBackgroundWork()) }

        if event.type == Uploader.fullSnapshot, !run.ready {
            run.ready = true
            for kept in waiting { out.append(send(run, kept, false)) }
            waiting.removeAll()
        }
        lock.unlock()

        guard let emit = run.options.emit else { return }
        for item in out { emit(item.event, item.isCheckout, item.sequenceId) }
    }

    // Everything below runs with the lock held, except `report`.

    private func send(_ run: Run, _ event: Event, _ isCheckout: Bool) -> Numbered {
        if !run.emitted {
            // Metadata is the first thing a backend sees of a recording, and nothing is sent before the recorder emits.
            run.emitted = true
            run.transport.send(outgoing(run.recordingMeta, nil))
        }
        let sequenceId = Uploader.isRecordingMeta(event) ? nil : number()
        run.transport.send(outgoing(event, sequenceId))
        return Numbered(event: event, isCheckout: isCheckout, sequenceId: sequenceId)
    }

    /// Gives `run` a transport for the current recording ID. False when `serverUrl` is not a URL.
    private func open(_ run: Run, at timestamp: Int64) -> Bool {
        let options = run.options
        let id = currentRecordingId()
        guard let addresses = Addresses(serverUrl: options.serverUrl, recordingId: id, publicApiKey: options.publicApiKey) else {
            return false
        }
        let recorder = recorder
        run.transport = Transport(
            network: network, addresses: addresses, publicApiKey: options.publicApiKey, maxQueueBytes: options.maxQueueBytes,
            timing: timing, scheduler: scheduler, log: log,
            onLoss: { [weak self] in
                self?.report(RRMobileUploaderError.queueFull(maxQueueBytes: options.maxQueueBytes), to: options)
            },
            onRoom: { recorder.takeFullSnapshot() }
        )
        run.emitted = false

        var payload: [String: JSONValue] = ["domain": .string(run.appId), "includePii": .bool(options.record.includePii)]
        if !addresses.idInAddress { payload["recordingId"] = .string(id) }
        for (name, value) in run.personal { payload[name] = value }
        if let language = run.language { payload["language"] = .string(language) }
        for (name, value) in options.meta { payload[name] = value.json }
        payload["recordVersion"] = .string(Uploader.version)
        // After the meta option, which cannot replace it: a backend converts by it.
        payload["eventFormat"] = .string(Uploader.eventFormat)
        run.recordingMeta = Uploader.custom("recording-meta", .object(payload), timestamp)
        return true
    }

    private func currentRecordingId() -> String {
        if let recordingId { return recordingId }
        let made = UUID().uuidString.lowercased()
        recordingId = made
        return made
    }

    private func forget() {
        recordingId = nil
        nextSequenceId = 0
    }

    private func number() -> Int64 {
        defer { nextSequenceId += 1 }
        return nextSequenceId
    }

    private func outgoing(_ event: Event, _ sequenceId: Int64?) -> Outgoing {
        var json = event.json()
        if let sequenceId {
            json.removeLast()
            json += ",\"sequenceId\":\(sequenceId)}"
        }
        return Outgoing(json: json, isRecordingMeta: Uploader.isRecordingMeta(event), isMeta: event.type == Uploader.meta)
    }

    func report(_ error: any Error, to options: UploaderOptions) {
        if let handler = options.record.errorHandler {
            handler(error)
        } else {
            log("\(error)")
        }
    }

    private static let fullSnapshot = 2
    private static let meta = 4
    private static let customEvent = 5
    private static let plugin = 6
    private static let annotation = 8

    private static func custom(_ tag: String, _ payload: JSONValue, _ timestamp: Int64) -> Event {
        Event(type: customEvent, data: ["tag": .string(tag), "payload": payload], timestamp: timestamp)
    }

    private static func field(_ name: String, of value: JSONValue) -> JSONValue? {
        if case .object(let fields) = value { return fields[name] }
        return nil
    }

    private static func isRecordingMeta(_ event: Event) -> Bool {
        event.type == customEvent && field("tag", of: event.data) == .string("recording-meta")
    }

    /// `background` or `foreground` for one of the recorder's lifecycle events.
    private static func lifecycle(of event: Event) -> String? {
        guard event.type == plugin, field("plugin", of: event.data) == .string("rrmobile/lifecycle@1"),
            let payload = field("payload", of: event.data), case .string(let state)? = field("state", of: payload)
        else { return nil }
        return state
    }

    /// What is wrong with `options`, or nil.
    private static func problem(with options: UploaderOptions) -> String? {
        if options.sessionTimeout < 0 { return "sessionTimeout must be 0 or more, but is \(options.sessionTimeout)" }
        if options.maxQueueBytes <= 0 { return "maxQueueBytes must be more than 0, but is \(options.maxQueueBytes)" }
        if options.meta.values.contains(where: { if case .number(let number) = $0 { return !number.isFinite } else { return false } }) {
            return "meta numbers must be finite"
        }
        return nil
    }
}
