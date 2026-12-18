import SwiftUI
import XCTest
@testable import RRMobileRecorder

/// A text that does not fit its box is recorded as the screen showed it: at the size it was drawn at when
/// it shrinks to fit, and cut short with its ellipsis when it is cut (specs/platforms/ios.md#text).
@MainActor
final class FittedTextTests: XCTestCase {
    private var windows: [UIWindow] = []

    override func tearDown() {
        windows.forEach { $0.isHidden = true }
        windows = []
        super.tearDown()
    }

    /// Puts a SwiftUI view on a window and reads it once SwiftUI has drawn the text "ready".
    private func read<Screen: View>(_ screen: Screen) throws -> Node {
        let host = UIHostingController(rootView: VStack(alignment: .leading, spacing: 8) {
            Text("ready")
            screen
        })
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = host
        window.isHidden = false
        window.layoutIfNeeded()
        windows.append(window)
        let reader = TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
        var root: Node?
        for _ in 0..<40 {
            RunLoop.main.run(until: Date().addingTimeInterval(0.05))
            root = try reader.view(window, at: .zero, context: .init(), collapse: false)
            if let root, all(in: root).contains(where: { $0.text == "ready" }) { break }
        }
        let read = try XCTUnwrap(root)
        try XCTSkipUnless(all(in: read).contains { $0.text == "ready" }, "SwiftUI draws nothing in a test with no app around it")
        return read
    }

    private func all(in node: Node) -> [Node] {
        [node] + node.children.flatMap(all)
    }

    private func text(_ text: String, in root: Node) throws -> Node {
        try XCTUnwrap(all(in: root).first { $0.type == .text && $0.text == text })
    }

    private func fitted(_ text: String, size: CGFloat = 40) -> some View {
        Text(text).font(.system(size: size)).lineLimit(1).minimumScaleFactor(0.2)
    }

    func testATextThatShrinksToFitHasTheSizeItWasDrawnAt() throws {
        let root = try read(VStack(alignment: .leading) {
            fitted("Sized to fit").frame(width: 360, height: 56, alignment: .leading)
            fitted("Sized to fit a box").frame(width: 120, height: 56, alignment: .leading)
        })
        // There is room for the first at the size the app set.
        XCTAssertEqual(try text("Sized to fit", in: root).style.fontSize, 40)
        let small = try text("Sized to fit a box", in: root)
        let size = try XCTUnwrap(small.style.fontSize)
        XCTAssertLessThan(size, 30)
        XCTAssertGreaterThanOrEqual(size, 8, "never under the smallest scale the app allows")
        XCTAssertLessThanOrEqual(small.frame.width, 120.5)
        // The text as it is recorded fits the box it was drawn in.
        let font = UIFont.systemFont(ofSize: size)
        let width = ("Sized to fit a box" as NSString).size(withAttributes: [.font: font]).width
        XCTAssertEqual(width, small.frame.width, accuracy: 3)
    }

    func testATextThatCannotShrinkEnoughStopsAtItsSmallestScale() throws {
        let root = try read(
            Text("A sentence that is far too long for its box").font(.system(size: 40)).lineLimit(1).minimumScaleFactor(0.5)
                .frame(width: 100, height: 56, alignment: .leading)
        )
        let node = try XCTUnwrap(all(in: root).first { $0.type == .text && ($0.text ?? "").hasPrefix("A sen") })
        XCTAssertEqual(try XCTUnwrap(node.style.fontSize), 20, accuracy: 0.1)
    }

    func testATextThatMayNotShrinkKeepsItsSize() throws {
        let root = try read(Text("Kept at its size").font(.system(size: 40)).lineLimit(1).frame(width: 100, height: 56, alignment: .leading))
        // It is cut short instead.
        let node = try XCTUnwrap(all(in: root).first { $0.type == .text && ($0.text ?? "").hasPrefix("Ke") })
        XCTAssertEqual(node.style.fontSize, 40)
        XCTAssertTrue((node.text ?? "").hasSuffix("\u{2026}"))
    }

