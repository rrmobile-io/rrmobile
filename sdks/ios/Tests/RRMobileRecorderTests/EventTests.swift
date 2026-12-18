import XCTest
@testable import RRMobileRecorder

final class EventTests: XCTestCase {
    func testAnEventIsWrittenAsTheFormatSays() {
        let event = Event(type: 5, data: ["tag": "cart", "payload": ["count": 2, "price": 9.5, "ok": true, "none": .null]], timestamp: 1_700_000_000_123)
        XCTAssertEqual(
            event.json(),
            #"{"type":5,"data":{"payload":{"count":2,"none":null,"ok":true,"price":9.5},"tag":"cart"},"timestamp":1700000000123}"#
        )
    }

    func testStringsAreEscaped() {
        XCTAssertEqual(JSONValue.string("a\"b\\c\n\u{01}\u{2028}").json(), #""a\"b\\c\n\u0001\u2028""#)
    }

    func testANumberThatIsNoNumberIsNull() {
        XCTAssertEqual(JSONValue.number(.nan).json(), "null")
        XCTAssertEqual(JSONValue.array([1, -0.5, 3e20]).json().hasPrefix("[1,-0.5,"), true)
    }

    func testTheOutputIsJSON() throws {
        let node = Node(id: 7, type: .text, frame: CGRect(x: 1.26, y: 2, width: 30.04, height: 10))
        node.text = "Line \"one\"\nline two"
        node.lineBreaks = [11]
        let data = Data(node.json.json().utf8)
        let parsed = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(parsed["text"] as? String, "Line \"one\"\nline two")
        XCTAssertEqual(parsed["x"] as? Double, 1.3)
        XCTAssertEqual(parsed["width"] as? Double, 30)
        XCTAssertEqual(parsed["lineBreaks"] as? [Int], [11])
    }

    func testATextOnOneLineWritesAnEmptyListOfLineBreaks() throws {
        let node = Node(id: 7, type: .text, frame: CGRect(x: 0, y: 0, width: 67, height: 64))
        node.text = "One line."
        // No list: the lines are not known, and nothing is written.
        XCTAssertFalse(node.json.json().contains("lineBreaks"))
        node.lineBreaks = []
        XCTAssertTrue(node.json.json().contains(#""lineBreaks":[]"#))
    }
}
