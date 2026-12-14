import XCTest
import UIKit
@testable import RRMobile

final class TextReaderTests: XCTestCase {
    private func node(width: CGFloat, height: CGFloat) -> Node {
        Node(id: 2, type: .text, frame: CGRect(x: 0, y: 0, width: width, height: height))
    }

    func testTheSystemFontIsRecordedByItsKind() {
        XCTAssertEqual(TextReader.family(of: .systemFont(ofSize: 17)), "sans-serif")
        XCTAssertEqual(TextReader.family(of: .monospacedSystemFont(ofSize: 17, weight: .regular)), "monospace")
        let serif = UIFont.systemFont(ofSize: 17).fontDescriptor.withDesign(.serif).map { UIFont(descriptor: $0, size: 17) }
        XCTAssertEqual(serif.map(TextReader.family), "serif")
        XCTAssertEqual(TextReader.family(of: UIFont(name: "Courier", size: 12)!), "Courier")
    }

    func testWeights() {
        var style = Style()
        TextReader.apply(.systemFont(ofSize: 20, weight: .bold), to: &style)
        XCTAssertEqual(style.fontWeight, 700)
        XCTAssertEqual(style.fontSize, 20)
        TextReader.apply(.systemFont(ofSize: 20, weight: .regular), to: &style)
        XCTAssertEqual(style.fontWeight, 400)
        TextReader.apply(.systemFont(ofSize: 20, weight: .semibold), to: &style)
        XCTAssertEqual(style.fontWeight, 600)
        TextReader.apply(.systemFont(ofSize: 20, weight: .medium), to: &style)
        XCTAssertEqual(style.fontWeight, 500)
        TextReader.apply(.systemFont(ofSize: 20, weight: .light), to: &style)
        XCTAssertEqual(style.fontWeight, 300)
        TextReader.apply(.systemFont(ofSize: 20, weight: .heavy), to: &style)
        XCTAssertEqual(style.fontWeight, 800)
    }

    func testARunThatDiffersIsASpan() {
        let string = NSMutableAttributedString(
            string: "Plain and bold",
            attributes: [.font: UIFont.systemFont(ofSize: 16), .foregroundColor: UIColor(red: 0, green: 0, blue: 1, alpha: 1)]
        )
        string.addAttribute(.font, value: UIFont.systemFont(ofSize: 16, weight: .bold), range: NSRange(location: 10, length: 4))
        let node = node(width: 300, height: 20)
        TextReader.fill(node, from: string, lineLimit: nil, rightToLeft: false)
        XCTAssertEqual(node.text, "Plain and bold")
        XCTAssertEqual(node.style.color, "#0000ff")
        XCTAssertEqual(node.style.fontSize, 16)
        XCTAssertEqual(node.style.fontWeight, 400)
        XCTAssertEqual(node.style.textAlign, "left")
        XCTAssertEqual(node.spans?.map(\.json), [["start": 10, "end": 14, "style": ["fontWeight": 700]]])
        XCTAssertNil(node.lineBreaks)
    }

    func testAlignment() {
        let string = NSAttributedString(string: "Text", attributes: [.font: UIFont.systemFont(ofSize: 16)])
        let natural = node(width: 300, height: 20)
        TextReader.fill(natural, from: string, lineLimit: nil, rightToLeft: true)
        XCTAssertEqual(natural.style.textAlign, "right")
        let centered = node(width: 300, height: 20)
        TextReader.fill(centered, from: string, lineLimit: nil, rightToLeft: false, alignment: .center)
        XCTAssertEqual(centered.style.textAlign, "center")
    }

    func testLineBreaksAreFoundByLayingTheTextOutAgain() {
        let text = "one two three four five six seven eight nine ten eleven twelve"
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineBreakMode = .byTruncatingTail
        let string = NSAttributedString(string: text, attributes: [.font: UIFont.systemFont(ofSize: 17), .paragraphStyle: paragraph])
        let breaks = TextReader.lineBreaks(of: string, width: 150, height: 80, lineLimit: nil)
        let found = try? XCTUnwrap(breaks)
        XCTAssertNotNil(found)
        // Every line begins at the start of a word.
        for offset in found ?? [] {
            let index = text.index(text.startIndex, offsetBy: offset)
            XCTAssertEqual(text[text.index(before: index)], " ")
        }
        XCTAssertNil(TextReader.lineBreaks(of: string, width: 1000, height: 20, lineLimit: nil))
        XCTAssertNil(TextReader.lineBreaks(of: string, width: 150, height: 80, lineLimit: 1))
        // The text was cut short at two lines: where is not known, so no line breaks are recorded.
        XCTAssertNil(TextReader.lineBreaks(of: string, width: 80, height: 41, lineLimit: 2))
    }

    func testANewlineIsALineBreak() {
        let string = NSAttributedString(string: "one\ntwo", attributes: [.font: UIFont.systemFont(ofSize: 17)])
        XCTAssertEqual(TextReader.lineBreaks(of: string, width: 200, height: 41, lineLimit: nil), [4])
    }
}
