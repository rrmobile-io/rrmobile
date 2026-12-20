import Foundation
import RRMobileRecorder
import UIKit

/// Between the Turbo Module, `RRMobileRNRecorderModule.mm`, and the iOS SDK's Swift API
/// (decision 0032, point 3). The module runs every call on the main thread, in the order JavaScript
/// made it (specs/platforms/react-native.md, "Recording", rule 2), and hands it on here.
///
/// Events leave through `onEvent` on the SDK's queue, one at a time and in order; errors through
/// `onError`, on whichever thread the SDK reports them. Both reach JavaScript through the module's
/// event emitters, which are safe from any thread and keep the order of one thread.
@objc(RRMobileRNRecorderBridge)
@MainActor
public final class RRMobileRNRecorderBridge: NSObject {
    /// The JavaScript recording's number, the event as JSON, and whether it is part of a checkout.
    public typealias EventSink = @Sendable (_ recording: Int, _ json: String, _ isCheckout: Bool) -> Void
    /// The JavaScript recording's number and the error's message.
    public typealias ErrorSink = @Sendable (_ recording: Int, _ message: String) -> Void

    private let onEvent: EventSink
    private let onError: ErrorSink
    /// What stops each recording this bridge started, by its JavaScript number.
    private var stops: [Int: StopHandle] = [:]
    /// The recording started last, which a payload that cannot be read is reported to.
    private var latest: Int?

    @objc(initWithOnEvent:onError:)
    public init(onEvent: @escaping EventSink, onError: @escaping ErrorSink) {
        self.onEvent = onEvent
        self.onError = onError
        super.init()
    }

    /// Starts the recording `recording` with the options JSON of `src/options.ts`.
    @objc
    public func record(_ recording: Int, options json: String, sendsEvents: Bool) {
        let onError = onError
        var options = RRMobileRNOptions.recordOptions(json: json, recording: recording) { message in
            onError(recording, message)
        }
        options.errorHandler = { error in onError(recording, Self.message(of: error)) }
        let onEvent = onEvent
        // Without emit, as for a recording only the uploader sends, no event crosses (rule 5).
        let emit: @Sendable (Event, Bool) -> Void
        if sendsEvents {
            emit = { event, isCheckout in onEvent(recording, event.json(), isCheckout) }
        } else {
            emit = { _, _ in }
        }
        stops[recording] = RRMobile.record(options, emit: emit)
        latest = recording
    }

    /// Stops the recording `recording`. Another recording, as one the uploader started, goes on.
    @objc
    public func stop(_ recording: Int) {
        stops.removeValue(forKey: recording)?.stop()
        RRMobileRNPlugins.shared.forget(recording: recording)
        if latest == recording { latest = nil }
    }

    /// Stops every recording this bridge started, when React Native tears its module down, as on a
    /// reload of the JavaScript.
    @objc
    public func stopAll() {
        for recording in Array(stops.keys) { stop(recording) }
    }

    @objc
    public func setScreenName(_ name: String) {
        RRMobile.setScreenName(name)
    }

    /// `payload` is JSON.
    @objc
    public func addCustomEvent(_ tag: String, payload: String) {
        guard let value = payloadValue(payload) else { return }
        RRMobile.addCustomEvent(tag, payload: value)
    }

    /// `kind` is `caption` or `timelineMarker`.
    @objc
    public func addAnnotation(_ kind: String, text: String?) {
        guard let annotation = Self.annotation(kind, text: text) else { return }
        RRMobile.addAnnotation(annotation)
    }

    @objc
    public func takeFullSnapshot(_ isCheckout: Bool) {
        RRMobile.takeFullSnapshot(isCheckout: isCheckout)
    }

    /// A payload of plugin `plugin` of the recording `recording`, as JSON.
    @objc
    public func addPluginEvent(_ recording: Int, plugin: Int, payload: String) {
        guard let value = RRMobileRNOptions.jsonValue(json: payload) else {
            onError(recording, "rrmobile: a plugin's payload could not be read, so no event is added.")
            return
        }
        RRMobileRNPlugins.shared.add(recording: recording, index: plugin, payload: value)
    }

    /// Sets the marker of `RRMobileMarkerView` on its view: rrweb's class name in the SDK's `rrClass`
    /// (specs/platforms/react-native.md, "Markers", rule 2). `nil` or an empty text takes it off.
    @objc(setMarker:onView:)
    public static func setMarker(_ marker: String?, on view: UIView) {
        view.rrClass = (marker?.isEmpty ?? true) ? nil : marker
    }

    private func payloadValue(_ json: String) -> JSONValue? {
        if let value = RRMobileRNOptions.jsonValue(json: json) { return value }
        if let latest { onError(latest, "rrmobile: a payload could not be read, so no event is added.") }
        return nil
    }

    /// The annotation of `addAnnotation(kind, text)`, the same for the uploader.
    public nonisolated static func annotation(_ kind: String, text: String?) -> Annotation? {
        switch kind {
        case "caption": return .caption(text)
        case "timelineMarker": return .timelineMarker(text ?? "")
        default: return nil
        }
    }

    /// The message an error is reported to JavaScript with.
    public nonisolated static func message(of error: any Error) -> String {
        String(describing: error)
    }
}
