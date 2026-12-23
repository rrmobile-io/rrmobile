import Flutter
import UIKit
@_spi(Guest) import RRMobileRecorder
import RRMobileUploader

/// The iOS side of the Flutter uploader: `RRMobileUploader.start` in Dart starts the iOS SDK's
/// uploader, which starts its recorder (feature spec 012, rule 6). Nothing is sent from Dart on iOS.
/// Every call answers with the recording's ID, so Dart has it at hand (rule 7).
public final class RRMobileUploaderPlugin: NSObject, FlutterPlugin, @unchecked Sendable {
    private var channel: FlutterMethodChannel?
    /// True while a recording that this engine's Dart started is active.
    private var started = false

    public static func register(with registrar: FlutterPluginRegistrar) {
        let plugin = RRMobileUploaderPlugin()
        let channel = FlutterMethodChannel(name: "io.rrmobile.uploader/control", binaryMessenger: registrar.messenger())
        registrar.addMethodCallDelegate(plugin, channel: channel)
        plugin.channel = channel
    }

    /// A recording that Dart started stops when its engine is destroyed (rule 11).
    public func detachFromEngine(for registrar: FlutterPluginRegistrar) {
        channel = nil
        guard started else { return }
        started = false
        RRMobileUploader.stop(resetRecordingId: false)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "start":
            guard let map = call.arguments as? [String: Any] else {
                result(FlutterError(code: "rrmobile", message: "The uploader got no options", details: nil))
                return
            }
            let record = map["record"] as? [String: Any] ?? [:]
            let options = Options.uploader(map, record: Options.record(record) { [weak self] error in self?.report(error) })
            started = true
            // Dart started it: the meta event says `flutter` (rule 48).
            // A channel's calls come on the main thread.
            MainActor.assumeIsolated {
                GuestHost.starting(platform: "flutter", appVersion: record["appVersion"] as? String, appBuild: record["appBuild"] as? String) {
                    RRMobileUploader.start(options)
                }
            }
        case "stop":
            started = false
            RRMobileUploader.stop(resetRecordingId: call.arguments as? Bool == true)
        case "getRecordingId":
            break
        case "addCustomEvent":
            let arguments = call.arguments as? [Any] ?? []
            if let tag = arguments.first as? String {
                RRMobileUploader.addCustomEvent(tag, payload: Values.json(arguments.count > 1 ? arguments[1] : nil))
            }
        case "addAnnotation":
            let map = call.arguments as? [String: Any]
            let text = map?["text"] as? String
            switch map?["type"] as? String {
            case "caption": RRMobileUploader.addAnnotation(.caption(text))
            case "timelineMarker": if let text, !text.isEmpty { RRMobileUploader.addAnnotation(.timelineMarker(text)) }
            default: break
            }
        case "addMeta":
            RRMobileUploader.addMeta(Options.meta(call.arguments))
        case "addPageviewMeta":
            RRMobileUploader.addPageviewMeta(Options.meta(call.arguments))
        default:
            result(FlutterMethodNotImplemented)
            return
        }
        result(RRMobileUploader.getRecordingId())
    }

    /// An error of the host's goes to the Dart `errorHandler`, after it happened (rule 27).
    private func report(_ error: any Error) {
        let message = String(describing: error)
        DispatchQueue.main.async { self.channel?.invokeMethod("error", arguments: message) }
    }
}
