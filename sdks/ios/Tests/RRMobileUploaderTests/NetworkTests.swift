import XCTest
@testable import RRMobileUploader

final class NetworkTests: XCTestCase {
    private func follows(_ redirects: AllowedRedirects, _ from: String, _ to: String) -> Bool {
        URLSessionNetwork.follows(redirects, from: URL(string: from), to: URL(string: to))
    }

    func testAnyRedirectIsFollowedUnlessTheAppSaysOtherwise() {
        XCTAssertTrue(follows(.any, "https://host.example/a", "https://other.example/b"))
        XCTAssertTrue(follows(.any, "https://host.example/a", "http://host.example/a"))
    }

    func testNoRedirectIsFollowedWhenNoneAreAllowed() {
        XCTAssertFalse(follows(.none, "https://host.example/a", "https://host.example/b"))
    }

    func testOnlyTheSameSchemeHostAndPortIsTheSameHost() {
        XCTAssertTrue(follows(.sameHost, "https://host.example/a", "https://host.example/b?c=1"))
        XCTAssertTrue(follows(.sameHost, "https://host.example/a", "https://HOST.example:443/b"))
        XCTAssertTrue(follows(.sameHost, "wss://host.example/a/ws", "https://host.example/b/ws"))
        XCTAssertFalse(follows(.sameHost, "https://host.example/a", "https://other.example/a"))
        XCTAssertFalse(follows(.sameHost, "https://host.example/a", "https://sub.host.example/a"))
        XCTAssertFalse(follows(.sameHost, "https://host.example/a", "http://host.example/a"))
        XCTAssertFalse(follows(.sameHost, "https://host.example/a", "https://host.example:8443/a"))
        XCTAssertFalse(follows(.sameHost, "https://host.example/a", "/relative-with-no-host"))
    }
}
