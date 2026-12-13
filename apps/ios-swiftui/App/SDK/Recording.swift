import Foundation

/// The only file that talks to the recorder.
///
/// There is no iOS SDK yet (`sdks/ios` is not started), so every call here does nothing and
/// the SDK panel says so. When the SDK exists, this file starts it and passes these calls on;
/// no other file should need to change.
nonisolated enum Recording {
    /// False until an iOS SDK is linked into the app.
    static let available = false

    static let statusText = "Not recording. The iOS SDK is not built yet."

    /// The name of the screen now on top, such as "catalog/TXT" or "shop/login".
    static func setScreenName(_ name: String) {}

    /// A custom event with a name and a few values.
    static func addCustomEvent(_ tag: String, payload: [String: any Sendable] = [:]) {}

    /// The custom event the SDK panel sends (SDK-04).
    static func sendDemoEvent() {
        addCustomEvent("demo-event", payload: ["source": "sdk-panel"])
    }
}
