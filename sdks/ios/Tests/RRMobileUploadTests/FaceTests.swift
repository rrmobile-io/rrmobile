@_spi(Face) import RRMobileRecord
@_spi(Face) import RRMobileUpload
import XCTest

/// The uploader's Objective-C face (feature spec 014, rules 12 to 14).
final class FaceTests: XCTestCase {
  func testTheFaceIsFoundByItsNameAndAnswersTheSelectorsItsCallerKnows() throws {
    let type = try XCTUnwrap(NSClassFromString("RRMobileUploadFaceImpl") as? NSObject.Type)
    let face = type.init()
    let description = try XCTUnwrap(objc_getProtocol("RRMobileUploadFace"))
    XCTAssertTrue(face.conforms(to: description))
    for name in [
      "face", "version", "start:process:emit:error:", "stop:", "recordingId",
      "addCustomEvent:payload:", "addAnnotation:text:",
      "addMeta:", "addPageviewMeta:",
    ] {
      XCTAssertTrue(face.responds(to: NSSelectorFromString(name)), name)
    }
    XCTAssertEqual((face as? UploaderFace)?.face, 1)
    XCTAssertEqual((face as? UploaderFace)?.version, RRMobileUpload.version)
  }

  func testTheOptionsAreRead() {
    let options = UploaderFaceImpl.options(
      [
        "serverUrl": "https://collector.example/recordings/{recordingId}/events/ws",
        "publicApiKey": "public_key",
        "meta": ["plan": "pro", "seats": 3, "trial": false, "skipped": ["a"]],
        "sessionTimeout": 1000,
        "maxQueueBytes": 2000,
        "sendInterval": 3000,
        "maxRetryInterval": 4000,
        "requestTimeout": 5000,
        "maxRequestBytes": 6000,
        "maxSocketMessageBytes": 7000,
        "compressRequests": true,
        "allowedRedirects": "sameHost",
        "record": ["maskAllInputs": false, "checkoutEveryNth": 10],
      ], emit: { _, _, _ in }, error: { _ in })
    XCTAssertEqual(
      options.serverUrl, "https://collector.example/recordings/{recordingId}/events/ws")
    XCTAssertEqual(options.publicApiKey, "public_key")
    XCTAssertEqual(options.meta, ["plan": "pro", "seats": 3, "trial": false])
    XCTAssertEqual(options.sessionTimeout, 1000)
    XCTAssertEqual(options.maxQueueBytes, 2000)
    XCTAssertEqual(options.sendInterval, 3000)
    XCTAssertEqual(options.maxRetryInterval, 4000)
    XCTAssertEqual(options.requestTimeout, 5000)
    XCTAssertEqual(options.maxRequestBytes, 6000)
    XCTAssertEqual(options.maxSocketMessageBytes, 7000)
    XCTAssertTrue(options.compressRequests)
    XCTAssertEqual(options.allowedRedirects, .sameHost)
    XCTAssertFalse(options.record.maskAllInputs)
    XCTAssertEqual(options.record.checkoutEveryNth, 10)
    XCTAssertNotNil(options.record.errorHandler)
    XCTAssertNotNil(options.emit)
  }

  func testOptionsThatAreNotGivenKeepTheirDefaults() {
    let options = UploaderFaceImpl.options(
      ["serverUrl": "https://collector.example", "publicApiKey": "k"], emit: nil, error: nil)
    XCTAssertEqual(options.sessionTimeout, 30 * 60 * 1000)
    XCTAssertEqual(options.maxQueueBytes, 10_000_000)
    XCTAssertEqual(options.sendInterval, 5_000)
    XCTAssertEqual(options.maxRetryInterval, 60_000)
    XCTAssertEqual(options.requestTimeout, 30_000)
    XCTAssertEqual(options.maxRequestBytes, 65_000)
    XCTAssertEqual(options.maxSocketMessageBytes, 1_000_000)
    XCTAssertFalse(options.compressRequests)
    XCTAssertEqual(options.allowedRedirects, .any)
    XCTAssertTrue(options.meta.isEmpty)
    XCTAssertNil(options.emit)
    XCTAssertNil(options.record.errorHandler)
  }

  func testEmitHandsOverTheEventAndItsPlace() {
    var seen: [(Int?, Bool, Int64?)] = []
    let options = UploaderFaceImpl.options(
      ["serverUrl": "s", "publicApiKey": "k"],
      emit: { event, isCheckout, sequenceId in
        seen.append((event["type"] as? Int, isCheckout, sequenceId?.int64Value))
      }, error: nil)
    options.emit?(Event(type: 4, data: [:], timestamp: 1), true, 7)
    options.emit?(Event(type: 5, data: [:], timestamp: 2), false, nil)
    XCTAssertEqual(seen.map(\.0), [4, 5])
    XCTAssertEqual(seen.map(\.1), [true, false])
    XCTAssertEqual(seen.map(\.2), [7, nil])
  }
}
