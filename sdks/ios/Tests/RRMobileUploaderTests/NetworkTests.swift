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

    private func keyAfterRedirect(_ redirects: AllowedRedirects, _ from: String, _ to: String) -> String? {
        var original = URLRequest(url: URL(string: from)!)
        original.setValue("Bearer pk_test", forHTTPHeaderField: "Authorization")
        // `URLSession` hands the delegate a request without the key.
        let next = URLRequest(url: URL(string: to)!)
        guard let followed = URLSessionNetwork.redirected(next, from: original, allowed: redirects) else { return "not followed" }
        return followed.value(forHTTPHeaderField: "Authorization")
    }

    func testTheKeyFollowsARedirectOnlyToTheSameHost() {
        XCTAssertEqual(keyAfterRedirect(.any, "https://host.example/a", "https://host.example/b"), "Bearer pk_test")
        XCTAssertEqual(keyAfterRedirect(.sameHost, "https://host.example/a", "https://host.example/b"), "Bearer pk_test")
        XCTAssertNil(keyAfterRedirect(.any, "https://host.example/a", "https://other.example/a"))
        XCTAssertNil(keyAfterRedirect(.any, "https://host.example/a", "http://host.example/a"))
        XCTAssertNil(keyAfterRedirect(.any, "https://host.example/a", "https://host.example:8443/a"))
        XCTAssertEqual(keyAfterRedirect(.sameHost, "https://host.example/a", "https://other.example/a"), "not followed")
        XCTAssertEqual(keyAfterRedirect(.none, "https://host.example/a", "https://host.example/b"), "not followed")

        // A key that the request to another host was handed all the same is taken out.
        var original = URLRequest(url: URL(string: "https://host.example/a")!)
        original.setValue("Bearer pk_test", forHTTPHeaderField: "Authorization")
        var next = URLRequest(url: URL(string: "https://other.example/a")!)
        next.setValue("Bearer pk_test", forHTTPHeaderField: "Authorization")
        XCTAssertNil(URLSessionNetwork.redirected(next, from: original, allowed: .any)?.value(forHTTPHeaderField: "Authorization"))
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
