import UIKit
import XCTest
@testable import RRMobileRecorder

/// How the look of a text beyond its font and color is recorded (specs/platforms/ios.md#text, rules 2 to 4
/// and 16 to 18).
final class TextLookTests: XCTestCase {
    private func node() -> Node { Node(id: 1, type: .text, frame: CGRect(x: 0, y: 0, width: 400, height: 21)) }
    private let body = UIFont.systemFont(ofSize: 17)

    private func filled(_ string: NSAttributedString) -> Node {
        let node = node()
        TextReader.fill(node, from: string, lineLimit: nil, rightToLeft: false)
        return node
    }

    func testALineThroughOnePartIsASpanEvenWhenThatPartIsTheLongestRun() {
        let string = NSMutableAttributedString(string: "Normal, struck through, x", attributes: [.font: body])
        string.addAttribute(.strikethroughStyle, value: NSUnderlineStyle.single.rawValue, range: NSRange(location: 8, length: 14))
        let node = filled(string)
        XCTAssertNil(node.style.textDecoration, "the replay cannot take a line away in a span")
        XCTAssertEqual(node.spans?.map(\.json), [["start": 8, "end": 22, "style": ["textDecoration": "line-through"]]])
    }

    func testTheWholeTextKeepsALineEveryPartHas() {
        let string = NSMutableAttributedString(string: "All of it", attributes: [.font: body, .underlineStyle: NSUnderlineStyle.single.rawValue])
        string.addAttribute(.foregroundColor, value: UIColor.red, range: NSRange(location: 0, length: 3))
        let node = filled(string)
        XCTAssertEqual(node.style.textDecoration, "underline")
    }

    func testTrackingAndKerningAreLetterSpacing() {
        let tracked = filled(NSAttributedString(string: "WIDE", attributes: [.font: body, .tracking: 6]))
        XCTAssertEqual(tracked.style.letterSpacing, 6)
        let both = filled(NSAttributedString(string: "WIDE", attributes: [.font: body, .tracking: 2, .kern: 1]))
        XCTAssertEqual(both.style.letterSpacing, 3)
    }

    func testTheStyleAndColorOfALine() {
        var style = Style()
        TextReader.decorations([.underlineStyle: NSUnderlineStyle([.single, .patternDot]).rawValue, .underlineColor: UIColor.red], font: body, into: &style)
        XCTAssertEqual(style.textDecoration, "underline")
        XCTAssertEqual(style.textDecorationStyle, "dotted")
        XCTAssertEqual(style.textDecorationColor, "#ff0000")
        style = Style()
        TextReader.decorations([.strikethroughStyle: NSUnderlineStyle.double.rawValue], font: body, into: &style)
        XCTAssertEqual(style.textDecorationStyle, "double")
        style = Style()
        TextReader.decorations([.underlineStyle: NSUnderlineStyle([.single, .patternDash]).rawValue], font: body, into: &style)
        XCTAssertEqual(style.textDecorationStyle, "dashed")
        style = Style()
        TextReader.decorations([.underlineStyle: NSUnderlineStyle.thick.rawValue], font: body, into: &style)
        XCTAssertNil(style.textDecorationStyle)
        XCTAssertGreaterThanOrEqual(style.textDecorationThickness ?? 0, 2)
    }

    /// Feature spec 008, rules 1 to 3: the shift is a part of the size the letters are drawn at.
    func testARaisedPartIsASpanWithABaselineShiftThatIsAPartOfItsSize() {
        let string = NSMutableAttributedString(string: "x2", attributes: [.font: body])
        string.addAttributes([.baselineOffset: 6, .font: UIFont.systemFont(ofSize: 11)], range: NSRange(location: 1, length: 1))
        let node = filled(string)
        XCTAssertNil(node.style.baselineShift)
        XCTAssertEqual(node.spans?.map(\.json), [["start": 1, "end": 2, "style": ["fontSize": 11, "baselineShift": 0.545]]])
        let lowered = NSMutableAttributedString(string: "H2O", attributes: [.font: body])
        lowered.addAttributes([.baselineOffset: -4, .font: UIFont.systemFont(ofSize: 10)], range: NSRange(location: 1, length: 1))
        XCTAssertEqual(filled(lowered).spans?.map(\.json), [["start": 1, "end": 2, "style": ["fontSize": 10, "baselineShift": -0.4]]])
    }

    /// Feature spec 008: iOS makes a line taller for the letters it shifts, and the text says so.
    func testATextWithAShiftSaysItsLinesGrow() throws {
        let string = NSMutableAttributedString(string: "x2", attributes: [.font: body])
        string.addAttributes([.baselineOffset: 6], range: NSRange(location: 1, length: 1))
        guard case .object(let shifted) = filled(string).json else { return XCTFail("not an object") }
        XCTAssertEqual(shifted["shiftGrowsLines"], true)
        guard case .object(let plain) = filled(NSAttributedString(string: "x2", attributes: [.font: body])).json else { return XCTFail("not an object") }
        XCTAssertNil(plain["shiftGrowsLines"])
    }

