import Foundation
import os
import RRMobileRecorder
import UIKit

/// The uploader's entry point. It wraps `RRMobile`: it starts the recorder, gives the recording an ID
/// and sends the events to a backend with the rrweb Cloud protocol.
///
/// The contract is in specs/api/uploader.md and specs/platforms/ios.md. An app that uses the uploader
/// does not call `RRMobile.record` itself.
public enum RRMobileUploader {
    /// The version of this SDK, as the recording's metadata carries it. The same as `RRMobile.version`.
    public static let version = Uploader.version

    private static let logger = Logger(subsystem: "rrmobile", category: "uploader")

    // Made when first used, so an app that never starts the uploader pays for none of it.
    private static let uploader = Uploader(
        recorder: LiveRecorder(), network: URLSessionNetwork(), scheduler: QueueScheduler(),
        log: { message in logger.warning("\(message, privacy: .public)") }
    )

    /// Starts the recorder and starts sending its events. Must be called on the main thread.
    /// When the uploader is already started, it is stopped first as `stop(resetRecordingId: false)` does.
    @MainActor
    public static func start(_ options: UploaderOptions) {
        guard Thread.isMainThread else {
            uploader.report(RRMobileUploaderError.notOnMainThread, to: options)
            return
        }
        uploader.start(options, platform: Platform(
            appId: Bundle.main.bundleIdentifier ?? "",
            language: { Locale.preferredLanguages.first },
            personal: { MainActor.assumeIsolated { personal() } },
            beginBackgroundWork: beginBackgroundWork
        ))
    }

    /// Stops the recorder and closes the recording. With `resetRecordingId` the next `start` begins a
    /// new recording; without it the next `start` carries on with the same one.
    public static func stop(resetRecordingId: Bool) {
        uploader.stop(resetRecordingId: resetRecordingId)
    }

    /// The recording ID. When there is none yet, this makes the one the next `start` uses.
    public static func getRecordingId() -> String {
        uploader.getRecordingId()
    }

    /// Adds a custom event. Before the recording has started, the event is kept with the time of this
    /// call and sent once it has.
    public static func addCustomEvent(_ tag: String, payload: JSONValue = .null) {
        uploader.addCustomEvent(tag, payload: payload)
    }

    /// Adds a caption or a timeline marker. Kept like a custom event before the recording has started.
    public static func addAnnotation(_ annotation: Annotation) {
        uploader.addAnnotation(annotation)
    }

    /// Adds to the recording's metadata.
    public static func addMeta(_ payload: [String: MetaValue]) {
        uploader.addCustomEvent("recording-meta", payload: .object(payload.mapValues(\.json)))
    }

    /// Adds metadata for the current screen.
    public static func addPageviewMeta(_ payload: [String: MetaValue]) {
        uploader.addCustomEvent("pageview-meta", payload: .object(payload.mapValues(\.json)))
    }

    /// What `includePii` adds to the recording's metadata.
    @MainActor
    private static func personal() -> [String: JSONValue] {
        let defaults = UserDefaults.standard
        let key = "rrmobile-uploader.visitor"
        var visitor = defaults.string(forKey: key)
        if visitor == nil {
            visitor = UUID().uuidString.lowercased()
            defaults.set(visitor, forKey: key)
        }
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let screen = (scenes.first { $0.activationState == .foregroundActive } ?? scenes.first)?.screen ?? UIScreen.main
        return [
            "visitor": .string(visitor ?? ""),
            "timezone": .string(TimeZone.current.identifier),
            "screenWidth": .number(Double(screen.bounds.width).rounded()),
            "screenHeight": .number(Double(screen.bounds.height).rounded()),
            "devicePixelRatio": .number(Double(screen.scale)),
        ]
    }

    /// iOS stops an app soon after it goes to the background. This asks for the time to send what the
    /// queue holds, and what it returns gives the time back.
    private static func beginBackgroundWork() -> (() -> Void) {
        let work = BackgroundWork()
        DispatchQueue.main.async {
            MainActor.assumeIsolated { work.begin() }
        }
        return { work.end() }
    }
}

private final class LiveRecorder: RecorderPort {
    @MainActor
    func record(_ options: RecordOptions, emit: @escaping @Sendable (Event, Bool) -> Void) -> () -> Void {
        let handle = RRMobile.record(options, emit: emit)
        return { handle.stop() }
    }

    func addCustomEvent(_ tag: String, payload: JSONValue) {
        RRMobile.addCustomEvent(tag, payload: payload)
    }

    func addAnnotation(_ annotation: Annotation) {
        RRMobile.addAnnotation(annotation)
    }

    func takeFullSnapshot() {
        RRMobile.takeFullSnapshot(isCheckout: true)
    }
}

/// One stretch of background time asked of iOS. It is given back once, whoever asks first: the
/// uploader when it is done, or iOS when the time runs out.
private final class BackgroundWork: @unchecked Sendable {
    private let lock = NSLock()
    private var task = UIBackgroundTaskIdentifier.invalid
    private var ended = false

    @MainActor
    func begin() {
        lock.lock()
        let alreadyEnded = ended
        lock.unlock()
        if alreadyEnded { return }
        let id = UIApplication.shared.beginBackgroundTask(withName: "rrmobile-uploader") { [weak self] in self?.end() }
        lock.lock()
        task = id
        let endNow = ended
        lock.unlock()
        if endNow { finish() }
    }

    func end() {
        lock.lock()
        ended = true
        lock.unlock()
        finish()
    }

    private func finish() {
        lock.lock()
        let id = task
        task = .invalid
        lock.unlock()
        guard id != .invalid else { return }
        DispatchQueue.main.async {
            MainActor.assumeIsolated { UIApplication.shared.endBackgroundTask(id) }
        }
    }
}
