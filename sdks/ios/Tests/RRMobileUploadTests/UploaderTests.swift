import RRMobileRecord
import XCTest

@testable import RRMobileUpload

/// An uploader with a made-up recorder, network and clock behind it.
@MainActor
private final class Rig {
  let recorder = FakeRecorder()
  let network = FakeNetwork()
  let scheduler = ManualScheduler()
  let clock = Box<Int64>(1_765_432_100_000)
  let logs = Box<[String]>([])
  let errors = Box<[String]>([])
  let emitted = Box<[(event: Event, isCheckout: Bool, sequenceId: Int64?)]>([])
  var personalReads = 0
  var backgroundBegins = 0
  var backgroundEnds = 0
  let uploader: Uploader

  init(timing: Timing = Timing()) {
    var timing = timing
    timing.reconnectFirst = 1_000
    let clock = clock
    let logs = logs
    recorder.clock = { clock.value }
    uploader = Uploader(
      recorder: recorder, network: network, scheduler: scheduler, timing: timing,
      now: { clock.value }, log: { logs.value.append($0) }
    )
  }

  func options(
    serverUrl: String = "https://host.example/recordings/{recordingId}/events/ws",
    meta: [String: MetaValue] = [:],
    sessionTimeout: Int = 30 * 60 * 1000, maxQueueBytes: Int = 10_000_000, includePii: Bool = false
  ) -> UploadOptions {
    var record = RecordOptions()
    record.includePii = includePii
    let errors = errors
    record.errorHandler = { errors.value.append("\($0)") }
    let emitted = emitted
    return UploadOptions(
      serverUrl: serverUrl, publicApiKey: "public-key", meta: meta, sessionTimeout: sessionTimeout,
      maxQueueBytes: maxQueueBytes, record: record,
      emit: { event, isCheckout, sequenceId in emitted.value.append((event, isCheckout, sequenceId))
      }
    )
  }

  func start(_ options: UploadOptions? = nil) {
    uploader.start(
      options ?? self.options(),
      platform: Platform(
        appId: "com.example.app",
        language: { "en-US" },
        personal: { [unowned self] in
          personalReads += 1
          return [
            "visitor": "6f1c2a52-0d5e-4e83-9a0b-1c2d3e4f5a6b", "timezone": "Europe/Berlin",
            "screenWidth": 390, "screenHeight": 844, "devicePixelRatio": 3,
          ]
        },
        beginBackgroundWork: { [unowned self] in
          backgroundBegins += 1
          return { [unowned self] in backgroundEnds += 1 }
        }
      ))
  }

  var now: Int64 { clock.value }
  var socket: FakeSocket { network.sockets[network.sockets.count - 1] }

  /// Opens the newest socket, as a backend that accepts it does.
  func openSocket() {
    socket.events.opened()
  }

  /// The tags and numbers of what a socket or a request carried, such as `recording-meta`, `4:0`, `2:1`.
  func summary(_ lines: [String]) -> [String] {
    lines.map { line in
      let event = parsed(line)
      let name = tag(line) ?? "\(event["type"] as? Int ?? -1)"
      return sequenceId(line).map { "\(name):\($0)" } ?? name
    }
  }
}

@MainActor
final class UploaderTests: XCTestCase {
  func testNothingIsOpenedBeforeTheRecorderEmits() {
    let rig = Rig()
    rig.start()
    rig.scheduler.advance(60_000)
    XCTAssertEqual(rig.recorder.starts, 1)
    XCTAssertTrue(rig.network.sockets.isEmpty)
    XCTAssertTrue(rig.network.posts.isEmpty)
  }

  func testWithoutAWebSocketEventsGoByPost() throws {
    let rig = Rig()
    rig.start()
    rig.recorder.emitSnapshot(at: rig.now)
    XCTAssertEqual(rig.network.sockets.count, 1)

    rig.scheduler.advance(4_999)
    XCTAssertTrue(rig.network.posts.isEmpty)
    rig.scheduler.advance(1)
    let post = try XCTUnwrap(rig.network.posts.first)
    let id = rig.uploader.getRecordingId()
    XCTAssertEqual(post.url.absoluteString, "https://host.example/recordings/\(id)/events")
    XCTAssertEqual(post.publicApiKey, "public-key")
    XCTAssertEqual(post.timeout, 30)
    XCTAssertEqual(rig.summary(post.lines), ["recording-meta", "4:0", "2:1"])
    XCTAssertFalse(post.body.hasSuffix("\n"))

    rig.network.answer(204)
    rig.scheduler.advance(60_000)
    XCTAssertEqual(rig.network.posts.count, 1)

    rig.recorder.emitChange(at: rig.now)
    rig.scheduler.advance(5_000)
    XCTAssertEqual(rig.summary(rig.network.posts[1].lines), ["3:2"])
  }

