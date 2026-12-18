import XCTest
import UIKit
@testable import RRMobileRecorder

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
        XCTAssertEqual(node.lineBreaks, [], "one line, and the lines were read")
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
        let shown = TextReader.shown(string, width: 150, height: 80, lineLimit: nil)
        XCTAssertEqual(shown.string.string, text, "the whole text fits")
        let found = try? XCTUnwrap(shown.lineBreaks)
        XCTAssertNotNil(found)
        // Every line begins at the start of a word.
        for offset in found ?? [] {
            let index = text.index(text.startIndex, offsetBy: offset)
            XCTAssertEqual(text[text.index(before: index)], " ")
        }
        XCTAssertEqual(TextReader.shown(string, width: 1000, height: 20, lineLimit: nil).lineBreaks, [])
    }

    func testATextOnOneLineHasAnEmptyListOfLineBreaksInABoxOfAnyHeight() {
        let string = NSAttributedString(string: "One line.", attributes: [.font: UIFont.systemFont(ofSize: 17)])
        // A box with room for three lines: the text is still on one.
        XCTAssertEqual(TextReader.shown(string, width: 80, height: 64, lineLimit: 3).lineBreaks, [])
        XCTAssertEqual(TextReader.shown(string, width: 80, height: 64, lineLimit: 3, fit: TextReader.Fit(measured: true, cut: false)).lineBreaks, [])
        XCTAssertEqual(TextReader.shown(string, width: 80, height: 21, lineLimit: 1, fit: TextReader.Fit(cut: false)).lineBreaks, [])
        XCTAssertEqual(TextReader.shown(NSAttributedString(string: "1"), width: 80, height: 64, lineLimit: nil).lineBreaks, [])
        // A text that could not be laid out has no list: its lines are not known.
        XCTAssertNil(TextReader.shown(string, width: 0, height: 64, lineLimit: nil).lineBreaks)
    }

    func testANewlineIsALineBreak() {
        let string = NSAttributedString(string: "one\ntwo", attributes: [.font: UIFont.systemFont(ofSize: 17)])
        XCTAssertEqual(TextReader.shown(string, width: 200, height: 41, lineLimit: nil).lineBreaks, [4])
    }

    // MARK: A text that is cut short

    private let sentence = "The court sneaker returns in full-grain leather with a stitched cupsole, a padded collar and waxed cotton laces."
    private let font = UIFont.systemFont(ofSize: 17)

    private func string(_ text: String, cut mode: NSLineBreakMode = .byTruncatingTail) -> NSAttributedString {
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineBreakMode = mode
        return NSAttributedString(string: text, attributes: [.font: font, .paragraphStyle: paragraph])
    }

    private func width(_ text: String) -> CGFloat {
        (text as NSString).size(withAttributes: [.font: font]).width
    }

    func testATextCutAtItsEndEndsWithAnEllipsis() throws {
        let shown = TextReader.shown(string(sentence), width: 300, height: 21, lineLimit: 1)
        let text = shown.string.string
        XCTAssertTrue(text.hasSuffix("\u{2026}"))
        let kept = String(text.dropLast())
        XCTAssertTrue(sentence.hasPrefix(kept))
        XCTAssertNotEqual(kept.last, " ", "no white space before the ellipsis")
        XCTAssertEqual(shown.lineBreaks, [])
        XCTAssertFalse(shown.clipped)
        // It is the longest text that fits the line.
        XCTAssertLessThanOrEqual(width(text), 300.5)
        let next = sentence.prefix(kept.count + 2).trimmingCharacters(in: .whitespaces) + "\u{2026}"
        XCTAssertGreaterThan(width(next), 300)
        // The ellipsis has the style of the letters before it.
        XCTAssertEqual(shown.string.attribute(.font, at: shown.string.length - 1, effectiveRange: nil) as? UIFont, font)
    }

    func testATextCutAtItsStartOrInItsMiddleKeepsItsEnd() {
        let head = TextReader.shown(string(sentence, cut: .byTruncatingHead), width: 300, height: 21, lineLimit: 1).string.string
        XCTAssertTrue(head.hasPrefix("\u{2026}"))
        XCTAssertTrue(sentence.hasSuffix(String(head.dropFirst())))
        XCTAssertLessThanOrEqual(width(head), 300.5)

        let middle = TextReader.shown(string(sentence, cut: .byTruncatingMiddle), width: 300, height: 21, lineLimit: 1).string.string
        let parts = middle.components(separatedBy: "\u{2026}")
        XCTAssertEqual(parts.count, 2)
        XCTAssertFalse(parts[0].isEmpty)
        XCTAssertFalse(parts[1].isEmpty)
        XCTAssertTrue(sentence.hasPrefix(parts[0]))
        XCTAssertTrue(sentence.hasSuffix(parts[1]))
        XCTAssertLessThanOrEqual(width(middle), 300.5)
    }

    func testATextCutAfterSomeLinesKeepsTheBreaksOfTheLinesBefore() throws {
        let whole = TextReader.shown(string(sentence), width: 300, height: 200, lineLimit: nil)
        let breaks = try XCTUnwrap(whole.lineBreaks)
        XCTAssertGreaterThan(breaks.count, 1, "the sentence takes three lines or more")

        let limited = TextReader.shown(string(sentence), width: 300, height: 200, lineLimit: 2)
        XCTAssertEqual(limited.lineBreaks, [breaks[0]])
        XCTAssertTrue(limited.string.string.hasSuffix("\u{2026}"))
        XCTAssertTrue(sentence.hasPrefix(String(limited.string.string.dropLast())))
        XCTAssertGreaterThan(limited.string.length, breaks[0] + 2)
        // The last line is cut inside a word, so it may hold more letters than the line that wraps.
        XCTAssertLessThan(limited.string.length, breaks[1] + 16)

        // A box with room for two lines only cuts the text the same way.
        let low = TextReader.shown(string(sentence), width: 300, height: 42, lineLimit: nil)
        XCTAssertEqual(low.string.string, limited.string.string)
        XCTAssertEqual(low.lineBreaks, limited.lineBreaks)
        // A view that scrolls what does not fit its height shows the whole text.
        let scrolled = TextReader.shown(string(sentence), width: 300, height: 42, lineLimit: nil, fit: TextReader.Fit(cutsAtHeight: false))
        XCTAssertEqual(scrolled.string.string, sentence)
        XCTAssertEqual(scrolled.lineBreaks, breaks)
    }

    func testATextCutWithNoEllipsisKeepsItsLettersAndIsClipped() {
        for mode in [NSLineBreakMode.byClipping, .byWordWrapping, .byCharWrapping] {
            let shown = TextReader.shown(string(sentence, cut: mode), width: 300, height: 21, lineLimit: 1)
            XCTAssertEqual(shown.string.string, sentence)
            XCTAssertTrue(shown.clipped)
            XCTAssertNil(shown.lineBreaks)
        }
        // What the view says about how it cuts comes before what the string says.
        let shown = TextReader.shown(string(sentence, cut: .byClipping), width: 300, height: 21, lineLimit: 1, fit: TextReader.Fit(truncation: .byTruncatingTail))
        XCTAssertTrue(shown.string.string.hasSuffix("\u{2026}"))
    }

    func testATextTheViewSaysIsWholeIsNotCut() {
        let shown = TextReader.shown(string(sentence), width: 300, height: 21, lineLimit: 1, fit: TextReader.Fit(cut: false))
        XCTAssertEqual(shown.string.string, sentence)
        XCTAssertFalse(shown.clipped)
        XCTAssertEqual(shown.lineBreaks, [], "one line is allowed, so it was on one line")
        // Where the layout here takes more lines than the view allows, it differs from the screen's: the lines are not known.
        let unknown = TextReader.shown(string(sentence), width: 100, height: 60, lineLimit: 2, fit: TextReader.Fit(cut: false))
        XCTAssertEqual(unknown.string.string, sentence)
        XCTAssertNil(unknown.lineBreaks)
    }

    func testAParagraphThatFitsItsLineIsCutWhenMoreFollows() {
        let shown = TextReader.shown(string("First line\nSecond line"), width: 300, height: 21, lineLimit: 1)
        XCTAssertEqual(shown.string.string, "First line\u{2026}")
    }

    func testTheSpansOfACutTextPointIntoTheTextThatWasShown() throws {
        let text = NSMutableAttributedString(attributedString: string(sentence))
        text.addAttribute(.font, value: UIFont.boldSystemFont(ofSize: 17), range: NSRange(location: 4, length: 5))
        text.addAttribute(.font, value: UIFont.boldSystemFont(ofSize: 17), range: NSRange(location: 100, length: 5))
        let node = Node(id: 1, type: .text, frame: CGRect(x: 0, y: 0, width: 300, height: 21))
        TextReader.fill(node, from: text, lineLimit: 1, rightToLeft: false)
        let shown = try XCTUnwrap(node.text)
        XCTAssertTrue(shown.hasSuffix("\u{2026}"))
        let spans = try XCTUnwrap(node.spans)
        XCTAssertEqual(spans.count, 1, "the span in the part that was cut is gone")
        XCTAssertEqual(spans[0].start, 4)
        XCTAssertEqual(spans[0].end, 9)
        XCTAssertNotEqual(node.style.clip, true)
    }

    func testATextThatStaysIsLaidOutOnce() {
        let cache = TextReader.Cache()
        let mutable = NSMutableAttributedString(attributedString: string(sentence))
        let first = cache.shown(mutable, width: 300, height: 21, lineLimit: 1, fit: TextReader.Fit())
        let again = cache.shown(string(sentence), width: 300, height: 21, lineLimit: 1, fit: TextReader.Fit())
        XCTAssertTrue(first.string === again.string, "an equal text in an equal box is the one kept")
        // A string its owner changes later is a new text.
        mutable.replaceCharacters(in: NSRange(location: 0, length: 3), with: "A")
        let changed = cache.shown(mutable, width: 300, height: 21, lineLimit: 1, fit: TextReader.Fit())
        XCTAssertTrue(changed.string.string.hasPrefix("A court"))
        XCTAssertNotEqual(cache.shown(string(sentence), width: 200, height: 21, lineLimit: 1, fit: TextReader.Fit()).string.string, first.string.string)
    }
}
