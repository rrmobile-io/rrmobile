import XCTest
@testable import RRMobileRecorder

final class PipelineTests: XCTestCase {
    private var events: [(event: Event, isCheckout: Bool)] = []

    private func pipeline(_ change: (inout RecordOptions) -> Void = { _ in }) -> Pipeline {
        var options = RecordOptions()
        options.maskAllInputs = false
        change(&options)
        events = []
        return Pipeline(options: options) { [unowned self] event, isCheckout in events.append((event, isCheckout)) }
    }

    private func screen(text: String = "a", value: String? = nil, focused: Bool = false, scroll: CGFloat? = nil, slider: Double? = nil, checked: Bool? = nil) -> Node {
        let input = box(3, .input, y: 20)
        input.value = value ?? ""
        input.focused = focused
        let scroller = box(4, y: 40, height: 300)
        scroller.scroll = scroll.map { CGPoint(x: 0, y: $0) }
        let knob = box(5, .slider, y: 340)
        knob.number = slider ?? 0
        let toggle = box(6, .switchControl, y: 360)
        toggle.checked = checked ?? false
        return box(1, .root, width: 100, height: 400, [label(2, text), input, scroller, knob, toggle])
    }

    /// One line per event: its type, or for an incremental event its source and what matters of it.
    private var log: [String] {
        events.map { entry in
            let event = entry.event
            guard event.type == 3, case .object(let data) = event.data, case .number(let source)? = data["source"] else {
                return "\(event.type)\(entry.isCheckout ? "c" : "")@\(event.timestamp)"
            }
            var fields = data
            fields["source"] = nil
            let rest = Int(source) == 0 ? "" : " " + JSONValue.object(fields).json()
            return "3/\(Int(source))@\(event.timestamp)\(rest)"
        }
    }