  func testEventsStreamOverTheWebSocket() {
    let rig = Rig()
    rig.start()
    rig.recorder.emitSnapshot(at: rig.now)
    let id = rig.uploader.getRecordingId()
    XCTAssertEqual(
      rig.socket.url.absoluteString,
      "wss://host.example/recordings/\(id)/events/ws?token=public-key")
    XCTAssertTrue(rig.socket.sent.isEmpty)

    rig.openSocket()
    XCTAssertEqual(rig.summary(rig.socket.sent), ["recording-meta", "4:0", "2:1"])
    rig.recorder.emitChange(at: rig.now)
    XCTAssertEqual(rig.summary(rig.socket.sent), ["recording-meta", "4:0", "2:1", "3:2"])

    rig.scheduler.advance(60_000)
    XCTAssertTrue(rig.network.posts.isEmpty)
    XCTAssertEqual(rig.network.sockets.count, 1)
  }

  func testAnEventIsTheRecordersJsonWithItsNumber() {
    let rig = Rig()
    rig.start()
    rig.recorder.emitSnapshot(at: 1_765_432_100_123)
    rig.openSocket()
    XCTAssertEqual(
      rig.socket.sent[2],
      #"{"type":2,"data":{"wireframes":[]},"timestamp":1765432100123,"sequenceId":1}"#)
  }

  func testASocketTheBackendRefusesIsLeftForPost() {
    let rig = Rig()
    rig.start()
    rig.recorder.emitSnapshot(at: rig.now)
    rig.openSocket()
    rig.socket.events.message("not json")
    rig.socket.events.message(#"{"type":"ack"}"#)
    rig.socket.events.message(#"{"type":"upstream-result","ok":true}"#)
    rig.recorder.emitChange(at: rig.now)
    XCTAssertEqual(rig.socket.sent.count, 4)

    rig.socket.events.message(#"{"type":"upstream-result","ok":false}"#)
    rig.recorder.emitChange(at: rig.now)
    XCTAssertEqual(rig.socket.sent.count, 4)
    rig.scheduler.advance(5_000)
    XCTAssertEqual(rig.summary(rig.network.posts[0].lines), ["3:3"])
    XCTAssertEqual(rig.logs.value.count, 1)
  }

  func testAnErrorMessageStopsTheSocketToo() {
    let rig = Rig()
    rig.start()
    rig.recorder.emitSnapshot(at: rig.now)
    rig.openSocket()
    rig.socket.events.message(#"{"type":"error","message":"no such key"}"#)
    rig.recorder.emitChange(at: rig.now)
    rig.scheduler.advance(5_000)
    XCTAssertEqual(rig.summary(rig.network.posts[0].lines), ["3:2"])
  }

  func testASocketThatTakesNoMoreLeavesEventsForPost() {
    let rig = Rig()
    rig.start()
    rig.recorder.emitSnapshot(at: rig.now)
    rig.openSocket()
    rig.socket.full = true
    rig.recorder.emitChange(at: rig.now)
    rig.scheduler.advance(5_000)
    XCTAssertEqual(rig.summary(rig.network.posts[0].lines), ["3:2"])
  }

  func testASocketThatClosesIsOpenedAgain() {
    let rig = Rig()
    rig.start()
    rig.recorder.emitSnapshot(at: rig.now)
    rig.openSocket()

    // The wait doubles with each failure, up to 64 times the first.
    for wait in [1_000, 2_000, 4_000, 8_000, 16_000, 32_000, 64_000, 64_000] {
      let before = rig.network.sockets.count
      rig.socket.events.lost()
      rig.scheduler.advance(wait - 1)
      XCTAssertEqual(rig.network.sockets.count, before, "before \(wait)")
      rig.scheduler.advance(1)
      XCTAssertEqual(rig.network.sockets.count, before + 1, "after \(wait)")
    }

    // A socket that opened sets the wait back.
    rig.openSocket()
    let before = rig.network.sockets.count
    rig.socket.events.lost()
    rig.scheduler.advance(1_000)
    XCTAssertEqual(rig.network.sockets.count, before + 1)
  }

  func testWhatWaitedForALostSocketGoesByPost() {
    let rig = Rig()
    rig.start()
    rig.recorder.emitSnapshot(at: rig.now)
    rig.socket.events.lost()
    rig.scheduler.advance(1_000)
    XCTAssertEqual(rig.network.sockets.count, 2)
    rig.scheduler.advance(4_000)
    XCTAssertEqual(rig.summary(rig.network.posts[0].lines), ["recording-meta", "4:0", "2:1"])
  }

  func testAFailedPostIsSentAgain() {
    let rig = Rig()
    rig.start()
    rig.recorder.emitSnapshot(at: rig.now)
    rig.scheduler.advance(5_000)
    let first = rig.network.posts[0].body

    // The wait doubles after each failure, up to 60 seconds.
    var failures = 0
    for wait in [10_000, 20_000, 40_000, 60_000, 60_000] {
      if failures % 2 == 0 { rig.network.fail() } else { rig.network.answer(500) }
      failures += 1
      rig.scheduler.advance(wait - 1)
      XCTAssertEqual(rig.network.posts.count, failures, "before \(wait)")
      rig.scheduler.advance(1)
      XCTAssertEqual(rig.network.posts.count, failures + 1, "after \(wait)")
      XCTAssertEqual(rig.network.posts[failures].body, first)
    }
    XCTAssertEqual(rig.logs.value.count, 5)
    XCTAssertTrue(rig.errors.value.isEmpty, "a request that fails is not an error for the app")

    // A request that succeeds sets the wait back to 5 seconds.
    rig.network.answer(200)
    rig.recorder.emitChange(at: rig.now)
    rig.scheduler.advance(5_000)
    XCTAssertEqual(rig.summary(rig.network.posts[failures + 1].lines), ["3:2"])
  }

  func testEventsThatArriveDuringARequestKeepTheirOrder() {
    let rig = Rig()
    rig.start()
    rig.recorder.emitSnapshot(at: rig.now)
    rig.scheduler.advance(5_000)
    rig.recorder.emitChange(at: rig.now)
    rig.network.fail()
    rig.scheduler.advance(10_000)
    XCTAssertEqual(
      rig.summary(rig.network.posts[1].lines), ["recording-meta", "4:0", "2:1", "3:2"])
  }

  func testOneRequestCarriesALimitedNumberOfBytes() {
    let rig = Rig()
    rig.start()
    rig.recorder.emitSnapshot(at: rig.now)
    let text = String(repeating: "x", count: 10_000)
    for _ in 0..<20 { rig.recorder.emitChange(at: rig.now, text: text) }
    // One event that is larger than a request may be goes in a request of its own.
    rig.recorder.emitChange(at: rig.now, text: String(repeating: "y", count: 70_000))
    rig.recorder.emitChange(at: rig.now)

    rig.scheduler.advance(5_000)
    var numbers: [Int] = []
    var requests = 0
    while !rig.network.pending.isEmpty {
      let post = rig.network.pending[0]
      requests += 1
      if post.lines.count > 1 { XCTAssertLessThanOrEqual(post.body.utf8.count, 65_000) }
      numbers += post.lines.compactMap(sequenceId)
      // The next request follows the answer, with no wait.
      rig.network.answer()
    }
    XCTAssertEqual(numbers, Array(0...23))
    XCTAssertEqual(requests, 6)
    XCTAssertEqual(rig.network.posts[4].lines.count, 1)
  }

  func testAnOversizedEventNeverUsesTheSocket() {
    let rig = Rig()
    var options = rig.options()
    options.maxSocketMessageBytes = 500
    rig.start(options)
    rig.recorder.emitSnapshot(at: rig.now)
    rig.openSocket()

    // Fewer than 500 characters, and more than 500 bytes.
    rig.recorder.emitChange(at: rig.now, text: String(repeating: "\u{20ac}", count: 200))
    XCTAssertEqual(rig.socket.sent.count, 3)
    XCTAssertEqual(rig.summary(rig.network.posts[0].lines), ["3:2"])

    rig.network.answer()

    rig.recorder.emitChange(at: rig.now)
    XCTAssertEqual(rig.summary([rig.socket.sent[3]]), ["3:3"])
    rig.scheduler.advance(120_000)
    XCTAssertEqual(rig.network.posts.count, 1)
    XCTAssertTrue(rig.logs.value.isEmpty)
  }

  func testAnOversizedEventThatFailedIsSentAgain() {
    let rig = Rig()
    var options = rig.options()
    options.maxSocketMessageBytes = 500
    rig.start(options)
    rig.recorder.emitSnapshot(at: rig.now)
    rig.openSocket()
    rig.recorder.emitChange(at: rig.now, text: String(repeating: "x", count: 600))
    rig.network.fail()
    XCTAssertEqual(rig.logs.value.count, 1)

    // It waits in the queue, with what comes after it, and never goes over the open socket.
    rig.recorder.emitChange(at: rig.now)
    XCTAssertEqual(rig.socket.sent.count, 3)
    rig.scheduler.advance(5_000)
    XCTAssertEqual(rig.summary(rig.network.posts[1].lines), ["3:2", "3:3"])
    rig.network.fail()
    rig.scheduler.advance(10_000)
    XCTAssertEqual(rig.summary(rig.network.posts[2].lines), ["3:2", "3:3"])
    rig.network.answer()

    rig.recorder.emitChange(at: rig.now)
    XCTAssertEqual(rig.summary([rig.socket.sent[3]]), ["3:4"])
    rig.scheduler.advance(120_000)
    XCTAssertEqual(rig.network.posts.count, 3)
  }

  func testTheAppSetsTheWaitsAndTheSizes() {
    let rig = Rig()
    var options = rig.options()
    options.sendInterval = 2_000
    options.maxRetryInterval = 6_000
    options.requestTimeout = 10_000
    options.maxRequestBytes = 1
    rig.start(options)
    rig.recorder.emitSnapshot(at: rig.now)

    // The wait begins with `sendInterval` and doubles up to `maxRetryInterval`.
    for wait in [2_000, 4_000, 6_000, 6_000] {
      let before = rig.network.posts.count
      rig.scheduler.advance(wait - 1)
      XCTAssertEqual(rig.network.posts.count, before, "before \(wait)")
      rig.scheduler.advance(1)
      XCTAssertEqual(rig.network.posts.count, before + 1, "after \(wait)")
      XCTAssertEqual(rig.network.posts[before].timeout, 10)
      XCTAssertEqual(rig.network.posts[before].lines.count, 1)
      rig.network.fail()
    }
  }

  func testAMaxRetryIntervalBelowTheSendIntervalCountsAsIt() {
    let rig = Rig()
    var options = rig.options()
    options.sendInterval = 5_000
    options.maxRetryInterval = 1_000
    rig.start(options)
    rig.recorder.emitSnapshot(at: rig.now)
    rig.scheduler.advance(5_000)
    rig.network.fail()
    rig.scheduler.advance(4_999)
    XCTAssertEqual(rig.network.posts.count, 1)
    rig.scheduler.advance(1)
    XCTAssertEqual(rig.network.posts.count, 2)
  }

  func testTheLargestNumbersDoNotStopTheApp() {
    let rig = Rig()
    var options = rig.options()
    options.sendInterval = .max
    options.maxRetryInterval = .max
    options.requestTimeout = .max
    options.maxRequestBytes = .max
    options.maxSocketMessageBytes = .max
    options.maxQueueBytes = .max
    rig.start(options)
    rig.recorder.emitSnapshot(at: rig.now)
    rig.uploader.stop(resetRecordingId: false)
    XCTAssertEqual(rig.network.posts.count, 1)
    XCTAssertTrue(rig.errors.value.isEmpty)
  }

  func testStopClosesTheRecordingAndStartCarriesOn() {
    let rig = Rig()
    rig.start()
    rig.recorder.emitSnapshot(at: rig.now)
    rig.openSocket()
    let first = rig.socket
    let id = rig.uploader.getRecordingId()

    rig.uploader.stop(resetRecordingId: false)
    XCTAssertEqual(rig.recorder.stops, 1)
    XCTAssertEqual(rig.summary(first.sent), ["recording-meta", "4:0", "2:1", "close-temporary:2"])
    XCTAssertTrue(first.closed)
    XCTAssertEqual(rig.uploader.getRecordingId(), id)

    // The same recording carries on, and its metadata is sent again.
    rig.start()
    rig.recorder.emitSnapshot(at: rig.now)
    rig.openSocket()
    XCTAssertTrue(rig.socket.url.absoluteString.contains(id))
    XCTAssertEqual(rig.summary(rig.socket.sent), ["recording-meta", "4:3", "2:4"])

    rig.uploader.stop(resetRecordingId: true)
    XCTAssertEqual(rig.summary(rig.socket.sent).last, "close-permanent:5")
    XCTAssertNotEqual(rig.uploader.getRecordingId(), id)

    // A new recording is numbered from 0.
    rig.start()
    rig.recorder.emitSnapshot(at: rig.now)
    rig.openSocket()
    XCTAssertFalse(rig.socket.url.absoluteString.contains(id))
    XCTAssertEqual(rig.summary(rig.socket.sent), ["recording-meta", "4:0", "2:1"])
  }

  func testStopSendsWhatTheQueueHoldsOnce() {
    let rig = Rig()
    rig.start()
    rig.recorder.emitSnapshot(at: rig.now)
    rig.uploader.stop(resetRecordingId: false)
    XCTAssertTrue(rig.socket.cancelled)
    XCTAssertEqual(
      rig.summary(rig.network.posts[0].lines),
      ["recording-meta", "4:0", "2:1", "close-temporary:2"])

    rig.network.fail()
    rig.scheduler.advance(120_000)
    XCTAssertEqual(rig.network.posts.count, 1)
    XCTAssertEqual(rig.network.sockets.count, 1)
  }

  func testStopBeforeTheRecorderEmitsSendsNothing() {
    let rig = Rig()
    rig.start()
    rig.uploader.stop(resetRecordingId: false)
    rig.scheduler.advance(60_000)
    XCTAssertEqual(rig.recorder.stops, 1)
    XCTAssertTrue(rig.network.sockets.isEmpty)
    XCTAssertTrue(rig.network.posts.isEmpty)
  }

  func testStopWithoutAStartedUploaderOnlyForgetsTheId() {
    let rig = Rig()
    let id = rig.uploader.getRecordingId()
    rig.uploader.stop(resetRecordingId: false)
    XCTAssertEqual(rig.uploader.getRecordingId(), id)
    rig.uploader.stop(resetRecordingId: true)
    XCTAssertNotEqual(rig.uploader.getRecordingId(), id)
    XCTAssertEqual(rig.recorder.stops, 0)
  }

  func testStartWhileStartedStopsFirst() {
    let rig = Rig()
    rig.start()
    rig.recorder.emitSnapshot(at: rig.now)
    rig.openSocket()
    let first = rig.socket

    rig.start()
    XCTAssertEqual(rig.recorder.stops, 1)
    XCTAssertEqual(rig.recorder.starts, 2)
    XCTAssertEqual(rig.summary(first.sent).last, "close-temporary:2")

    rig.recorder.emitSnapshot(at: rig.now)
    rig.openSocket()
    XCTAssertEqual(rig.summary(rig.socket.sent), ["recording-meta", "4:3", "2:4"])
  }

  func testALongTimeInTheBackgroundStartsANewRecording() {
    let rig = Rig()
    rig.start(rig.options(sessionTimeout: 60_000))
    let start = rig.now
    rig.recorder.emitSnapshot(at: start)
    rig.openSocket()
    let old = rig.socket
    let oldId = rig.uploader.getRecordingId()

    // A short time away stays in the same recording.
    rig.recorder.emitLifecycle("background", at: start + 1_000)
    rig.recorder.emitLifecycle("foreground", at: start + 61_000)
    XCTAssertEqual(rig.uploader.getRecordingId(), oldId)
    rig.openSocket()
    XCTAssertEqual(rig.summary(rig.socket.sent), ["6:3"])

    rig.recorder.emitLifecycle("background", at: start + 100_000)
    XCTAssertEqual(rig.summary(rig.socket.sent), ["6:3", "6:4"])
    rig.recorder.emitLifecycle("foreground", at: start + 160_001)
    rig.recorder.emitSnapshot(at: start + 160_001, isCheckout: true)

    // The old recording is closed with the time the app left.
    let newId = rig.uploader.getRecordingId()
    XCTAssertNotEqual(newId, oldId)
    let closing = rig.network.posts[0]
    XCTAssertTrue(closing.url.absoluteString.contains(oldId))
    XCTAssertEqual(rig.summary(closing.lines), ["close-permanent:5"])
    XCTAssertEqual(
      (parsed(closing.lines[0])["timestamp"] as? NSNumber)?.int64Value, start + 100_000)

    // The new one starts with its metadata, the return and the checkout, numbered from 0.
    XCTAssertTrue(rig.socket.url.absoluteString.contains(newId))
    rig.openSocket()
    XCTAssertEqual(rig.summary(rig.socket.sent), ["recording-meta", "6:0", "4:1", "2:2"])
    XCTAssertEqual(
      (parsed(rig.socket.sent[0])["timestamp"] as? NSNumber)?.int64Value, start + 160_001)
    XCTAssertFalse(old === rig.socket)
  }

  func testEventsAddedBeforeTheRecordingStartsAreKept() {
    let rig = Rig()
    rig.clock.value = 500
    rig.uploader.addCustomEvent("early", payload: ["step": 1])
    rig.clock.value = 600
    rig.uploader.addAnnotation(.timelineMarker("Checkout started"))
    rig.uploader.addAnnotation(.timelineMarker(""))
    rig.uploader.addCustomEvent("recording-meta", payload: ["plan": "pro"])
    rig.start()
    rig.clock.value = 700
    rig.uploader.addCustomEvent("pageview-meta", payload: ["tab": "home"])

    rig.clock.value = 2_000
    rig.recorder.emitSnapshot(at: 2_000)
    rig.openSocket()
    XCTAssertEqual(
      rig.summary(rig.socket.sent),
      ["recording-meta", "4:0", "2:1", "early:2", "8:3", "recording-meta", "pageview-meta:4"]
    )
    // Each keeps the time of its call.
    XCTAssertEqual(
      rig.socket.sent[3...6].map { (parsed($0)["timestamp"] as? Int) ?? -1 }, [500, 600, 600, 700])
    XCTAssertEqual(payload(rig.socket.sent[5])["plan"] as? String, "pro")

    // The emit option gets them too, numbered, after the snapshot.
    XCTAssertEqual(rig.emitted.value.map(\.sequenceId), [0, 1, 2, 3, nil, 4])
    XCTAssertEqual(rig.emitted.value.map(\.event.type), [4, 2, 5, 8, 5, 5])

    // From here on the calls are the recorder's own.
    rig.uploader.addCustomEvent("late", payload: .null)
    XCTAssertEqual(rig.summary(rig.socket.sent).last, "late:5")
  }

  func testStopDiscardsEventsThatAreStillWaiting() {
    let rig = Rig()
    rig.uploader.addCustomEvent("early", payload: .null)
    rig.uploader.stop(resetRecordingId: false)
    rig.start()
    rig.recorder.emitSnapshot(at: rig.now)
    rig.openSocket()
    XCTAssertEqual(rig.summary(rig.socket.sent), ["recording-meta", "4:0", "2:1"])
  }

  func testACallAfterStopIsNotKept() {
    let rig = Rig()
    rig.start()
    rig.recorder.emitSnapshot(at: rig.now)
    rig.openSocket()
    rig.uploader.stop(resetRecordingId: false)
    // The app stopped the recording, for example because its user said no to it.
    rig.uploader.addCustomEvent("after-stop", payload: .null)
    rig.uploader.addAnnotation(.timelineMarker("after stop"))
    rig.start()
    rig.uploader.addCustomEvent("after-start", payload: .null)
    rig.recorder.emitSnapshot(at: rig.now)
    rig.openSocket()
    XCTAssertEqual(rig.summary(rig.socket.sent), ["recording-meta", "4:3", "2:4", "after-start:5"])
  }

  func testAtMostAThousandCallsAreKeptAndTheOldestGoFirst() {
    let rig = Rig()
    for index in 0..<1_005 {
      rig.uploader.addCustomEvent("early", payload: ["index": .number(Double(index))])
    }
    rig.start()
    rig.recorder.emitSnapshot(at: rig.now)
    rig.openSocket()
    let kept = rig.socket.sent.filter { tag($0) == "early" }
    XCTAssertEqual(kept.count, 1_000)
    XCTAssertEqual(payload(kept[0])["index"] as? Int, 5)
    XCTAssertEqual(payload(kept[999])["index"] as? Int, 1_004)
  }

  func testTheRedirectsOptionReachesTheNetwork() {
    let rig = Rig()
    rig.start()
    XCTAssertEqual(rig.network.redirects, .any)
    var options = rig.options()
    options.allowedRedirects = .sameHost
    rig.start(options)
    XCTAssertEqual(rig.network.redirects, .sameHost)
  }

  func testStartingAgainKeepsEventsThatAreStillWaiting() {
    let rig = Rig()
    rig.start()
    rig.uploader.addCustomEvent("early", payload: .null)
    rig.start()
    rig.recorder.emitSnapshot(at: rig.now)
    rig.openSocket()
    XCTAssertEqual(rig.summary(rig.socket.sent), ["recording-meta", "4:0", "2:1", "early:2"])
  }

  func testAFullQueueDropsEventsAndCarriesOnFromACheckout() {
    let rig = Rig()
    rig.start(rig.options(maxQueueBytes: 2_000))
    rig.recorder.emitSnapshot(at: rig.now)
    let text = String(repeating: "x", count: 600)
    // Numbers 2 and 3 fit. 4, 5 and 6 do not.
    for _ in 0..<5 { rig.recorder.emitChange(at: rig.now, text: text) }
    rig.scheduler.flush()
    XCTAssertEqual(rig.errors.value.count, 1, "the loss is reported once")
    XCTAssertTrue(rig.errors.value[0].contains("2000"))

    // Metadata is never dropped.
    rig.uploader.addCustomEvent("recording-meta", payload: ["plan": "pro"])

    rig.scheduler.advance(5_000)
    XCTAssertEqual(
      rig.summary(rig.network.posts[0].lines),
      ["recording-meta", "4:0", "2:1", "3:2", "3:3", "recording-meta"])
    XCTAssertEqual(rig.recorder.snapshots, 0)

    // Once the queue has been sent the recorder is asked for a full snapshot.
    rig.network.answer()
    rig.scheduler.flush()
    XCTAssertEqual(rig.recorder.snapshots, 1)

    // Sending carries on from its meta event. What came before it is still dropped.
    rig.recorder.emitChange(at: rig.now)
    rig.recorder.emitSnapshot(at: rig.now, isCheckout: true)
    rig.recorder.emitChange(at: rig.now)
    rig.scheduler.advance(5_000)
    // The dropped events kept their numbers, so the backend can see the gap.
    XCTAssertEqual(rig.summary(rig.network.posts[1].lines), ["4:8", "2:9", "3:10"])
    XCTAssertEqual(rig.errors.value.count, 1)
  }

  func testAnEventIsAlwaysAcceptedIntoAnEmptyQueue() {
    let rig = Rig()
    rig.start(rig.options(maxQueueBytes: 10))
    rig.recorder.emitSnapshot(at: rig.now)
    rig.scheduler.flush()
    rig.scheduler.advance(5_000)
    // The metadata entered the empty queue. Nothing after it fits.
    XCTAssertEqual(rig.summary(rig.network.posts[0].lines), ["recording-meta"])
    XCTAssertEqual(rig.errors.value.count, 1)

    rig.network.answer()
    rig.scheduler.flush()
    XCTAssertEqual(rig.recorder.snapshots, 1)
    // The queue is empty again, so the meta event enters it, whatever its size.
    rig.recorder.emitSnapshot(at: rig.now, isCheckout: true)
    rig.scheduler.advance(5_000)
    XCTAssertEqual(rig.summary(rig.network.posts[1].lines), ["4:2"])
  }

  func testGoingToTheBackgroundSendsTheQueueAtOnce() {
    let rig = Rig()
    rig.start()
    rig.recorder.emitSnapshot(at: rig.now)
    XCTAssertTrue(rig.network.posts.isEmpty)

    rig.recorder.emitLifecycle("background", at: rig.now)
    XCTAssertEqual(
      rig.summary(rig.network.posts[0].lines), ["recording-meta", "4:0", "2:1", "6:2"])
    XCTAssertTrue(rig.socket.cancelled)
    XCTAssertEqual(rig.backgroundBegins, 1)
    rig.scheduler.flush()
    XCTAssertEqual(rig.backgroundEnds, 0, "iOS is asked for time until the queue is sent")

    rig.network.answer()
    rig.scheduler.flush()
    XCTAssertEqual(rig.backgroundEnds, 1)
  }

  func testAFailedRequestInTheBackgroundGivesTheTimeBack() {
    let rig = Rig()
    rig.start()
    rig.recorder.emitSnapshot(at: rig.now)
    rig.recorder.emitLifecycle("background", at: rig.now)
    rig.network.fail()
    rig.scheduler.flush()
    XCTAssertEqual(rig.backgroundEnds, 1)

    // What is left goes out when the app runs again.
    rig.scheduler.advance(10_000)
    XCTAssertEqual(rig.network.posts.count, 2)
    XCTAssertEqual(rig.network.posts[1].body, rig.network.posts[0].body)
  }

  func testEveryTripToTheBackgroundGivesItsTimeBack() {
    let rig = Rig()
    rig.start()
    rig.recorder.emitSnapshot(at: rig.now)
    rig.recorder.emitLifecycle("background", at: rig.now)
    // The app returns and leaves again while the first request has no answer.
    rig.recorder.emitLifecycle("foreground", at: rig.now)
    rig.recorder.emitLifecycle("background", at: rig.now)
    rig.scheduler.flush()
    XCTAssertEqual(rig.backgroundBegins, 2)
    XCTAssertEqual(rig.backgroundEnds, 1)
    rig.network.answer()
    while !rig.network.pending.isEmpty { rig.network.answer() }
    rig.scheduler.flush()
    XCTAssertEqual(rig.backgroundEnds, 2)
  }

  func testNoSocketIsHeldInTheBackground() {
    let rig = Rig()
    rig.start()
    rig.recorder.emitSnapshot(at: rig.now)
    rig.openSocket()
    let first = rig.socket

    rig.recorder.emitLifecycle("background", at: rig.now)
    XCTAssertEqual(rig.summary(first.sent).last, "6:2")
    XCTAssertTrue(first.closed)
    rig.scheduler.flush()
    XCTAssertEqual(rig.backgroundEnds, 1, "nothing was left to send")

    // An event in the background opens no socket and goes by POST.
    rig.uploader.addCustomEvent("in-background", payload: .null)
    XCTAssertEqual(rig.network.sockets.count, 1)
    rig.scheduler.advance(5_000)
    XCTAssertEqual(rig.summary(rig.network.posts[0].lines), ["in-background:3"])
    rig.network.answer()

    // The first event after the return opens the socket again.
    rig.recorder.emitLifecycle("foreground", at: rig.now)
    XCTAssertEqual(rig.network.sockets.count, 2)
    rig.openSocket()
    XCTAssertEqual(rig.summary(rig.socket.sent), ["6:4"])
  }

  func testASocketTheBackendStoppedIsTriedAgainAfterTheReturn() {
    let rig = Rig()
    rig.start()
    rig.recorder.emitSnapshot(at: rig.now)
    rig.openSocket()
    rig.socket.events.message(#"{"type":"error"}"#)
    rig.recorder.emitLifecycle("background", at: rig.now)
    rig.network.answer()
    rig.recorder.emitLifecycle("foreground", at: rig.now)
    rig.openSocket()
    XCTAssertEqual(rig.summary(rig.socket.sent), ["6:3"])
  }

  func testMetadataWithoutPersonalDetails() {
    let rig = Rig()
    rig.start(rig.options(meta: ["plan": "pro", "seats": 3, "trial": false]))
    rig.recorder.emitSnapshot(at: rig.now)
    rig.openSocket()
    let meta = payload(rig.socket.sent[0])
    XCTAssertEqual(meta["domain"] as? String, "com.example.app")
    XCTAssertEqual(meta["includePii"] as? Bool, false)
    XCTAssertEqual(meta["plan"] as? String, "pro")
    XCTAssertEqual(meta["seats"] as? Int, 3)
    XCTAssertEqual(meta["trial"] as? Bool, false)
    XCTAssertEqual(meta["recordVersion"] as? String, RRMobileUpload.version)
    XCTAssertEqual(
      meta["language"] as? String, "en-US", "the language is sent with and without includePii")
    XCTAssertEqual(meta["eventFormat"] as? String, "wireframe")
    XCTAssertEqual(
      Set(meta.keys),
      [
        "domain", "includePii", "language", "plan", "seats", "trial", "recordVersion",
        "eventFormat",
      ])
    XCTAssertEqual(rig.personalReads, 0, "the visitor ID is neither made nor read")
    XCTAssertNil(sequenceId(rig.socket.sent[0]))
    XCTAssertEqual(rig.recorder.options?.includePii, false)
  }

  func testMetadataWithPersonalDetails() {
    let rig = Rig()
    rig.start(
      rig.options(
        serverUrl: "https://host.example/events/ws",
        meta: ["domain": "mine", "recordVersion": "9", "eventFormat": "rrweb"], includePii: true))
    rig.recorder.emitSnapshot(at: rig.now)
    rig.openSocket()
    let meta = payload(rig.socket.sent[0])
    XCTAssertEqual(meta["includePii"] as? Bool, true)
    XCTAssertEqual(meta["visitor"] as? String, "6f1c2a52-0d5e-4e83-9a0b-1c2d3e4f5a6b")
    XCTAssertEqual(meta["timezone"] as? String, "Europe/Berlin")
    XCTAssertEqual(meta["language"] as? String, "en-US")
    XCTAssertEqual(meta["screenWidth"] as? Int, 390)
    XCTAssertEqual(meta["screenHeight"] as? Int, 844)
    XCTAssertEqual(meta["devicePixelRatio"] as? Int, 3)
    // The address has no place for the recording ID, so the metadata carries it.
    XCTAssertEqual(meta["recordingId"] as? String, rig.uploader.getRecordingId())
    // A later entry replaces an earlier one: the meta option after the app's ID, the version and the format after the meta option.
    XCTAssertEqual(meta["domain"] as? String, "mine")
    XCTAssertEqual(meta["recordVersion"] as? String, RRMobileUpload.version)
    XCTAssertEqual(meta["eventFormat"] as? String, "wireframe")
    XCTAssertEqual(rig.recorder.options?.includePii, true)
  }

  func testWrongOptionsAreReportedAndNothingStarts() {
    let rig = Rig()
    rig.start(rig.options(serverUrl: "not a url"))
    rig.start(rig.options(meta: ["ratio": .number(.nan)]))
    XCTAssertEqual(rig.errors.value.count, 2)
    XCTAssertEqual(rig.recorder.starts, 0)
    rig.uploader.stop(resetRecordingId: false)
    XCTAssertEqual(rig.recorder.stops, 0)
  }

  func testAWrongOptionDoesNotStopARecordingThatRuns() {
    let rig = Rig()
    rig.start()
    rig.start(rig.options(meta: ["ratio": .number(.nan)]))
    XCTAssertEqual(rig.recorder.stops, 0)
    XCTAssertEqual(rig.errors.value.count, 1)
  }

  func testANumberBelowTheLeastIsReportedAndTheDefaultUsed() {
    let numbers: [(name: String, key: WritableKeyPath<UploadOptions, Int>, least: Int)] = [
      ("sessionTimeout", \.sessionTimeout, 0), ("maxQueueBytes", \.maxQueueBytes, 1),
      ("sendInterval", \.sendInterval, 1_000), ("maxRetryInterval", \.maxRetryInterval, 1_000),
      ("requestTimeout", \.requestTimeout, 1_000), ("maxRequestBytes", \.maxRequestBytes, 1),
      ("maxSocketMessageBytes", \.maxSocketMessageBytes, 1),
    ]
    let defaults = UploadOptions(serverUrl: "https://replay.example.com", publicApiKey: "key")
    for number in numbers {
      var options = defaults
      options[keyPath: number.key] = number.least
      let least = Uploader.valid(options)
      XCTAssertEqual(least.invalid, [], number.name)
      XCTAssertEqual(least.0[keyPath: number.key], number.least)

      options[keyPath: number.key] = number.least - 1
      let less = Uploader.valid(options)
      XCTAssertEqual(less.invalid.count, 1)
      XCTAssertEqual(less.invalid.first?.hasPrefix(number.name), true)
      XCTAssertEqual(less.0[keyPath: number.key], defaults[keyPath: number.key])
    }

    let rig = Rig()
    rig.start(rig.options(sessionTimeout: -1, maxQueueBytes: 0))
    XCTAssertEqual(rig.errors.value.count, 2)
    XCTAssertEqual(rig.recorder.starts, 1)
  }

  func testGetRecordingIdMakesTheIdTheNextStartUses() throws {
    let rig = Rig()
    let id = rig.uploader.getRecordingId()
    let form = try NSRegularExpression(
      pattern: "^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$")
    XCTAssertEqual(form.numberOfMatches(in: id, range: NSRange(id.startIndex..., in: id)), 1)
    XCTAssertEqual(rig.uploader.getRecordingId(), id)

    rig.start()
    rig.recorder.emitSnapshot(at: rig.now)
    XCTAssertTrue(rig.socket.url.absoluteString.contains(id))
  }

  func testTheEmitOptionGetsEveryEventOfTheRecorderAndNoneOfTheUploaders() {
    let rig = Rig()
    rig.start()
    rig.recorder.emitSnapshot(at: rig.now, isCheckout: true)
    rig.recorder.emitChange(at: rig.now)
    rig.uploader.stop(resetRecordingId: true)
    XCTAssertEqual(rig.emitted.value.map(\.event.type), [4, 2, 3])
    XCTAssertEqual(rig.emitted.value.map(\.sequenceId), [0, 1, 2])
    XCTAssertEqual(rig.emitted.value.map(\.isCheckout), [true, true, false])
  }

  func testAnEventAfterStopIsNotSent() {
    let rig = Rig()
    rig.start()
    let emit = rig.recorder.emit
    rig.recorder.emitSnapshot(at: rig.now)
    rig.openSocket()
    rig.uploader.stop(resetRecordingId: false)
    let sent = rig.socket.sent.count
    emit?(Event(type: 3, data: ["source": 0], timestamp: rig.now), false)
    XCTAssertEqual(rig.socket.sent.count, sent)
    XCTAssertEqual(rig.emitted.value.count, 2)
  }

  func testOneVersionNumberForTheRecorderAndTheUploader() {
    XCTAssertEqual(RRMobileUpload.version, RRMobile.version)
  }
}
