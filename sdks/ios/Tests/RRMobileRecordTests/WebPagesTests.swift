import XCTest

@testable import RRMobileRecord

/// The parts of web view recording that need no web view: the list of origins, the options a page
/// takes, and the image addresses in a page's events (feature 004).
final class WebPagesTests: XCTestCase {
  // MARK: Origins

  private func origins(_ list: [String]) throws -> WebOrigins {
    try WebOrigins.parse(list).get()
  }

  func testAnOriginMatchesItsSchemeHostAndPort() throws {
    let origins = try origins(["https://shop.example.com", "http://localhost:8080"])
    XCTAssertTrue(origins.matches(URL(string: "https://shop.example.com/cart?item=1")))
    XCTAssertTrue(origins.matches(URL(string: "https://SHOP.example.com:443/")))
    XCTAssertTrue(origins.matches(URL(string: "http://localhost:8080/")))
    XCTAssertFalse(origins.matches(URL(string: "http://shop.example.com/")))
    XCTAssertFalse(origins.matches(URL(string: "https://shop.example.com:8443/")))
    XCTAssertFalse(origins.matches(URL(string: "https://example.com/")))
    XCTAssertFalse(origins.matches(URL(string: "https://shop.example.com.evil.test/")))
    XCTAssertFalse(origins.matches(URL(string: "http://localhost/")))
    XCTAssertFalse(origins.matches(URL(string: "about:blank")))
    XCTAssertFalse(origins.matches(URL(string: "file:///index.html")))
    XCTAssertFalse(origins.matches(nil))
  }

  func testAStarMatchesSubdomainsAndNotTheHostItself() throws {
    let origins = try origins(["https://*.example.com"])
    XCTAssertTrue(origins.matches(URL(string: "https://shop.example.com/")))
    XCTAssertTrue(origins.matches(URL(string: "https://a.b.example.com/")))
    XCTAssertFalse(origins.matches(URL(string: "https://example.com/")))
    XCTAssertFalse(origins.matches(URL(string: "https://badexample.com/")))
  }

  func testWebKitsOriginWithNoPortIsTheSchemesOwn() throws {
    let origins = try origins(["https://shop.example.com", "http://[::1]:3000"])
    XCTAssertTrue(origins.matches(scheme: "https", host: "shop.example.com", port: 0))
    XCTAssertTrue(origins.matches(scheme: "https", host: "shop.example.com", port: 443))
    XCTAssertFalse(origins.matches(scheme: "https", host: "shop.example.com", port: 8443))
    XCTAssertTrue(origins.matches(scheme: "http", host: "[::1]", port: 3000))
    XCTAssertTrue(origins.matches(scheme: "http", host: "::1", port: 3000))
    XCTAssertFalse(origins.matches(scheme: "", host: "", port: 0))
  }

  func testAListThatIsNoListOfOriginsIsRefused() {
    for list in [
      [], ["*"], ["https://shop.example.com", " * "], ["shop.example.com"],
      ["ftp://shop.example.com"], ["file://"],
      ["https://shop.example.com/path"], ["https://user@shop.example.com"],
      ["https://shop.example.com:0"],
      ["https://shop.example.com:port"], ["https://*"], ["https://shop.*.com"], ["https://"],
      ["https://shop example.com"],
    ] {
      guard case .failure = WebOrigins.parse(list) else {
        XCTFail("\(list) was taken as a list of origins")
        continue
      }
    }
  }

  // MARK: The options a page takes

  func testTheRecordingsOptionsAreWrittenForThePage() throws {
    var options = RecordOptions()
    options.maskAllInputs = false
    options.maskInputOptions = [.email: true, .tel: true, .text: false]
    options.maskTextKeywords = ["Card", "iban"]
    options.maskTextPatterns = [
      try NSRegularExpression(pattern: "\\d{4}", options: [.caseInsensitive])
    ]
    options.blockSelector = ["secret", .regex(try NSRegularExpression(pattern: "^ad-"))]
    options.ignoreSelector = ["search"]
    options.checkoutEveryNth = 200
    options.sampling.scroll = 150
    options.sampling.input = .all
    let page = WebPageOptions.options(options)
    XCTAssertEqual(
      page,
      [
        "maskAllInputs": false,
        "maskInputKinds": ["email", "tel"],
        "maskTextKeywords": ["card", "iban"],
        "maskTextPatterns": [["source": "\\d{4}", "flags": "i"]],
        "blockSelector": ["secret", ["source": "^ad-", "flags": ""]],
        "ignoreSelector": ["search"],
        "maskTextSelector": [],
        "sampling": ["scroll": 150, "input": "all"],
        "checkoutEveryNth": 200,
      ])
    let start = WebPageOptions.start(
      options: page, scriptUrl: "https://cdn.example.com/record.js", scriptIntegrity: "sha384-abc",
      keepDataUrls: true)
    guard case .object(let message)? = JSONValue.parse(start) else {
      return XCTFail("the answer is not JSON")
    }
    XCTAssertEqual(message["t"], "start")
    XCTAssertEqual(message["o"], page)
    XCTAssertEqual(
      message["s"],
      ["url": "https://cdn.example.com/record.js", "integrity": "sha384-abc", "keepDataUrls": true])
  }

