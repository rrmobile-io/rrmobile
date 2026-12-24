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

    /// The events of a recording as an async sequence, next to `record`. Asking for the first element
    /// starts the recording. Leaving the loop, or cancelling the task it runs in, stops it.
    public static func recordedEvents(_ options: RecordOptions = RecordOptions()) -> RecordedEvents {
        RecordedEvents(options: options)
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

/// The events of one recording, in the order `emit` would receive them
/// (specs/platforms/ios.md#events-as-an-async-sequence). No event is dropped because the loop is slow:
/// the events wait in memory until the loop takes them.
public struct RecordedEvents: AsyncSequence, Sendable {
    public typealias Element = RecordedEvent

    /// Starts a recording and returns what stops it, or nil when none was started.
    typealias Start = @MainActor @Sendable (
        _ options: RecordOptions, _ emit: @escaping @Sendable (Event, Bool) -> Void, _ onStop: @escaping @Sendable () -> Void
    ) -> (@Sendable () -> Void)?

    let options: RecordOptions
    var start: Start = { options, emit, onStop in
        let handle = Recorder.shared.start(options: options, emit: emit, onStop: onStop)
        guard handle.token != 0 else { return nil }
        let stop: @Sendable () -> Void = { handle.stop() }
        return stop
    }

    public func makeAsyncIterator() -> Iterator {
        Iterator(options: options, start: start)
    }

    public final class Iterator: AsyncIteratorProtocol {
        private let options: RecordOptions
        private let start: Start
        private let recording = SequenceRecording()
        private var events: AsyncStream<RecordedEvent>.Iterator?
        private var asked = false

        init(options: RecordOptions, start: @escaping Start) {
            self.options = options
            self.start = start
        }

        /// Leaving the loop lets go of the iterator, and that stops the recording.
        deinit {
            recording.stop()
        }

        public func next() async -> RecordedEvent? {
            if !asked {
                asked = true
                guard !Task.isCancelled else { return nil }
                var made: AsyncStream<RecordedEvent>.Continuation?
                let stream = AsyncStream<RecordedEvent>(bufferingPolicy: .unbounded) { made = $0 }
                guard let continuation = made else { return nil }
                let recording = recording
                // Also when the task the loop runs in is cancelled.
                continuation.onTermination = { _ in recording.stop() }
                let options = options
                let start = start
                let stop = await MainActor.run {
                    start(
                        options,
                        { event, isCheckout in continuation.yield(RecordedEvent(event: event, isCheckout: isCheckout)) },
                        { continuation.finish() }
                    )
                }
                // No recording was started, as when one is active already: the error was reported, and the sequence ends.
                if let stop { recording.started(stop) } else { continuation.finish() }
                events = stream.makeAsyncIterator()
            }
            return await events?.next()
        }
    }
}

/// The recording a sequence started, and whether the sequence has ended. From any thread.
final class SequenceRecording: @unchecked Sendable {
    private let lock = NSLock()
    private var stopRecording: (@Sendable () -> Void)?
    private var ended = false

    func started(_ stop: @escaping @Sendable () -> Void) {
        lock.lock()
        let late = ended
        if !late { stopRecording = stop }
        lock.unlock()
        if late { stop() }
    }

    func stop() {
        lock.lock()
        ended = true
        let stop = stopRecording
        stopRecording = nil
        lock.unlock()
        stop?()
    }
}
