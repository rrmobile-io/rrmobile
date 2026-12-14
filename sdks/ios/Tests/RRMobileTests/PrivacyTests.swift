import XCTest
@testable import RRMobile

final class PrivacyTests: XCTestCase {
    private func text(_ text: String, identifier: String? = nil) -> Node {
        let node = Node(id: 2, type: .text, frame: CGRect(x: 0, y: 0, width: 100, height: 20))
        node.text = text
        node.identifier = identifier
        return node
    }

    private func input(_ value: String, kind: InputKind = .text, password: Bool = false) -> Node {
        let node = Node(id: 3, type: .input, frame: CGRect(x: 0, y: 0, width: 100, height: 20))
        node.value = value
        node.inputKind = kind
        node.isPassword = password
        return node
    }

    func testWordsOfAnIdentifier() {
        XCTAssertEqual(Privacy.words(of: "cardNumber"), ["card", "number"])
        XCTAssertEqual(Privacy.words(of: "user_email-2"), ["user", "email", "2"])
        XCTAssertEqual(Privacy.words(of: "IBAN42code"), ["iban", "42", "code"])
        XCTAssertEqual(Privacy.words(of: ""), [])
    }

    func testTextIsMaskedCharacterByCharacter() {
        XCTAssertEqual(Privacy.maskText("Hi there\n42"), "** *****\n**")
        // A character of two UTF-16 units keeps its length, so line breaks and spans still fit.
        XCTAssertEqual(Privacy.maskText("a😀").utf16.count, "a😀".utf16.count)
        XCTAssertEqual(Privacy.maskInput("abc😀"), "****")
    }

    func testInputsAreMaskedUnlessTurnedOff() {
        let masked = input("hello")
        Privacy(options: RecordOptions()).apply(to: masked)
        XCTAssertEqual(masked.value, "*****")
        XCTAssertTrue(masked.masked)

        var options = RecordOptions()
        options.maskAllInputs = false
        let plain = input("hello")
        Privacy(options: options).apply(to: plain)
        XCTAssertEqual(plain.value, "hello")
        XCTAssertFalse(plain.masked)

        options.maskInputOptions = [.email: true]
        let email = input("a@b.co", kind: .email)
        Privacy(options: options).apply(to: email)
        XCTAssertEqual(email.value, "******")
    }

    func testAPasswordIsAlwaysMasked() {
        var options = RecordOptions()
        options.maskAllInputs = false
        let password = input("secret", password: true)
        password.maskDecision = false
        Privacy(options: options).apply(to: password)
        XCTAssertEqual(password.value, "******")
        XCTAssertEqual(password.json, [
            "id": 3, "type": "input", "x": 0, "y": 0, "width": 100, "height": 20,
            "inputType": "password", "value": "******", "masked": true,
        ])
    }

    func testAKeywordInTheIdentifierMasksTheText() {
        let node = text("4111 1111", identifier: "cardNumberLabel")
        Privacy(options: RecordOptions()).apply(to: node)
        XCTAssertEqual(node.text, "**** ****")
        XCTAssertTrue(node.masked)

        let other = text("Discard", identifier: "discardButton")
        Privacy(options: RecordOptions()).apply(to: other)
        XCTAssertEqual(other.text, "Discard")
    }

    func testAPatternInTheTextMasksTheWholeText() {
        let node = text("Write to someone@example.com today")
        Privacy(options: RecordOptions()).apply(to: node)
        XCTAssertEqual(node.text, "***** ** ******************* *****")

        let plain = text("Nothing to hide here")
        Privacy(options: RecordOptions()).apply(to: plain)
        XCTAssertEqual(plain.text, "Nothing to hide here")
        XCTAssertFalse(plain.masked)
    }

    func testAMarkAroundTheTextDecides() {
        let masked = text("Plain words")
        masked.maskDecision = true
        Privacy(options: RecordOptions()).apply(to: masked)
        XCTAssertEqual(masked.text, "***** *****")

        let unmasked = text("someone@example.com")
        unmasked.maskDecision = false
        Privacy(options: RecordOptions()).apply(to: unmasked)
        XCTAssertEqual(unmasked.text, "someone@example.com")
    }

    func testAMaskOfAnotherLengthDropsLineBreaksAndSpans() {
        var options = RecordOptions()
        options.maskTextFn = { _, _ in "hidden" }
        let node = text("A long text on two lines")
        node.maskDecision = true
        node.lineBreaks = [12]
        node.spans = [Span(start: 0, end: 1, style: Style())]
        Privacy(options: options).apply(to: node)
        XCTAssertEqual(node.text, "hidden")
        XCTAssertNil(node.lineBreaks)
        XCTAssertNil(node.spans)
    }

    func testChildrenAreMasked() {
        let root = Node(id: 1, type: .root, frame: CGRect(x: 0, y: 0, width: 300, height: 600))
        let child = input("abc")
        root.children = [child]
        Privacy(options: RecordOptions()).apply(to: root)
        XCTAssertEqual(child.value, "***")
    }
}