  func testFlagsAtTheStartOfARegularExpressionBecomeJavaScriptFlags() throws {
    XCTAssertEqual(
      WebPageOptions.regex(try NSRegularExpression(pattern: "(?i)card")),
      ["source": "card", "flags": "i"])
    XCTAssertEqual(
      WebPageOptions.regex(
        try NSRegularExpression(
          pattern: "(?is)a.b", options: [.anchorsMatchLines, .caseInsensitive])),
      ["source": "a.b", "flags": "ism"]
    )
    // A group that is no list of flags stays in the expression.
    XCTAssertEqual(
      WebPageOptions.regex(try NSRegularExpression(pattern: "(?:a|b)c")),
      ["source": "(?:a|b)c", "flags": ""])
  }

  // MARK: Image addresses

  private func message(_ event: JSONValue) -> String {
    WebPages.eventPrefix + event.json() + "}"
  }

  private func element(
    _ id: Int, _ tag: String, _ attributes: JSONValue, _ children: [JSONValue] = []
  ) -> JSONValue {
    [
      "type": 2, "id": .number(Double(id)), "tagName": .string(tag), "attributes": attributes,
      "childNodes": .array(children),
    ]
  }

  private func snapshot(_ children: [JSONValue]) -> JSONValue {
    [
      "type": 2, "timestamp": 5,
      "data": [
        "node": ["type": 0, "id": 1, "childNodes": .array(children)],
        "initialOffset": ["left": 0, "top": 0],
      ],
    ]
  }

