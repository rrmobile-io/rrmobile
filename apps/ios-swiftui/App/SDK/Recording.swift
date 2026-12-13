import SwiftUI

/// The only file that talks to the recorder.
///
/// There is no iOS SDK yet (`sdks/ios` is not started), so every call here does nothing and
/// the SDK panel and the catalog's SDK section say so. When the SDK exists, this file starts
/// it and passes these calls on; no other file should need to change.
nonisolated enum Recording {
    /// False until an iOS SDK is linked into the app.
    static let available = false

    static let statusText = "Not recording. The iOS SDK is not built yet."

    /// Where recordings are sent. Nil while nothing is sent anywhere.
    static let serverURL: String? = nil

    /// The name of the screen now on top, such as "catalog/TXT" or "shop/login".
    static func setScreenName(_ name: String) {}

    /// The four buttons of SDK-01.
    static func start() {}
    static func pause() {}
    static func resume() {}
    static func stop() {}

    /// A custom event with a name and a few values.
    static func addCustomEvent(_ tag: String, payload: [String: any Sendable] = [:]) {}

    /// The custom event the SDK panel sends (SDK-04).
    static func sendDemoEvent() {
        addCustomEvent("demo-event", payload: ["source": "sdk-panel"])
    }

    /// A marker on the player's timeline (SDK-04).
    static func addTimelineMarker() {}

    /// Asks the recorder for a full snapshot now (SDK-04).
    static func takeFullSnapshot() {}

    /// The events the recorder emitted so far, and their size (SDK-05 and SDK-07).
    static var eventCount: Int { 0 }
    static var byteCount: Int { 0 }

    /// Writes the events of the current recording to a file (SDK-06). Nil when there are none.
    static func export() -> URL? { nil }
}

/// What the recorder is asked to do with a view and everything in it (SDK-02 and SDK-03).
/// The iOS SDK's own markers are not defined yet: these names are the app's.
nonisolated enum RecordingMarker: String, CaseIterable, Sendable {
    case none = "No marker"
    case mask = "Mask"
    case unmask = "Unmask"
    case block = "Block"
}

extension View {
    /// Puts a marker on the view. It marks nothing until the SDK exists.
    func recordingMarker(_ marker: RecordingMarker) -> some View {
        self
    }
}
