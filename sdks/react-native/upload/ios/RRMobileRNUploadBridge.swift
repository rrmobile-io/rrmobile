import Foundation
import RRMobileReactNativeRecord
import RRMobileRecord
import RRMobileUpload

/// Between the Turbo Module, `RRMobileRNUploadModule.mm`, and the iOS SDK's uploader
/// (decision 0032, point 3). The module runs every call but `recordingId` on the main thread, in the
/// order JavaScript made it. The record options are read by the recorder pod's reader, and the
/// plugins go through its registry, so a plugin's payloads find the uploader's recording.
@objc(RRMobileRNUploadBridge)
@MainActor
public final class RRMobileRNUploadBridge: NSObject {
    /// The JavaScript recording's number, the event as JSON, whether it is part of a checkout, and its
    /// sequence ID, or -1 for none, as for a `recording-meta` event.
    public typealias EventSink = @Sendable (_ recording: Int, _ json: String, _ isCheckout: Bool, _ sequenceId: Double) -> Void
    public typealias ErrorSink = @Sendable (_ recording: Int, _ message: String) -> Void

    private let onEvent: EventSink
    private let onError: ErrorSink
    /// The JavaScript number of the recording the uploader was started with last.
    private var current: Int?

    @objc(initWithOnEvent:onError:)
    public init(onEvent: @escaping EventSink, onError: @escaping ErrorSink) {
        self.onEvent = onEvent
        self.onError = onError
        super.init()
    }

    /// Starts the uploader with the options JSON of `src/options.ts`, the record options in `record`.
    @objc
    public func start(_ recording: Int, options json: String, sendsEvents: Bool) {
        let onError = onError
        let report: (String) -> Void = { message in onError(recording, message) }
        guard let object = RRMobileRNOptions.jsonObject(json) as? [String: Any],
              let serverUrl = object["serverUrl"] as? String,
              let publicApiKey = object["publicApiKey"] as? String
        else {
            report("rrmobile uploader: the options could not be read, so the uploader does not start.")
            return
        }
        var record = RRMobileRNOptions.recordOptions(
            object["record"] as? [String: Any] ?? [:], recording: recording, report: report
        )
        // The uploader's errors come here too (specs/api/uploader.md).
        record.errorHandler = { error in onError(recording, RRMobileRNRecordBridge.message(of: error)) }

        var options = UploadOptions(serverUrl: serverUrl, publicApiKey: publicApiKey, record: record)
        if let meta = object["meta"] { options.meta = Self.meta(meta) }
        if let value = RRMobileRNOptions.int(object["sessionTimeout"]) { options.sessionTimeout = value }
        if let value = RRMobileRNOptions.int(object["maxQueueBytes"]) { options.maxQueueBytes = value }
        if let value = RRMobileRNOptions.int(object["sendInterval"]) { options.sendInterval = value }
        if let value = RRMobileRNOptions.int(object["maxRetryInterval"]) { options.maxRetryInterval = value }
        if let value = RRMobileRNOptions.int(object["requestTimeout"]) { options.requestTimeout = value }
        if let value = RRMobileRNOptions.int(object["maxRequestBytes"]) { options.maxRequestBytes = value }
        if let value = RRMobileRNOptions.int(object["maxSocketMessageBytes"]) { options.maxSocketMessageBytes = value }
        switch object["allowedRedirects"] as? String {
        case "any": options.allowedRedirects = .any
        case "sameHost": options.allowedRedirects = .sameHost
        case "none": options.allowedRedirects = AllowedRedirects.none
        default: break
        }
        if sendsEvents {
            let onEvent = onEvent
            options.emit = { event, isCheckout, sequenceId in
                onEvent(recording, event.json(), isCheckout, sequenceId.map(Double.init) ?? -1)
            }
        }

        // A second start stops the uploader first, as the SDK does: the plugins of the recording
        // before are forgotten.
        if let current, current != recording { RRMobileRNPlugins.shared.forget(recording: current) }
        current = recording
        RRMobileUpload.start(options)
    }

    @objc
    public func stop(_ resetRecordingId: Bool) {
        RRMobileUpload.stop(resetRecordingId: resetRecordingId)
        if let current { RRMobileRNPlugins.shared.forget(recording: current) }
        current = nil
    }

    /// Stops the uploader if this bridge started it, when React Native tears its module down, as on a
    /// reload of the JavaScript: recording goes on only when the new JavaScript starts it again.
    @objc
    public func stopStarted() {
        guard current != nil else { return }
        stop(false)
    }

    /// The recording's ID, at once. Any thread: JavaScript calls it synchronously, on its own thread.
    @objc
    public nonisolated static func recordingId() -> String {
        RRMobileUpload.getRecordingId()
    }

    /// `payload` is JSON.
    @objc
    public func addCustomEvent(_ tag: String, payload: String) {
        guard let value = payloadValue(payload) else { return }
        RRMobileUpload.addCustomEvent(tag, payload: value)
    }

    @objc
    public func addAnnotation(_ kind: String, text: String?) {
        guard let annotation = RRMobileRNRecordBridge.annotation(kind, text: text) else { return }
        RRMobileUpload.addAnnotation(annotation)
    }

    /// `payload` is the JSON of an object of strings, numbers and booleans.
    @objc
    public func addMeta(_ payload: String) {
        guard let object = RRMobileRNOptions.jsonObject(payload) else { return reportUnreadable() }
        RRMobileUpload.addMeta(Self.meta(object))
    }

    @objc
    public func addPageviewMeta(_ payload: String) {
        guard let object = RRMobileRNOptions.jsonObject(payload) else { return reportUnreadable() }
        RRMobileUpload.addPageviewMeta(Self.meta(object))
    }

    private func payloadValue(_ json: String) -> JSONValue? {
        if let value = RRMobileRNOptions.jsonValue(json: json) { return value }
        reportUnreadable()
        return nil
    }

    private func reportUnreadable() {
        if let current { onError(current, "rrmobile uploader: a payload could not be read, so nothing is added.") }
    }

    /// The strings, finite numbers and booleans of a JSON object (specs/platforms/react-native.md,
    /// "Uploader", rule 6). JavaScript has left out the rest already.
    private static func meta(_ value: Any) -> [String: MetaValue] {
        guard let object = value as? [String: Any] else { return [:] }
        var meta: [String: MetaValue] = [:]
        for (key, value) in object {
            if let bool = RRMobileRNOptions.bool(value) {
                meta[key] = .bool(bool)
            } else if let number = RRMobileRNOptions.double(value) {
                meta[key] = .number(number)
            } else if let string = value as? String {
                meta[key] = .string(string)
            }
        }
        return meta
    }
}