  func testAnEventIsCarriedAsItIsWithTheIdOfItsWebView() {
    let pages = WebPages(transform: nil)
    let event = snapshot([element(2, "img", ["src": "https://shop.example.com/a.png?token=1"])])
    XCTAssertEqual(pages.event(id: 7, message: message(event)), ["id": 7, "event": event])
    XCTAssertEqual(pages.left(id: 7), ["id": 7, "left": true])
    XCTAssertNil(pages.event(id: 7, message: #"{"t":"hello"}"#))
    XCTAssertNil(pages.event(id: 7, message: WebPages.eventPrefix + "not json}"))
    XCTAssertNil(pages.event(id: 7, message: WebPages.eventPrefix + "[1,2]}"))
  }

  func testTheAppsFunctionIsCalledForEveryImageAddressOfASnapshot() {
    let calls = Calls()
    let pages = WebPages(transform: { url, info in
      calls.add("\(url) \(info.kind) \(info.identifier ?? "-")")
      return url.contains("private") ? nil : url.components(separatedBy: "?")[0]
    })
    let event = snapshot([
      element(
        2, "div", ["id": "hero", "src": "https://shop.example.com/not-an-image?x=1"],
        [
          element(
            3, "img",
            [
              "id": "logo", "data-testid": "brand", "src": "https://shop.example.com/a.png?token=1",
              "srcset":
                "https://shop.example.com/a2.png?token=2 2x, https://shop.example.com/private.png 3x",
            ]),
          element(
            4, "VIDEO",
            [
              "poster": "https://shop.example.com/poster.jpg?p=1",
              "src": "https://shop.example.com/film.mp4?f=1",
            ]),
          element(
            5, "image",
            [
              "href": "https://shop.example.com/private.svg",
              "xlink:href": " https://shop.example.com/b.svg?s=1 ",
            ]),
          element(6, "source", ["srcset": "https://shop.example.com/c.webp?c=1"]),
          element(7, "img", ["src": ""]),
        ])
    ])
    let payload = pages.event(id: 3, message: message(event))
    XCTAssertEqual(
      payload,
      [
        "id": 3,
        "event": snapshot([
          element(
            2, "div", ["id": "hero", "src": "https://shop.example.com/not-an-image?x=1"],
            [
              element(
                3, "img",
                [
                  "id": "logo", "data-testid": "brand", "src": "https://shop.example.com/a.png",
                  "srcset": "https://shop.example.com/a2.png 2x",
                ]),
              element(
                4, "VIDEO",
                [
                  "poster": "https://shop.example.com/poster.jpg",
                  "src": "https://shop.example.com/film.mp4?f=1",
                ]),
              element(5, "image", ["href": "", "xlink:href": "https://shop.example.com/b.svg"]),
              element(6, "source", ["srcset": "https://shop.example.com/c.webp"]),
              element(7, "img", ["src": ""]),
            ])
        ]),
      ])
    XCTAssertEqual(
      calls.all.sorted(),
      [
        "https://shop.example.com/a.png?token=1 image brand",
        "https://shop.example.com/a2.png?token=2 image brand",
        "https://shop.example.com/b.svg?s=1 image -",
        "https://shop.example.com/c.webp?c=1 image -",
        "https://shop.example.com/poster.jpg?p=1 image -",
        "https://shop.example.com/private.png image brand",
        "https://shop.example.com/private.svg image -",
      ])
  }

  func testTheAppsFunctionIsCalledForTheImageAddressesOfAChange() {
    let calls = Calls()
    let pages = WebPages(transform: { url, info in
      calls.add("\(url) \(info.identifier ?? "-")")
      return url + "#seen"
    })
    _ = pages.event(
      id: 3,
      message: message(
        snapshot([element(2, "img", ["id": "logo", "src": "https://shop.example.com/a.png"])])))
    calls.clear()

    func mutation(_ data: [String: JSONValue]) -> JSONValue {
      var data = data
      data["source"] = 0
      return ["type": 3, "timestamp": 9, "data": .object(data)]
    }
    // A new element, and a change of an element the page had: its tag is known from the snapshot.
    let change = mutation([
      "adds": [
        [
          "parentId": 1, "nextId": nil,
          "node": element(
            8, "img", ["data-testid": "banner", "src": "https://shop.example.com/b.png"]),
        ]
      ],
      "attributes": [
        [
          "id": 2,
          "attributes": [
            "src": "https://shop.example.com/a2.png",
            "alt": "https://shop.example.com/not-an-address",
          ],
        ]
      ],
      "removes": [], "texts": [],
    ])
    XCTAssertEqual(
      pages.event(id: 3, message: message(change)),
      [
        "id": 3,
        "event": mutation([
          "adds": [
            [
              "parentId": 1, "nextId": nil,
              "node": element(
                8, "img", ["data-testid": "banner", "src": "https://shop.example.com/b.png#seen"]),
            ]
          ],
          "attributes": [
            [
              "id": 2,
              "attributes": [
                "src": "https://shop.example.com/a2.png#seen",
                "alt": "https://shop.example.com/not-an-address",
              ],
            ]
          ],
          "removes": [], "texts": [],
        ]),
      ])
    XCTAssertEqual(
      calls.all.sorted(),
      ["https://shop.example.com/a2.png logo", "https://shop.example.com/b.png banner"])

    // An element that was removed is forgotten, and so is a page that left.
    calls.clear()
    _ = pages.event(
      id: 3,
      message: message(
        mutation([
          "removes": [["parentId": 1, "id": 2]], "adds": [], "attributes": [], "texts": [],
        ])))
    _ = pages.event(
      id: 3,
      message: message(
        mutation([
          "attributes": [["id": 2, "attributes": ["src": "https://shop.example.com/gone.png"]]]
        ])))
    XCTAssertEqual(calls.all, [])
    _ = pages.left(id: 3)
    _ = pages.event(
      id: 3,
      message: message(
        mutation([
          "attributes": [["id": 8, "attributes": ["src": "https://shop.example.com/later.png"]]]
        ])))
    XCTAssertEqual(calls.all, [])
    // Another kind of event is carried as it is.
    let scroll: JSONValue = [
      "type": 3, "timestamp": 9, "data": ["source": 3, "id": 1, "x": 0, "y": 120],
    ]
    XCTAssertEqual(pages.event(id: 3, message: message(scroll)), ["id": 3, "event": scroll])
  }
}

final class Calls: @unchecked Sendable {
  private let lock = NSLock()
  private var items: [String] = []

  func add(_ item: String) {
    lock.lock()
    items.append(item)
    lock.unlock()
  }

  func clear() {
    lock.lock()
    items.removeAll()
    lock.unlock()
  }

  var all: [String] {
    lock.lock()
    defer { lock.unlock() }
    return items
  }
}
