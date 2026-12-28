import XCTest

@testable import RRMobileUpload

/// The option `compressRequests` (specs/api/uploader.md#compressed-requests).
@MainActor
final class CompressedRequestsTests: XCTestCase {
  private let long = String(repeating: "x", count: 2_000)

  private func started(_ change: (inout UploadOptions) -> Void = { _ in }) -> Rig {
    let rig = Rig()
    var options = rig.options()
    options.compressRequests = true
    change(&options)
    rig.start(options)
    rig.recorder.emitSnapshot(at: rig.now)
    return rig
  }

  func testAGzipFileIsRight() {
    XCTAssertEqual(Gzip.crc32(Data("123456789".utf8)), 0xcbf4_3926)
    let text = Data(String(repeating: "Übersicht, 1 ", count: 500).utf8)
    let packed = Gzip.pack(text)!
    XCTAssertLessThan(packed.count, 200)
    XCTAssertEqual(unpacked(packed), text)
    XCTAssertEqual(Array(packed.prefix(3)), [0x1f, 0x8b, 8])
    XCTAssertEqual(
      Array(packed.suffix(4)), [UInt8(text.count & 0xff), UInt8(text.count >> 8), 0, 0])
  }

  func testALongRequestIsCompressedAndAShortOneIsNot() {
    let rig = started()
    rig.scheduler.advance(5_000)
    XCTAssertEqual(rig.network.posts.map(\.compressed), [false])
    rig.network.answer()
    rig.recorder.emitChange(at: rig.now, text: long)
    rig.scheduler.advance(5_000)
    XCTAssertEqual(rig.network.posts.map(\.compressed), [false, true])
    XCTAssertEqual(rig.summary(rig.network.posts[1].lines), ["3:2"])
    rig.network.answer()
    XCTAssertTrue(rig.errors.value.isEmpty)
  }

  func testNothingIsCompressedWithoutTheOption() {
    let rig = started { $0.compressRequests = false }
    rig.recorder.emitChange(at: rig.now, text: long)
    rig.scheduler.advance(5_000)
    XCTAssertEqual(rig.network.posts.map(\.compressed), [false])
  }

  func testABackendThatDoesNotReadItGetsTheSameEventsAtOnce() {
    for status in [400, 415] {
      let rig = started()
      rig.recorder.emitChange(at: rig.now, text: long)
      rig.scheduler.advance(5_000)
      rig.network.answer(status)
      XCTAssertEqual(rig.network.posts.map(\.compressed), [true, false])
      XCTAssertEqual(rig.network.posts[0].body, rig.network.posts[1].body)
      rig.network.answer()
      rig.recorder.emitChange(at: rig.now, text: long)
      rig.scheduler.advance(5_000)
      XCTAssertEqual(rig.network.posts.map(\.compressed), [true, false, false])
      rig.network.answer()
      XCTAssertEqual(rig.errors.value.count, 1)
      XCTAssertTrue(rig.errors.value[0].contains("\(status)"))
    }
  }

  func testAnotherFailureIsTriedAgainCompressed() {
    let rig = started()
    rig.recorder.emitChange(at: rig.now, text: long)
    rig.scheduler.advance(5_000)
    rig.network.answer(500)
    rig.scheduler.advance(10_000)
    XCTAssertEqual(rig.network.posts.map(\.compressed), [true, true])
    XCTAssertTrue(rig.errors.value.isEmpty)
  }

  func testTheLastRequestAfterAStopFallsBackToo() {
    let rig = started()
    rig.recorder.emitChange(at: rig.now, text: long)
    rig.uploader.stop(resetRecordingId: true)
    rig.scheduler.flush()
    rig.network.answer(415)
    XCTAssertEqual(rig.network.posts.map(\.compressed), [true, false])
    XCTAssertEqual(rig.summary(rig.network.posts[1].lines).last, "close-permanent:3")
  }
}
