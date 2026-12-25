import XCTest

@testable import RRMobileUpload

final class AddressesTests: XCTestCase {
  private let id = "0b0e3d0e-6f0a-4c1e-9d55-3c5a2f1b7a10"

  func testTheUsualForm() throws {
    let addresses = try XCTUnwrap(
      Addresses(
        serverUrl: "https://host.example/recordings/{recordingId}/events/ws", recordingId: id,
        publicApiKey: "key"))
    XCTAssertEqual(
      addresses.socket.absoluteString, "wss://host.example/recordings/\(id)/events/ws?token=key")
    XCTAssertEqual(addresses.post.absoluteString, "https://host.example/recordings/\(id)/events")
    XCTAssertTrue(addresses.idInAddress)
  }

  func testPlainHttpBecomesWs() throws {
    let addresses = try XCTUnwrap(
      Addresses(
        serverUrl: "http://localhost:4100/recordings/{recordingId}/events/ws", recordingId: id,
        publicApiKey: "key"))
    XCTAssertEqual(
      addresses.socket.absoluteString, "ws://localhost:4100/recordings/\(id)/events/ws?token=key")
    XCTAssertEqual(addresses.post.absoluteString, "http://localhost:4100/recordings/\(id)/events")
  }

  func testAWebSocketAddressIsAccepted() throws {
    let addresses = try XCTUnwrap(
      Addresses(
        serverUrl: "wss://host.example/r/{recordingId}/ws", recordingId: id, publicApiKey: "key"))
    XCTAssertEqual(addresses.socket.absoluteString, "wss://host.example/r/\(id)/ws?token=key")
    XCTAssertEqual(addresses.post.absoluteString, "https://host.example/r/\(id)")
  }

  func testWithoutAPlaceTheIdIsAQueryParameter() throws {
    let addresses = try XCTUnwrap(
      Addresses(
        serverUrl: "https://host.example/events/ws?env=test", recordingId: id, publicApiKey: "key"))
    XCTAssertEqual(
      addresses.socket.absoluteString,
      "wss://host.example/events/ws?env=test&recordingId=\(id)&token=key")
    XCTAssertEqual(
      addresses.post.absoluteString, "https://host.example/events?env=test&recordingId=\(id)")
    XCTAssertFalse(addresses.idInAddress)
  }

  func testThePostAddressNeverCarriesTheKey() throws {
    let addresses = try XCTUnwrap(
      Addresses(
        serverUrl: "https://host.example/{recordingId}/ws?token=old", recordingId: id,
        publicApiKey: "a key&more"))
    XCTAssertEqual(addresses.post.absoluteString, "https://host.example/\(id)")
    XCTAssertEqual(
      addresses.socket.absoluteString, "wss://host.example/\(id)/ws?token=a%20key%26more")
  }

  func testAnAddressWithNoPathPostsToTheRoot() throws {
    let addresses = try XCTUnwrap(
      Addresses(serverUrl: "https://host.example/ws", recordingId: id, publicApiKey: ""))
    XCTAssertEqual(addresses.post.absoluteString, "https://host.example/?recordingId=\(id)")
    XCTAssertEqual(addresses.socket.absoluteString, "wss://host.example/ws?recordingId=\(id)")
  }

  func testWhatIsNotAUrlIsRefused() {
    XCTAssertNil(Addresses(serverUrl: "", recordingId: id, publicApiKey: "key"))
    XCTAssertNil(Addresses(serverUrl: "not a url", recordingId: id, publicApiKey: "key"))
    XCTAssertNil(
      Addresses(serverUrl: "ftp://host.example/{recordingId}", recordingId: id, publicApiKey: "key")
    )
    XCTAssertNil(Addresses(serverUrl: "https:///events", recordingId: id, publicApiKey: "key"))
  }
}