    /// Feature spec 008: a whole text that is shifted has the shift in its own style, and no span.
    func testAWholeRaisedTextHasTheShiftInItsOwnStyle() {
        let node = filled(NSAttributedString(string: "Raised", attributes: [.font: UIFont.systemFont(ofSize: 20), .baselineOffset: 5]))
        XCTAssertEqual(node.style.json(), ["fontSize": 20, "baselineShift": 0.25])
        XCTAssertNil(node.spans)
    }

    /// Feature spec 008: with no font there is no size, and no shift is recorded.
    func testAShiftWithNoFontIsLeftOut() {
        XCTAssertNil(TextReader.style(of: [.baselineOffset: 4]).baselineShift)
    }

    func testAnOutlinedTextHasAStrokeAndNoFill() {
        let outlined = TextReader.style(of: [.font: body, .foregroundColor: UIColor.black, .strokeWidth: 3, .strokeColor: UIColor.red])
        XCTAssertEqual(outlined.textStroke, TextStroke(width: 0.51, color: "#ff0000"))
        XCTAssertEqual(outlined.color, "#00000000")
        let filledToo = TextReader.style(of: [.font: body, .foregroundColor: UIColor.black, .strokeWidth: -3])
        XCTAssertEqual(filledToo.textStroke?.color, "#000000")
        XCTAssertEqual(filledToo.color, "#000000")
    }

    func testSlantWidthAndSmallCapitals() {
        XCTAssertEqual(TextReader.style(of: [.font: body, .obliqueness: 0.25]).italic, true)
        let stretched = TextReader.style(of: [.font: body, .expansion: 0.4]).fontStretch ?? 0
        XCTAssertEqual(stretched, 149.2, accuracy: 0.1)
        XCTAssertEqual(TextReader.style(of: [.font: UIFont.systemFont(ofSize: 17, weight: .regular, width: .condensed)]).fontStretch ?? 0, 75, accuracy: 1)
        XCTAssertNil(TextReader.style(of: [.font: body]).fontStretch)
        let features: [[UIFontDescriptor.FeatureKey: Int]] = [[.type: kLowerCaseType, .selector: kLowerCaseSmallCapsSelector]]
        let small = UIFont(descriptor: body.fontDescriptor.addingAttributes([.featureSettings: features]), size: 17)
        XCTAssertEqual(TextReader.style(of: [.font: small]).fontVariant, "small-caps")
    }

    func testAPartDrawnAtATextScaleIsRecordedInTheSmallerFontCoreTextDrawsItIn() {
        let string = NSMutableAttributedString(string: "129.00 EUR", attributes: [.font: body])
        string.addAttribute(TextReader.textScaleKey, value: "NSTextScaleSecondary", range: NSRange(location: 7, length: 3))
        let node = filled(string)
        XCTAssertEqual(node.style.fontSize, 17)
        let euro = node.spans?.first { $0.start == 7 }
        XCTAssertEqual(euro?.end, 10)
        XCTAssertLessThan(euro?.style.fontSize ?? 17, 15)
    }

    func testParagraphSpacingIndentAndTheDistanceBetweenLines() {
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = 12
        paragraph.paragraphSpacing = 16
        paragraph.firstLineHeadIndent = 24
        let style = TextReader.style(of: [.font: body, .paragraphStyle: paragraph])
        XCTAssertEqual(style.lineHeight ?? 0, body.lineHeight + 12, accuracy: 0.01)
        XCTAssertEqual(style.paragraphSpacing, 16)
        XCTAssertEqual(style.textIndent, 24)
        let multiple = NSMutableParagraphStyle()
        multiple.lineHeightMultiple = 1.5
        XCTAssertEqual(TextReader.style(of: [.font: body, .paragraphStyle: multiple]).lineHeight ?? 0, body.lineHeight * 1.5, accuracy: 0.01)
        let json = style.json()
        XCTAssertEqual(json?.object?["paragraphSpacing"], 16)
        XCTAssertEqual(json?.object?["textIndent"], 24)
        XCTAssertNil(style.json(whole: false)?.object?["textIndent"], "never in a span")
    }

    func testPlaceholderBarsArePaintedSpacesOfTheSameLength() {
        let bar = String(String.UnicodeScalarView([TextReader.placeholderBar, TextReader.placeholderBar]))
        let node = node()
        node.text = "Card " + bar
        node.style.color = "#00000029"
        TextReader.bars(node)
        XCTAssertEqual(node.text, "Card \u{2002}\u{200A}\u{2002}\u{200A}")
        XCTAssertEqual(node.text?.utf16.count, ("Card " + bar).utf16.count)
        XCTAssertEqual(node.spans?.map(\.json), [["start": 5, "end": 9, "style": ["backgroundColor": "#00000029"]]])
    }

