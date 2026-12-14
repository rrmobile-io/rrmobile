import Foundation
import SwiftUI

/// The recorder (specs/api/recorder.md, specs/platforms/ios.md).
public enum RRMobile {
    /// The version of this SDK, as the meta event carries it.
    public static let version = "0.1.0"

    /// Starts a recording and returns the way to stop it. `emit` receives every event, one at a time and in order.
    @MainActor
    @discardableResult
    public static func record(
        _ options: RecordOptions = RecordOptions(),
        emit: @escaping @Sendable (Event, Bool) -> Void
    ) -> StopHandle {
        Recorder.shared.start(options: options, emit: emit)
    }

    /// Names the current screen. A new name makes the recorder emit a meta event and a full snapshot.
    public static func setScreenName(_ name: String) {
        Recorder.shared.setScreenName(name)
    }

    /// Adds a custom event. Does nothing while no recording is active.
    public static func addCustomEvent(_ tag: String, payload: JSONValue = .null) {
        Recorder.shared.add(type: 5, data: ["tag": .string(tag), "payload": payload])
    }

    /// Adds a caption or a timeline marker. Does nothing while no recording is active.
    public static func addAnnotation(_ annotation: Annotation) {
        switch annotation {
        case .caption(let text):
            var data: [String: JSONValue] = ["type": "caption"]
            if let text, !text.isEmpty { data["text"] = .string(text) }
            Recorder.shared.add(type: 8, data: .object(data))
        case .timelineMarker(let text):
            guard !text.isEmpty else { return }
            Recorder.shared.add(type: 8, data: ["type": "timelineMarker", "text": .string(text)])
        }
    }

    /// Emits a meta event and a full snapshot now. Does nothing while no recording is active.
    public static func takeFullSnapshot(isCheckout: Bool = false) {
        Recorder.shared.requestSnapshot(isCheckout: isCheckout)
    }
}

extension View {
    /// Names the screen each time this view appears (specs/platforms/ios.md#screen-names).
    public func rrScreenName(_ name: String) -> some View {
        onAppear { RRMobile.setScreenName(name) }
    }
}
