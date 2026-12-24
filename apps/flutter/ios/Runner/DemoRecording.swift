import Flutter
import Foundation
import RRMobileRecord
import RRMobileUpload

/// The app's recording. Native code owns it: the iOS SDK's uploader and recorder are started here, in
/// Swift, when the app starts, and send each recording to the collector service of this repo. Dart
/// only joins, with `RRMobile.attach()` (lib/sdk/recording.dart), and asks this type over a channel of
/// the app's own when the SDK section's buttons start or stop a recording.
@MainActor
enum DemoRecording {
  private static let channelName = "io.rrmobile.demo/recording"

  /// The app's name in a recording's metadata, and in its made-up key.
  private static let app = "flutter"

  private static var channel: FlutterMethodChannel?
  private static var recording = false
  private static var problem: String?

  /// What `--dart-define=…` gave the build. Flutter hands the defines to Xcode in base64, with commas
  /// between, and Info.plist keeps them as `DartDefines`.
  private static func define(_ name: String) -> String? {
    let defines = Bundle.main.object(forInfoDictionaryKey: "DartDefines") as? String ?? ""
    for item in defines.split(separator: ",") {
      guard let data = Data(base64Encoded: String(item)), let define = String(data: data, encoding: .utf8) else { continue }
      if define.hasPrefix(name + "=") { return String(define.dropFirst(name.count + 1)) }
    }
    return nil
  }

  /// The collector service's address: the one the build was given with
  /// `--dart-define=COLLECTOR_URL=…`, or else the service on this machine.
  private static let collectorURL = define("COLLECTOR_URL") ?? "http://localhost:4100"

  /// A build made with `--dart-define=RECORDING_START=dart` starts the recording in Dart instead.
  static let startsInDart = define("RECORDING_START") == "dart"

  /// Where the uploader sends each recording.
  private static var serverURL: String {
    var base = collectorURL.trimmingCharacters(in: .whitespaces)
    while base.hasSuffix("/") { base.removeLast() }
    return base + "/recordings/{recordingId}/events/ws"
  }

  /// Starts a recording, or carries on with a paused one under the same ID.
  static func start() {
    guard !recording else { return }
    problem = nil
    #if !DEBUG
      if !serverURL.hasPrefix("https://") {
        // Only a debug build sends to an address that is not HTTPS.
        problem = "Not recording: a build that is not a debug build needs an https COLLECTOR_URL."
        return
      }
    #endif
    var record = RecordOptions()
    record.errorHandler = { error in
      let message = "\(error)"
      Task { @MainActor in failed(message) }
    }
    RRMobileUpload.start(
      UploadOptions(
        serverUrl: serverURL,
        // Made up. The collector service stores which key a recording used and does not check it.
        publicApiKey: "public_key_\(app)",
        meta: ["app": .string(app)],
        record: record
      ))
    recording = true
  }

  /// Stops recording. With `reset` the next start begins a new recording.
  static func stop(reset: Bool) {
    RRMobileUpload.stop(resetRecordingId: reset)
    recording = false
  }

  /// The channel Dart asks over.
  static func listen(on messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: channelName, binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "demoToken":
        // The live demo of www.rrmobile.io starts the app with a token as this user default. Dart
        // checks it and runs the demo (lib/sdk/demo_mode.dart).
        result(UserDefaults.standard.string(forKey: "rrmobileDemo"))
        return
      case "start": start()
      case "stop": stop(reset: call.arguments as? Bool == true)
      case "state": break
      default:
        result(FlutterMethodNotImplemented)
        return
      }
      result(["recording": recording, "problem": problem as Any? ?? NSNull()] as [String: Any])
    }
    self.channel = channel
  }

  /// The SDK reports from any thread. Dart shows the last problem in the SDK section.
  private static func failed(_ message: String) {
    problem = message
    channel?.invokeMethod("problem", arguments: message)
  }
}