    func testEveryStyleOfAShrunkTextIsScaled() throws {
        let string = NSMutableAttributedString(string: "Big small", attributes: [.font: UIFont.boldSystemFont(ofSize: 40), .kern: 2])
        string.addAttribute(.font, value: UIFont.systemFont(ofSize: 20), range: NSRange(location: 4, length: 5))
        let paragraph = NSMutableParagraphStyle()
        paragraph.minimumLineHeight = 48
        paragraph.maximumLineHeight = 48
        string.addAttribute(.paragraphStyle, value: paragraph, range: NSRange(location: 0, length: string.length))

        let node = Node(id: 1, type: .text, frame: CGRect(x: 0, y: 0, width: 200, height: 24))
        TextReader.fill(node, from: TextReader.scaled(string, by: 0.5), lineLimit: 1, rightToLeft: false)
        XCTAssertEqual(node.text, "Big small")
        XCTAssertEqual(node.style.fontSize, 10, "the longest run, at half its size")
        XCTAssertEqual(node.style.letterSpacing, 1)
        XCTAssertEqual(node.style.lineHeight, 24)
        XCTAssertEqual(node.spans?.first?.style.fontSize, 20)
        let bold = TextReader.style(of: [.font: UIFont.boldSystemFont(ofSize: 40)]).fontWeight
        XCTAssertEqual(node.spans?.first?.style.fontWeight, bold, "the weight stays")
        // A scale of 1, and one that is no scale, change nothing.
        XCTAssertTrue(TextReader.scaled(string, by: 1) === string)
        XCTAssertTrue(TextReader.scaled(string, by: 0) === string)
        XCTAssertTrue(TextReader.scaled(string, by: .nan) === string)
    }

    func testAScaleIsReadOnlyFromATextThatMayShrink() {
        struct Measured { let size: CGSize; let scale: CGFloat }
        struct Cache { let minScaleFactor: CGFloat; let entries: [(CGSize, Measured)] }
        struct Drawing { let cache: Cache }
        struct Content { let text: Drawing }
        func item(least: CGFloat, _ entries: [(CGSize, Measured)]) -> (Content, CGSize) {
            (Content(text: Drawing(cache: Cache(minScaleFactor: least, entries: entries))), .zero)
        }
        let box = CGSize(width: 120, height: 32)
        let fits = Measured(size: box, scale: 0.66)
        let other = Measured(size: CGSize(width: 300, height: 48), scale: 1)
        XCTAssertEqual(TreeReader.textScale(item(least: 0.2, [(box, fits)]), size: box), 0.66)
        XCTAssertEqual(TreeReader.textScale(item(least: 0.2, [(box, other), (box, fits)]), size: box), 0.66, "the measurement of the box it was drawn in")
        XCTAssertNil(TreeReader.textScale(item(least: 0.2, [(box, other), (box, fits)]), size: CGSize(width: 50, height: 50)), "two scales, and none for this box")
        XCTAssertNil(TreeReader.textScale(item(least: 1, [(box, fits)]), size: box), "a text that may not shrink")
        XCTAssertNil(TreeReader.textScale(item(least: 0.2, [(box, other)]), size: other.size), "drawn at its own size")
        XCTAssertNil(TreeReader.textScale(item(least: 0.2, []), size: box))
        XCTAssertEqual(TreeReader.textScale(item(least: 0.8, [(box, fits)]), size: box), 0.8, "never under the smallest scale")
        XCTAssertNil(TreeReader.textScale("not a text", size: box))
    }

    // MARK: A text that is cut short

    private let sentence = "The court sneaker returns in full-grain leather with a stitched cupsole, a padded collar and waxed cotton laces."

    private func texts(in root: Node) -> [Node] {
        all(in: root).filter { $0.type == .text && $0.text != "ready" }
    }