    func testASnapshotIsAMetaEventAndAFullSnapshot() {
        let pipeline = pipeline()
        pipeline.snapshot(screen(), meta: ["href": "home"], timestamp: 1000, isCheckout: false)
        XCTAssertEqual(log, ["4@1000", "2@1000"])
        XCTAssertEqual(events[0].event.data.json(), #"{"href":"home"}"#)
        XCTAssertTrue(events[1].event.data.json().hasPrefix(#"{"initialOffset":{"left":0,"top":0},"node":{"#))
    }

    func testWhatTheAppAddsBeforeTheFirstSnapshotFollowsIt() {
        let pipeline = pipeline()
        pipeline.extra(Event(type: 5, data: ["tag": "early"], timestamp: 900))
        pipeline.update(screen(text: "b"), timestamp: 950)
        pipeline.touch(.touchStart, at: .zero, pointerType: 2, finger: 0, timestamp: 960)
        XCTAssertEqual(log, [])
        pipeline.snapshot(screen(), meta: [:], timestamp: 1000, isCheckout: false)
        pipeline.extra(Event(type: 5, data: ["tag": "late"], timestamp: 1010))
        XCTAssertEqual(log, ["4@1000", "2@1000", "5@1000", "5@1010"])
    }

    func testAChangeBetweenTwoReadingsIsOneUIChange() {
        let pipeline = pipeline()
        pipeline.snapshot(screen(), meta: [:], timestamp: 1000, isCheckout: false)
        pipeline.update(screen(), timestamp: 1100)
        XCTAssertEqual(log.count, 2)
        pipeline.update(screen(text: "b"), timestamp: 1200)
        XCTAssertEqual(log.last, "3/0@1200")
        XCTAssertEqual(events.last?.event.data.json(), #"{"adds":[],"attributes":[],"removes":[],"source":0,"texts":[{"id":2,"value":"b"}]}"#)
    }

    func testAnInputChangeHasBothFieldsAndIsMaskedLikeTheSnapshot() {
        let pipeline = pipeline { $0.maskAllInputs = true }
        pipeline.snapshot(screen(), meta: [:], timestamp: 1000, isCheckout: false)
        pipeline.update(screen(value: "secret", checked: true), timestamp: 1100)
        XCTAssertEqual(log.suffix(2).sorted(), [
            #"3/5@1100 {"id":3,"isChecked":false,"text":"******"}"#,
            #"3/5@1100 {"id":6,"isChecked":true,"text":""}"#,
        ])
    }

    func testFocusAndBlurAreInteractionsWithoutAPosition() {
        let pipeline = pipeline()
        pipeline.snapshot(screen(), meta: [:], timestamp: 1000, isCheckout: false)
        pipeline.update(screen(focused: true), timestamp: 1100)
        pipeline.update(screen(), timestamp: 1200)
        XCTAssertEqual(log.suffix(2), [#"3/2@1100 {"id":3,"type":5}"#, #"3/2@1200 {"id":3,"type":6}"#])
    }

    func testWithInputLastATextIsEmittedJustBeforeItsBlur() {
        let pipeline = pipeline { $0.sampling.input = .last }
        pipeline.snapshot(screen(focused: true), meta: [:], timestamp: 1000, isCheckout: false)
        pipeline.update(screen(value: "a", focused: true), timestamp: 1100)
        pipeline.update(screen(value: "ab", focused: true), timestamp: 1200)
        pipeline.tick(timestamp: 2000)
        XCTAssertEqual(log.count, 2)
        pipeline.update(screen(value: "ab"), timestamp: 2100)
        XCTAssertEqual(log.suffix(2), [#"3/5@2100 {"id":3,"isChecked":false,"text":"ab"}"#, #"3/2@2100 {"id":3,"type":6}"#])
    }

    func testWithInputLastASwitchIsEmittedAtOnceAndASliderWhenItStandsStill() {
        let pipeline = pipeline { $0.sampling.input = .last }
        pipeline.snapshot(screen(), meta: [:], timestamp: 1000, isCheckout: false)
        pipeline.update(screen(slider: 0.2, checked: true), timestamp: 1100)
        XCTAssertEqual(log.suffix(1), [#"3/5@1100 {"id":6,"isChecked":true,"text":""}"#])
        pipeline.update(screen(slider: 0.4, checked: true), timestamp: 1300)
        pipeline.tick(timestamp: 1500)
        XCTAssertEqual(log.count, 3)
        pipeline.tick(timestamp: 1600)
        XCTAssertEqual(log.suffix(1), [#"3/5@1600 {"id":5,"isChecked":false,"text":"0.4"}"#])
    }

    func testScrollPositionsAreSampledAndTheLastOneIsEmitted() {
        let pipeline = pipeline { $0.sampling.scroll = 100 }
        pipeline.snapshot(screen(scroll: 0), meta: [:], timestamp: 1000, isCheckout: false)
        pipeline.update(screen(scroll: 10), timestamp: 1100)
        pipeline.update(screen(scroll: 20), timestamp: 1150)
        pipeline.update(screen(scroll: 30), timestamp: 1180)
        XCTAssertEqual(log.suffix(1), [#"3/3@1100 {"id":4,"x":0,"y":10}"#])
        pipeline.tick(timestamp: 1190)
        XCTAssertEqual(log.count, 3)
        pipeline.tick(timestamp: 1200)
        XCTAssertEqual(log.suffix(1), [#"3/3@1200 {"id":4,"x":0,"y":30}"#])
        pipeline.tick(timestamp: 1400)
        XCTAssertEqual(log.count, 4)
    }

    func testATouchNamesTheWireframeUnderItInTheLastReading() {
        let pipeline = pipeline()
        pipeline.snapshot(screen(), meta: [:], timestamp: 1000, isCheckout: false)
        pipeline.touch(.touchStart, at: CGPoint(x: 10.04, y: 25), pointerType: 2, finger: 0, timestamp: 1100)
        pipeline.touch(.touchEnd, at: CGPoint(x: 10, y: 395), pointerType: 2, finger: 0, timestamp: 1200)
        XCTAssertEqual(log.suffix(2), [
            #"3/2@1100 {"id":3,"pointerId":0,"pointerType":2,"type":7,"x":10,"y":25}"#,
            #"3/2@1200 {"id":1,"pointerId":0,"pointerType":2,"type":9,"x":10,"y":395}"#,
        ])
    }

    func testTouchInteractionsCanBeTurnedOff() {
        var pipeline = pipeline { $0.sampling.touchInteraction = false }
        pipeline.snapshot(screen(), meta: [:], timestamp: 1000, isCheckout: false)
        pipeline.touch(.touchStart, at: .zero, pointerType: 2, finger: 0, timestamp: 1100)
        pipeline.update(screen(focused: true), timestamp: 1200)
        XCTAssertEqual(log.count, 2)

        pipeline = self.pipeline { $0.sampling.touchInteractions = [.touchEnd: false, .focus: false] }
        pipeline.snapshot(screen(), meta: [:], timestamp: 1000, isCheckout: false)
        pipeline.touch(.touchStart, at: .zero, pointerType: 2, finger: 0, timestamp: 1100)
        pipeline.touch(.touchEnd, at: .zero, pointerType: 2, finger: 0, timestamp: 1150)
        pipeline.update(screen(focused: true), timestamp: 1200)
        pipeline.update(screen(), timestamp: 1300)
        XCTAssertEqual(log.dropFirst(2).map { $0.prefix(8) }, ["3/2@1100", "3/2@1300"])
    }

    func testTouchMovesCarryTheirTimeBeforeTheEvent() {
        let pipeline = pipeline()
        pipeline.snapshot(screen(), meta: [:], timestamp: 1000, isCheckout: false)
        pipeline.moves([
            TouchPosition(point: CGPoint(x: 10, y: 25), at: 1100, finger: 0),
            TouchPosition(point: CGPoint(x: 10, y: 345), at: 1150, finger: 1),
            TouchPosition(point: CGPoint(x: 10, y: 5), at: 1200, finger: 0),
        ], timestamp: 1200)
        XCTAssertEqual(log.suffix(1), [
            #"3/6@1200 {"positions":[{"id":3,"timeOffset":-100,"x":10,"y":25},{"id":5,"pointerId":1,"timeOffset":-50,"x":10,"y":345},{"id":2,"timeOffset":0,"x":10,"y":5}]}"#,
        ])
    }

    func testAResizeIsFollowedByTheCheckout() {
        let pipeline = pipeline()
        pipeline.snapshot(screen(), meta: [:], timestamp: 1000, isCheckout: false)
        pipeline.resize(CGSize(width: 874, height: 402), timestamp: 1100)
        pipeline.snapshot(screen(), meta: [:], timestamp: 1100, isCheckout: true)
        XCTAssertEqual(log.suffix(3), [#"3/4@1100 {"height":402,"width":874}"#, "4c@1100", "2c@1100"])
    }

    func testCheckoutEveryNthCountsIncrementalEventsOnly() {
        let pipeline = pipeline { $0.checkoutEveryNth = 3 }
        pipeline.snapshot(screen(), meta: ["href": "home"], timestamp: 1000, isCheckout: false)
        pipeline.extra(Event(type: 5, data: ["tag": "x"], timestamp: 1010))
        pipeline.extra(Event(type: 5, data: ["tag": "y"], timestamp: 1020))
        pipeline.touch(.touchStart, at: .zero, pointerType: 2, finger: 0, timestamp: 1100)
        pipeline.touch(.touchEnd, at: .zero, pointerType: 2, finger: 0, timestamp: 1200)
        XCTAssertEqual(log.count, 6)
        // One reading gives two events. The checkout comes after both, and holds what they say.
        pipeline.update(screen(text: "b", value: "typed"), timestamp: 1300)
        XCTAssertEqual(log.suffix(4).map { String($0.prefix(8)) }, ["3/0@1300", "3/5@1300", "4c@1300", "2c@1300"])
        XCTAssertEqual(events[events.count - 2].event.data.json(), #"{"href":"home"}"#)
        XCTAssertTrue(events.last?.event.data.json().contains(#""value":"typed""#) == true)
        pipeline.touch(.touchStart, at: .zero, pointerType: 2, finger: 0, timestamp: 1400)
        XCTAssertEqual(log.count, 11)
    }

    func testCheckoutEveryNmsNeedsAnIncrementalEventAfterTheTime() {
        let pipeline = pipeline { $0.checkoutEveryNms = 1000 }
        pipeline.snapshot(screen(), meta: [:], timestamp: 1000, isCheckout: false)
        pipeline.touch(.touchStart, at: .zero, pointerType: 2, finger: 0, timestamp: 2000)
        pipeline.tick(timestamp: 5000)
        XCTAssertEqual(log.count, 3)
        pipeline.touch(.touchEnd, at: .zero, pointerType: 2, finger: 0, timestamp: 5001)
        XCTAssertEqual(log.suffix(3).map { String($0.prefix(8)) }, ["3/2@5001", "4c@5001", "2c@5001"])
        pipeline.touch(.touchStart, at: .zero, pointerType: 2, finger: 0, timestamp: 5900)
        XCTAssertEqual(log.count, 7)
    }

    func testOptionsThatCannotBeAreReplacedAndNamed() {
        var options = RecordOptions()
        options.checkoutEveryNth = 0
        options.checkoutEveryNms = -5
        options.sampling.mutation = -1
        options.sampling.touchMove = -1
        options.sampling.scroll = 0
        let (valid, invalid) = Recorder.valid(options)
        XCTAssertNil(valid.checkoutEveryNth)
        XCTAssertNil(valid.checkoutEveryNms)
        XCTAssertEqual(valid.sampling.mutation, 100)
        XCTAssertEqual(valid.sampling.touchMove, 50)
        XCTAssertEqual(valid.sampling.scroll, 0)
        XCTAssertEqual(invalid, ["checkoutEveryNth is 0", "checkoutEveryNms is -5", "sampling.touchMove is -1", "sampling.mutation is -1"])
        XCTAssertTrue(Recorder.valid(RecordOptions()).invalid.isEmpty)
    }
}

final class TouchRecorderTests: XCTestCase {
    private var log: [String] = []
    private var clock: Int64 = 1000
    private let first = ObjectIdentifier(NSObject.self)
    private let second = ObjectIdentifier(NSString.self)
    private let third = ObjectIdentifier(NSNumber.self)

    private func recorder(_ change: (inout Sampling) -> Void = { _ in }) -> TouchRecorder {
        var sampling = Sampling()
        change(&sampling)
        log = []
        clock = 1000
        return TouchRecorder(
            sampling: sampling,
            output: TouchRecorder.Output(
                touch: { [unowned self] interaction, point, pointerType, finger, timestamp in
                    log.append("\(interaction.rawValue) \(Int(point.x)),\(Int(point.y)) type \(pointerType) finger \(finger) @\(timestamp)")
                },
                moves: { [unowned self] positions, timestamp in
                    log.append("moves @\(timestamp): " + positions.map { "\(Int($0.point.x)),\(Int($0.point.y)) f\($0.finger) @\($0.at)" }.joined(separator: "; "))
                },
                activity: {}
            ),
            now: { [unowned self] in clock }
        )
    }

    private func send(_ recorder: TouchRecorder, _ touch: ObjectIdentifier, _ phase: TouchObserver.Phase, x: CGFloat = 0, y: CGFloat = 0, at time: Int64, type: Int = TouchRecorder.finger) {
        clock = time
        recorder.handle([(touch, CGPoint(x: x, y: y), type, .zero)], phase)
    }

    func testATapIsAStartAndAnEnd() {
        let recorder = recorder()
        send(recorder, first, .began, x: 10, y: 20, at: 1000)
        send(recorder, first, .ended, x: 10, y: 20, at: 1080)
        XCTAssertEqual(log, ["TouchStart 10,20 type 2 finger 0 @1000", "TouchEnd 10,20 type 2 finger 0 @1080"])
    }

    func testEachFingerTakesTheLowestFreeNumber() {
        let recorder = recorder()
        send(recorder, first, .began, at: 1000)
        send(recorder, second, .began, at: 1010)
        send(recorder, first, .ended, at: 1020)
        send(recorder, third, .began, at: 1030)
        send(recorder, second, .cancelled, at: 1040)
        send(recorder, third, .ended, at: 1050)
        send(recorder, first, .began, at: 1060)
        XCTAssertEqual(log.map { $0.split(separator: " ").enumerated().filter { [0, 5].contains($0.offset) }.map { String($0.element) }.joined(separator: " ") }, [
            "TouchStart 0", "TouchStart 1", "TouchEnd 0", "TouchStart 0", "TouchCancel 1", "TouchEnd 0", "TouchStart 0",
        ])
    }

    func testMovesAreSampledAndComeBeforeTheEnd() {
        let recorder = recorder { $0.touchMove = 50 }
        send(recorder, first, .began, x: 0, y: 0, at: 1000)
        send(recorder, first, .moved, x: 0, y: 10, at: 1010)
        send(recorder, first, .moved, x: 0, y: 20, at: 1030)
        send(recorder, first, .moved, x: 0, y: 30, at: 1060)
        send(recorder, first, .moved, x: 0, y: 40, at: 1100)
        send(recorder, first, .moved, x: 0, y: 50, at: 1115)
        send(recorder, first, .ended, x: 0, y: 50, at: 1120)
        XCTAssertEqual(log, [
            "TouchStart 0,0 type 2 finger 0 @1000",
            "moves @1120: 0,10 f0 @1010; 0,30 f0 @1060; 0,50 f0 @1115",
            "TouchEnd 0,50 type 2 finger 0 @1120",
        ])
    }

    func testCollectedMovesAreEmittedAfterTheCallbackTime() {
        let recorder = recorder { $0.touchMoveCallback = 500 }
        send(recorder, first, .began, at: 1000)
        send(recorder, first, .moved, x: 5, at: 1100)
        send(recorder, first, .moved, x: 9, at: 1300)
        clock = 1500
        recorder.tick()
        XCTAssertEqual(log.count, 1)
        XCTAssertTrue(recorder.isCollecting)
        clock = 1600
        recorder.tick()
        XCTAssertEqual(log.last, "moves @1600: 5,0 f0 @1100; 9,0 f0 @1300")
        XCTAssertFalse(recorder.isCollecting)
    }

    func testNoMovementIsRecordedWhenTouchMoveIsOff() {
        let recorder = recorder { $0.touchMove = nil }
        send(recorder, first, .began, at: 1000)
        send(recorder, first, .moved, x: 5, at: 1100)
        send(recorder, first, .ended, x: 5, at: 1200)
        XCTAssertEqual(log.count, 2)
    }

    func testAPencilAndAMouseSayWhatTheyAre() {
        let recorder = recorder()
        send(recorder, first, .began, at: 1000, type: TouchRecorder.pen)
        send(recorder, second, .began, at: 1000, type: TouchRecorder.mouse)
        XCTAssertEqual(log.map { String($0.split(separator: " ")[3]) }, ["1", "0"])
    }

    @MainActor
    func testTheObserverTakesNoTouchFromTheApp() {
        let observer = TouchObserver()
        XCTAssertFalse(observer.cancelsTouchesInView)
        XCTAssertFalse(observer.delaysTouchesBegan)
        XCTAssertFalse(observer.delaysTouchesEnded)
        let other = UITapGestureRecognizer()
        XCTAssertFalse(observer.canPrevent(other))
        XCTAssertFalse(observer.canBePrevented(by: other))
        XCTAssertTrue(observer.gestureRecognizer(observer, shouldRecognizeSimultaneouslyWith: other))
        XCTAssertEqual(observer.state, .possible)
    }

    @MainActor
    func testObserversArePutOnWindowsAndTakenOffAgain() {
        let recorder = recorder()
        let one = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        let two = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        func observers(_ window: UIWindow) -> Int { (window.gestureRecognizers ?? []).filter { $0 is TouchObserver }.count }
        recorder.attach(to: [one, two], key: one)
        recorder.attach(to: [one, two], key: one)
        XCTAssertEqual([observers(one), observers(two)], [1, 1])
        recorder.attach(to: [two], key: two)
        XCTAssertEqual([observers(one), observers(two)], [0, 1])
        recorder.detachAll()
        XCTAssertEqual([observers(one), observers(two)], [0, 0])
    }
}

final class WatcherTests: XCTestCase {
    @MainActor
    func testTheWatcherTicksWhileSomethingIsFoundAndThenGoesQuiet() {
        var ticks = 0
        let watcher = Watcher(interval: 0.02) {
            ticks += 1
            return ticks < 3
        }
        watcher.start()
        // The main thread has nothing to do but the watcher's own timer, so the ticks end by themselves.
        let end = Date().addingTimeInterval(2.5)
        while Date() < end { RunLoop.main.run(mode: .default, before: end) }
        let settled = ticks
        XCTAssertGreaterThanOrEqual(settled, 3)
        watcher.stop()
        let later = Date().addingTimeInterval(0.2)
        while Date() < later { RunLoop.main.run(mode: .default, before: later) }
        XCTAssertEqual(ticks, settled)
    }
}