    func testAOneColorDrawingOfPathsIsAVectorWithItsHolesCutByAnEvenOddClip() throws {
        let description = """
        (display-list
          (layer
            (contents
              (draw
                (clip inverse (CTM [1 0; 0 1; 0 0]) (path "5 5 m 7 5 l 7 7 l 5 7 l h") (transform "translate(0, 0)"))
                (CTM [1 0; 0 1; 0 0])
                (path "0 0 m 10 0 l 10 10 l 0 10 l h")
                (transform "translate(1, 2)")
                (color "rgb(1, 0, 0)")))))
        """
        let picture = try XCTUnwrap(DrawnPaths.picture(description, size: CGSize(width: 12, height: 12)) { $0 })
        XCTAssertEqual(picture.tone.hex, "#ff0000")
        let vector = try XCTUnwrap(picture.vector.object)
        XCTAssertEqual(vector["tint"], "#ff0000")
        let group = try XCTUnwrap(vector["children"]?.array?.first?.object)
        XCTAssertEqual(group["clipRule"], "evenodd")
        XCTAssertTrue(group["clip"]?.string?.hasSuffix("M5 5L7 5L7 7L5 7Z") ?? false, "\(String(describing: group["clip"]))")
        let path = try XCTUnwrap(group["children"]?.array?.first?.object)
        XCTAssertEqual(path["d"], "M1 2L11 2L11 12L1 12Z")
        XCTAssertEqual(path["fill"], "#ff0000")
        // Two colors, or anything else drawn, is not read.
        XCTAssertNil(DrawnPaths.picture(description.replacingOccurrences(of: "(color", with: "(font \"x\") (color"), size: CGSize(width: 12, height: 12)) { $0 })
    }

    func testLettersCutFromAGradientAreATextFilledWithIt() throws {
        let fill = Node(id: 2, type: .view, frame: CGRect(x: 0, y: 0, width: 200, height: 20))
        fill.style.backgroundGradient = Gradient(
            linear: true, stops: [GradientStop(offset: 0, color: "#ff4b1f"), GradientStop(offset: 1, color: "#121212")],
            from: CGPoint(x: 0, y: 0.5), to: CGPoint(x: 1, y: 0.5)
        )
        let letters = Node(id: 3, type: .text, frame: CGRect(x: 0, y: 0, width: 100, height: 20))
        letters.text = "Gradient"
        letters.style.color = "#000000"
        let wrapper = Node(id: 4, type: .view, frame: CGRect(x: 50, y: 0, width: 100, height: 20))
        wrapper.children = [letters]
        let texts = try XCTUnwrap(TreeReader.filledLetters(content: [fill], mask: [wrapper]))
        XCTAssertEqual(texts.count, 1)
        XCTAssertEqual(texts[0].frame.minX, 50)
        XCTAssertEqual(texts[0].style.color, "#ff4b1f")
        // The gradient spans the fill's box: from 50 points before the text's box to 50 points after it.
        XCTAssertEqual(texts[0].style.colorGradient?.from, CGPoint(x: -0.5, y: 0.5))
        XCTAssertEqual(texts[0].style.colorGradient?.to, CGPoint(x: 1.5, y: 0.5))
        // A mask that draws anything but letters is not read so.
        let picture = Node(id: 5, type: .image, frame: CGRect(x: 0, y: 0, width: 10, height: 10))
        XCTAssertNil(TreeReader.filledLetters(content: [fill], mask: [picture]))
    }

    func testATextViewDrawsItsLinksInItsLinkAttributes() {
        let view = UITextView()
        view.linkTextAttributes = [.foregroundColor: UIColor.red]
        let string = NSMutableAttributedString(string: "Read the guide", attributes: [.font: body])
        string.addAttribute(.link, value: URL(string: "https://example.com")!, range: NSRange(location: 9, length: 5))
        let shown = TreeReader.withLinkLook(string, of: view)
        XCTAssertEqual(shown.attribute(.foregroundColor, at: 10, effectiveRange: nil) as? UIColor, .red)
        XCTAssertNil(shown.attribute(.foregroundColor, at: 2, effectiveRange: nil))
    }

    func testAScrollingViewsContentReachesIntoItsInsets() {
        let scroll = UIScrollView(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.contentSize = CGSize(width: 400, height: 3000)
        scroll.contentInset = UIEdgeInsets(top: 10, left: 0, bottom: 66, right: 0)
        XCTAssertEqual(TreeReader.contentSize(of: scroll), CGSize(width: 400, height: 3076))
        let node = Node(id: 1, type: .view, frame: scroll.frame)
        node.scroll = .zero
        node.contentSize = TreeReader.contentSize(of: scroll)
        XCTAssertEqual(node.properties["contentHeight"], 3076)
        XCTAssertEqual(node.properties["contentWidth"], 400)
    }
}

private extension JSONValue {
    var object: [String: JSONValue]? {
        if case .object(let value) = self { return value }
        return nil
    }

    var array: [JSONValue]? {
        if case .array(let value) = self { return value }
        return nil
    }

    var string: String? {
        if case .string(let value) = self { return value }
        return nil
    }
}