    func testASwiftUITextIsCutWhereTheScreenCutIt() throws {
        let root = try read(VStack(alignment: .leading) {
            Text(sentence).lineLimit(1).frame(width: 300, alignment: .leading)
            Text(sentence).lineLimit(1).truncationMode(.head).frame(width: 300, alignment: .leading)
            Text(sentence).lineLimit(1).truncationMode(.middle).frame(width: 300, alignment: .leading)
            Text(sentence).lineLimit(2).frame(width: 300, alignment: .leading)
            Text(sentence).frame(width: 300, alignment: .leading)
            Text("Short").lineLimit(1).frame(width: 300, alignment: .leading)
        })
        let found = texts(in: root)
        XCTAssertEqual(found.count, 6)
        let end = try XCTUnwrap(found[0].text)
        XCTAssertTrue(end.hasSuffix("\u{2026}"))
        XCTAssertTrue(sentence.hasPrefix(String(end.dropLast())))
        XCTAssertGreaterThan(end.count, 20)
        XCTAssertEqual(found[0].lineBreaks, [])

        let start = try XCTUnwrap(found[1].text)
        XCTAssertTrue(start.hasPrefix("\u{2026}"))
        XCTAssertTrue(sentence.hasSuffix(String(start.dropFirst())))

        let middle = try XCTUnwrap(found[2].text).components(separatedBy: "\u{2026}")
        XCTAssertEqual(middle.count, 2)
        XCTAssertTrue(sentence.hasPrefix(middle[0]) && !middle[0].isEmpty)
        XCTAssertTrue(sentence.hasSuffix(middle[1]) && !middle[1].isEmpty)

        let two = try XCTUnwrap(found[3].text)
        XCTAssertTrue(two.hasSuffix("\u{2026}"))
        XCTAssertEqual(found[3].lineBreaks?.count, 1)
        XCTAssertGreaterThan(two.count, end.count)

        XCTAssertEqual(found[4].text, sentence)
        XCTAssertGreaterThan(found[4].lineBreaks?.count ?? 0, 1)
        XCTAssertEqual(found[5].text, "Short")
    }

    func testATextWhoseLettersMoveCloserShowsMoreOfThem() throws {
        let root = try read(VStack(alignment: .leading) {
            Text("Tightened to fit the box").lineLimit(1).allowsTightening(false).frame(width: 170, alignment: .leading)
            Text("Tightened to fit the box").lineLimit(1).allowsTightening(true).frame(width: 170, alignment: .leading)
            Text("Tightened to fit the box").lineLimit(1).allowsTightening(true).frame(width: 300, alignment: .leading)
        })
        let found = texts(in: root)
        XCTAssertEqual(found.count, 3)
        let plain = try XCTUnwrap(found[0].text)
        let tight = try XCTUnwrap(found[1].text)
        XCTAssertTrue(plain.hasSuffix("\u{2026}"))
        XCTAssertNil(found[0].style.letterSpacing)
        XCTAssertGreaterThan(tight.count, plain.count, "more letters fit when they move closer")
        XCTAssertLessThan(try XCTUnwrap(found[1].style.letterSpacing), 0)
        // With room for the whole text, nothing moves.
        XCTAssertEqual(found[2].text, "Tightened to fit the box")
        XCTAssertNil(found[2].style.letterSpacing)
    }

    func testAShrunkTextThatStillDoesNotFitIsCutAtItsSmallestSize() throws {
        let root = try read(
            Text(sentence).font(.system(size: 40)).lineLimit(1).minimumScaleFactor(0.5).frame(width: 200, height: 56, alignment: .leading)
        )
        let node = try XCTUnwrap(texts(in: root).first)
        XCTAssertEqual(try XCTUnwrap(node.style.fontSize), 20, accuracy: 0.1)
        let text = try XCTUnwrap(node.text)
        XCTAssertTrue(text.hasSuffix("\u{2026}"))
        let width = (text as NSString).size(withAttributes: [.font: UIFont.systemFont(ofSize: 20)]).width
        XCTAssertLessThanOrEqual(width, 201)
        XCTAssertGreaterThan(width, 170)
    }

