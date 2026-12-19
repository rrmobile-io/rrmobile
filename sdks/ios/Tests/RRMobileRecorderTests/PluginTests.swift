import XCTest
@testable import RRMobileRecorder

/// Record plugins (specs/api/plugins.md) and the events as an async sequence
/// (specs/platforms/ios.md#events-as-an-async-sequence).
final class PluginTests: XCTestCase {
    private struct Failed: Error, Equatable {}

    private func root() -> Node {
        Node(id: 1, type: .root, frame: CGRect(x: 0, y: 0, width: 100, height: 100))
    }

    // MARK: Event processors

    func testEveryEventPassesEachEventProcessorInTheOrderGiven() {
        let errors = Notes()
        var options = RecordOptions(errorHandler: { errors.add("\($0)") })
        options.plugins = [
            RecordPlugin(name: "test/first@1", eventProcessor: { event in
                Event(type: event.type, data: ["first": event.data], timestamp: event.timestamp)
            }),
            RecordPlugin(name: "test/no-processor@1"),
            RecordPlugin(name: "test/failing@1", eventProcessor: { event in
                if event.type == 8 { throw Failed() }
                return event
            }),
            RecordPlugin(name: "test/second@1", eventProcessor: { event in
                Event(type: event.type, data: ["second": event.data], timestamp: event.timestamp)
            }),
        ]
        var events: [(event: Event, isCheckout: Bool)] = []
        let pipeline = Pipeline(options: options) { event, isCheckout in events.append((event, isCheckout)) }
        pipeline.snapshot(root(), meta: ["href": "home"], timestamp: 1000, isCheckout: false)
        pipeline.extra(Event(type: 5, data: ["tag": "t"], timestamp: 1010))
        pipeline.extra(Event(type: 8, data: ["type": "caption"], timestamp: 1020))
        pipeline.resize(CGSize(width: 50, height: 60), timestamp: 1030)

        XCTAssertEqual(events.map(\.event.type), [4, 2, 5, 8, 3])
        XCTAssertEqual(events.map(\.event.timestamp), [1000, 1000, 1010, 1020, 1030])
        XCTAssertEqual(events[0].event.data.json(), #"{"second":{"first":{"href":"home"}}}"#)
        XCTAssertEqual(events[2].event.data.json(), #"{"second":{"first":{"tag":"t"}}}"#)
        // The processor that failed is skipped for that event, and the others still see it.
        XCTAssertEqual(events[3].event.data.json(), #"{"second":{"first":{"type":"caption"}}}"#)
        XCTAssertEqual(events[4].event.data.json(), #"{"second":{"first":{"height":60,"source":4,"width":50}}}"#)
        XCTAssertEqual(errors.all, ["Failed()"])
    }

    func testAnEventProcessorSeesOnlyWhatIsMasked() {
        let seen = Notes()
        var options = RecordOptions()
        options.plugins = [RecordPlugin(name: "test/reader@1", eventProcessor: { event in
            seen.add(event.data.json())
            return event
        })]
        let pipeline = Pipeline(options: options) { _, _ in }
        let input = Node(id: 2, type: .input, frame: CGRect(x: 0, y: 0, width: 100, height: 20))
        input.value = "4111 secret"
        let screen = root()
        screen.children = [input]
        pipeline.snapshot(screen, meta: [:], timestamp: 1000, isCheckout: false)
        XCTAssertFalse(seen.all.joined().contains("secret"))
        XCTAssertTrue(seen.all.joined().contains("***********"))
    }

    // MARK: Observers

    @MainActor
    func testAnObserverIsCalledOnceAndStoppedWithTheRecording() {
        let notes = Notes()
        let errors = Notes()
        let observed = expectation(description: "the observers were called")
        let stopped = expectation(description: "the observer was stopped")
        let reported = expectation(description: "both errors were reported")
        reported.expectedFulfillmentCount = 2
        let plugin = RecordPlugin(name: "test/counter@1", options: ["step": 2], observer: { callback, context, options in
            notes.add("observer main:\(Thread.isMainThread) app:\(context === UIApplication.shared) options:\(String(describing: options as? [String: Int]))")
            callback(["count": 1])
            return {
                notes.add("stop")
                stopped.fulfill()
            }
        })
        let failing = RecordPlugin(name: "test/failing@1", observer: { _, _, _ in throw Failed() })
        let reserved = RecordPlugin(name: "rrmobile/mine@1", observer: { _, _, _ in
            notes.add("a reserved name was observed")
            return {}
        })
        let last = RecordPlugin(name: "test/last@1", observer: { _, _, _ in
            notes.add("last")
            observed.fulfill()
            return {}
        })
        let options = RecordOptions(plugins: [plugin, failing, reserved, last], errorHandler: { error in
            errors.add("\(error)")
            reported.fulfill()
        })
        let stop = RRMobile.record(options) { _, _ in }
        wait(for: [observed, reported], timeout: 5)
        XCTAssertEqual(notes.all, ["observer main:false app:true options:Optional([\"step\": 2])", "last"])
        XCTAssertEqual(errors.all.sorted(), ["Failed()", "rrmobile: plugin names that start with rrmobile/ are reserved: rrmobile/mine@1"])
        stop()
        wait(for: [stopped], timeout: 5)
        stop()
        XCTAssertEqual(notes.all.filter { $0 == "stop" }.count, 1)
    }

    // MARK: The async sequence

    private func event(_ number: Int) -> Event {
        Event(type: 5, data: ["tag": .string("n\(number)")], timestamp: Int64(number))
    }

    func testTheSequenceGivesEveryEventInOrderHoweverSlowTheLoopIs() async {
        let notes = Notes()
        var sequence = RRMobile.recordedEvents()
        sequence.start = { _, emit, onStop in
            notes.add("start main:\(Thread.isMainThread)")
            // All of them at once, long before the loop asks for the second one, then the recording stops by itself.
            for number in 1...500 { emit(Event(type: 5, data: ["tag": .string("n\(number)")], timestamp: Int64(number)), number == 2) }
            onStop()
            return { notes.add("stop") }
        }
        XCTAssertEqual(notes.all, [], "nothing starts before the first element is asked for")
        var received: [RecordedEvent] = []
        for await recorded in sequence {
            if received.count < 3 { try? await Task.sleep(nanoseconds: 20_000_000) }
            received.append(recorded)
        }
        XCTAssertEqual(received.map(\.event.timestamp), Array(1...500).map(Int64.init))
        XCTAssertEqual(received.filter(\.isCheckout).map(\.event.timestamp), [2])
        XCTAssertEqual(received.first?.event, event(1))
        XCTAssertEqual(notes.all, ["start main:true", "stop"])
    }

    func testLeavingTheLoopStopsTheRecording() async {
        let notes = Notes()
        var sequence = RRMobile.recordedEvents()
        sequence.start = { _, emit, _ in
            notes.add("start")
            for number in 1...5 { emit(Event(type: 5, data: .null, timestamp: Int64(number)), false) }
            return { notes.add("stop") }
        }
        for await recorded in sequence where recorded.event.timestamp == 2 { break }
        XCTAssertEqual(notes.all, ["start", "stop"])
    }

    func testCancellingTheTaskStopsTheRecording() async {
        let notes = Notes()
        let started = expectation(description: "the recording started")
        var sequence = RRMobile.recordedEvents()
        sequence.start = { _, _, _ in
            notes.add("start")
            started.fulfill()
            return { notes.add("stop") }
        }
        let loop = Task { [sequence] in
            var count = 0
            for await _ in sequence { count += 1 }
            return count
        }
        await fulfillment(of: [started], timeout: 5)
        loop.cancel()
        let count = await loop.value
        XCTAssertEqual(count, 0)
        XCTAssertEqual(notes.all, ["start", "stop"])
    }

    func testASequenceStartedWhileARecordingIsActiveReportsItAndEndsAtOnce() async {
        let errors = Notes()
        let stop = await MainActor.run { RRMobile.record { _, _ in } }
        var count = 0
        for await _ in RRMobile.recordedEvents(RecordOptions(errorHandler: { errors.add("\($0)") })) { count += 1 }
        XCTAssertEqual(count, 0)
        XCTAssertEqual(errors.all, ["rrmobile: a recording is already active"])
        stop()

        // The sequence's own recording is the one recording of the process, until the loop is left.
        let second = Notes()
        let loop = Task {
            for await _ in RRMobile.recordedEvents() {}
        }
        var active = false
        for _ in 0..<100 where !active {
            try? await Task.sleep(nanoseconds: 20_000_000)
            let probe = await MainActor.run { RRMobile.record(RecordOptions(errorHandler: { second.add("\($0)") })) { _, _ in } }
            if second.all.isEmpty { probe.stop() } else { active = true }
        }
        XCTAssertTrue(active, "the sequence started a recording")
        loop.cancel()
        await loop.value
        let after = Notes()
        let third = await MainActor.run { RRMobile.record(RecordOptions(errorHandler: { after.add("\($0)") })) { _, _ in } }
        XCTAssertEqual(after.all, [], "cancelling the task stopped the sequence's recording")
        third.stop()
    }

    // MARK: The labelled initializers

    func testTheOptionsCanBeWrittenWithLabels() {
        // As the iOS page writes it (specs/platforms/ios.md#recording).
        let paymentPattern = try! NSRegularExpression(pattern: "^payment_")
        let written = RecordOptions(
            checkoutEveryNms: 5 * 60_000,
            sampling: Sampling(scroll: 150, input: .last),
            maskTextSelector: ["account_number", .regex(paymentPattern)],
            errorHandler: { error in print("\(error)") }
        )
        XCTAssertEqual(written.checkoutEveryNms, 300_000)
        XCTAssertEqual(written.maskTextSelector.count, 2)
        XCTAssertNotNil(written.errorHandler)

        let options = RecordOptions(
            checkoutEveryNth: 200,
            sampling: Sampling(scroll: 150, input: .last),
            maskAllInputs: false,
            maskTextSelector: ["account_number"],
            includePii: true
        )
        XCTAssertEqual(options.checkoutEveryNth, 200)
        XCTAssertEqual(options.sampling.scroll, 150)
        XCTAssertEqual(options.sampling.input, .last)
        XCTAssertEqual(options.sampling.mutation, 100)
        XCTAssertFalse(options.maskAllInputs)
        XCTAssertEqual(options.maskTextSelector.count, 1)
        XCTAssertTrue(options.includePii)
        // Everything that is not named keeps its default.
        let defaults = RecordOptions()
        XCTAssertEqual(options.inlineIconSize, defaults.inlineIconSize)
        XCTAssertEqual(options.maskTextKeywords, defaults.maskTextKeywords)
        XCTAssertNil(options.checkoutEveryNms)
        XCTAssertTrue(defaults.maskAllInputs)
        XCTAssertTrue(defaults.plugins.isEmpty)
        XCTAssertNil(defaults.transformImageUrlFn)
    }
}

/// What a function of the recorder's was called with, from any thread.
private final class Notes: @unchecked Sendable {
    private let lock = NSLock()
    private var items: [String] = []

    func add(_ item: String) {
        lock.lock()
        items.append(item)
        lock.unlock()
    }

    var all: [String] {
        lock.lock()
        defer { lock.unlock() }
        return items
    }
}