    // MARK: UIKit

    private func read(_ view: UIView) throws -> Node {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.addSubview(view)
        window.isHidden = false
        windows.append(window)
        let reader = TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
        return try XCTUnwrap(try reader.view(view, at: view.frame.origin, context: .init(), collapse: false))
    }

    func testALabelIsCutAsItSaysItCutsItsText() throws {
        let label = UILabel(frame: CGRect(x: 0, y: 0, width: 300, height: 21))
        label.text = sentence
        label.font = .systemFont(ofSize: 17)
        let end = try XCTUnwrap(try read(label).text)
        XCTAssertTrue(end.hasSuffix("\u{2026}"))
        XCTAssertTrue(sentence.hasPrefix(String(end.dropLast())))

        label.lineBreakMode = .byTruncatingMiddle
        XCTAssertEqual(try XCTUnwrap(try read(label).text).components(separatedBy: "\u{2026}").count, 2)

        label.lineBreakMode = .byClipping
        let clipped = try read(label)
        XCTAssertEqual(clipped.text, sentence)
        XCTAssertEqual(clipped.style.clip, true)

        // As many lines as fit its height, the last one cut.
        label.lineBreakMode = .byTruncatingTail
        label.numberOfLines = 0
        label.frame.size.height = 44
        let two = try read(label)
        XCTAssertEqual(two.lineBreaks?.count, 1)
        XCTAssertTrue(try XCTUnwrap(two.text).hasSuffix("\u{2026}"))

        label.frame.size.height = 200
        let whole = try read(label)
        XCTAssertEqual(whole.text, sentence)
        XCTAssertNotEqual(whole.style.clip, true)
    }

    func testALabelThatShrinksItsLineIsRecordedAtTheSizeItDrewAt() throws {
        let text = "Sized to fit a box"
        let font = UIFont.systemFont(ofSize: 40)
        let natural = (text as NSString).size(withAttributes: [.font: font]).width
        let label = UILabel(frame: CGRect(x: 0, y: 0, width: 120, height: 56))
        label.text = text
        label.font = font
        label.adjustsFontSizeToFitWidth = true

        // The line is drawn as wide as the label, and it is whole.
        let shrunk = try read(label)
        XCTAssertEqual(try XCTUnwrap(shrunk.style.fontSize), 40 * 120 / natural, accuracy: 0.3)
        XCTAssertEqual(shrunk.text, text)

        // It stops at the smallest scale the label allows, and is cut there.
        label.minimumScaleFactor = 0.8
        let stopped = try read(label)
        XCTAssertEqual(try XCTUnwrap(stopped.style.fontSize), 32, accuracy: 0.1)
        XCTAssertTrue(try XCTUnwrap(stopped.text).hasSuffix("\u{2026}"))

        // With room for the text, and in a label that does not shrink its text, the font is as the app set it.
        label.frame.size.width = 380
        XCTAssertEqual(try read(label).style.fontSize, 40)
        label.frame.size.width = 120
        label.adjustsFontSizeToFitWidth = false
        let cut = try read(label)
        XCTAssertEqual(cut.style.fontSize, 40)
        XCTAssertTrue(try XCTUnwrap(cut.text).hasSuffix("\u{2026}"))

        XCTAssertNil(TextReader.fittingScale(NSAttributedString(string: ""), width: 120, least: 0))
        XCTAssertNil(TextReader.fittingScale(NSAttributedString(string: text, attributes: [.font: font]), width: 0, least: 0))
    }

    func testATextViewShowsItsWholeText() throws {
        let view = UITextView(frame: CGRect(x: 0, y: 0, width: 300, height: 44))
        view.isEditable = false
        view.font = .systemFont(ofSize: 17)
        view.text = sentence
        let node = try read(view)
        let text = try XCTUnwrap(all(in: node).first { $0.type == .text })
        XCTAssertEqual(text.text, sentence)
    }
}
