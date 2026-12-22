import CoreText
import UIKit
import XCTest
@testable import RRMobileRecorder

/// A text written only in the letters of an icon font is recorded as a drawing of the letters'
/// outlines (specs/feature-specs/009-uikit.md, rule 34, and feature spec 010, rule 28).
@MainActor
final class IconFontTests: XCTestCase {
    /// A font with one letter, U+E900: a triangle from (100, 0) to (900, 0) to (500, 800) of 1000 units.
    private static let data =
        "AAEAAAAKAIAAAwAgT1MvMkZTVx0AAACsAAAAYGNtYXAADOlTAAABDAAAADRnbHlmRR/Y8QAAAUAAAAAeaGVhZCZ1pgUAAAFgAAAANmhoZWEGpg" +
        "MjAAABmAAAACRobXR4B9AAZAAAAbwAAAAIbG9jYQAPAAAAAAHEAAAABm1heHAABAAEAAABzAAAACBuYW1lE0MqTAAAAewAAAEOcG9zdP+4ADIA" +
        "AAL8AAAAIAADA+gBkAAFAAACigJYAAAASwKKAlgAAAFeADIA+gAAAAAAAAAAAAAAAAAAAAAQAAAAAAAAAAAAAABSUk1CAEDpAOkAAyD/OAAAAy" +
        "AAyAAAAAEAAAAAAAADIAAAACAAAAAAAAIAAAADAAAAFAADAAEAAAAUAAQAIAAAAAQABAABAADpAP//AADpAP//FwEAAQAAAAAAAQBkAAADhAMg" +
        "AAIAAAEBAQBkAyD+cAAAAAADIAAAAAABAAAAAQAA/qS/wV8PPPUACwPoAAAAAOG3sQAAAAAA4bexAABkAAADhAMgAAAACAACAAAAAAAAAAEAAA" +
        "Mg/zgAAAPoAAAAAAOEAAEAAAAAAAAAAAAAAAAAAAACA+gAAAPoAGQAAAAAAA8AAAABAAAAAgADAAEAAAAAAAEAAAAAAAAAAAAAAAAAAAAAAAAA" +
        "BgBOAAMAAQQJAAEAJgAAAAMAAQQJAAIADgAmAAMAAQQJAAMALgA0AAMAAQQJAAQAJgBiAAMAAQQJAAUAFgCIAAMAAQQJAAYAIgCeAFIAUgBNAG" +
        "8AYgBpAGwAZQAgAFQAZQBzAHQAIABJAGMAbwBuAHMAUgBlAGcAdQBsAGEAcgBSAFIATQBvAGIAaQBsAGUAIABUAGUAcwB0ACAASQBjAG8AbgBz" +
        "ACAAMQAuADAAUgBSAE0AbwBiAGkAbABlACAAVABlAHMAdAAgAEkAYwBvAG4AcwBWAGUAcgBzAGkAbwBuACAAMQAuADAAUgBSAE0AbwBiAGkAbA" +
        "BlAFQAZQBzAHQASQBjAG8AbgBzAAAAAwAAAAAAAP+1ADIAAAAAAAAAAAAAAAAAAAAAAAAAAA=="

    private static let registered: Bool = {
        guard let data = Data(base64Encoded: data), let provider = CGDataProvider(data: data as CFData), let font = CGFont(provider) else { return false }
        return CTFontManagerRegisterGraphicsFont(font, nil)
    }()

    private func icons(_ size: CGFloat = 24) throws -> UIFont {
        XCTAssertTrue(IconFontTests.registered)
        return try XCTUnwrap(UIFont(name: "RRMobileTestIcons", size: size))
    }

    private func read(_ view: UIView, options: RecordOptions = RecordOptions()) throws -> Node {
        let reader = TreeReader(options: options, ids: IDStore(), pictures: Pictures())
        let node = try XCTUnwrap(reader.view(view, at: view.frame.origin, context: .init(), collapse: false))
        Privacy(options: options).apply(to: node)
        return node
    }

    private func all(_ node: Node) -> [Node] {
        [node] + node.children.flatMap(all)
    }

    private func label(_ text: String, frame: CGRect = CGRect(x: 10, y: 20, width: 40, height: 40)) throws -> UILabel {
        let label = UILabel(frame: frame)
        label.text = text
        label.font = try icons()
        label.textColor = UIColor(red: 0x12 / 255, green: 0x34 / 255, blue: 0x56 / 255, alpha: 1)
        return label
    }

    /// The paths of a drawing, and every number of their path data: across, then down.
    private func paths(of node: Node) throws -> [(fill: String?, across: [Double], down: [Double])] {
        guard case .object(let vector) = try XCTUnwrap(node.vector), case .array(let children) = try XCTUnwrap(vector["children"]) else {
            XCTFail("no drawing")
            return []
        }
        return children.compactMap { child in
            guard case .object(let path) = child, case .string(let data) = path["d"] else { return nil }
            var fill: String?
            if case .string(let color) = path["fill"] { fill = color }
            let numbers = data.split(whereSeparator: { !"-.0123456789".contains($0) }).compactMap { Double($0) }
            let across = stride(from: 0, to: numbers.count, by: 2).map { numbers[$0] }
            let down = stride(from: 1, to: numbers.count, by: 2).map { numbers[$0] }
            return (fill, across, down)
        }
    }

    func testOnlyPrivateUseCharactersAreIconLetters() {
        XCTAssertTrue(TextReader.isIconLetters("\u{E900}"))
        XCTAssertTrue(TextReader.isIconLetters("\u{F0001}\u{10FFFD}"))
        XCTAssertFalse(TextReader.isIconLetters(""))
        XCTAssertFalse(TextReader.isIconLetters("\u{E900} "))
        XCTAssertFalse(TextReader.isIconLetters("A"))
        XCTAssertFalse(TextReader.isIconLetters("\u{1F600}"))
    }

    func testALabelInTheLettersOfAnIconFontIsADrawing() throws {
        let node = try read(try label("\u{E900}"))
        XCTAssertEqual(node.type, .image)
        XCTAssertNil(node.text)
        XCTAssertNil(node.style.color)
        XCTAssertNil(node.style.fontFamily)
        // The drawing is the label's box, and the letter is in the middle of its height, as on the screen.
        XCTAssertEqual(node.frame, CGRect(x: 10, y: 20, width: 40, height: 40))
        let path = try XCTUnwrap(paths(of: node).first)
        XCTAssertEqual(try paths(of: node).count, 1)
        XCTAssertEqual(path.fill, "#123456")
        // The triangle is 0.8 of the font size wide and high: 19.2 points, 2.4 from the letter's left.
        XCTAssertEqual(try XCTUnwrap(path.across.min()), 2.4, accuracy: 0.05)
        XCTAssertEqual(try XCTUnwrap(path.across.max()), 21.6, accuracy: 0.05)
        let top = try XCTUnwrap(path.down.min()), bottom = try XCTUnwrap(path.down.max())
        XCTAssertEqual(bottom - top, 19.2, accuracy: 0.05)
        // The font's line is 24 points high, with the baseline 19.2 under its top: 8 points of room above it.
        XCTAssertEqual(bottom, 8 + 19.2, accuracy: 0.6)
        guard case .object(let json) = node.json else { return XCTFail("no wireframe") }
        XCTAssertEqual(json["type"], .string("image"))
        XCTAssertNil(json["text"])
        XCTAssertNotNil(json["vector"])
    }

    func testAnIconSitsOnTheSideItsLabelPutsIt() throws {
        let centered = try label("\u{E900}")
        centered.textAlignment = .center
        let path = try XCTUnwrap(paths(of: try read(centered)).first)
        // The letter is 24 points wide in a box of 40: 8 points to its left.
        XCTAssertEqual(try XCTUnwrap(path.across.min()), 8 + 2.4, accuracy: 0.05)
    }

    func testLettersInTwoColorsAreTwoPaths() throws {
        let view = try label("")
        let text = NSMutableAttributedString(string: "\u{E900}\u{E900}", attributes: [.font: try icons(), .foregroundColor: UIColor.black])
        text.addAttribute(.foregroundColor, value: UIColor.red, range: NSRange(location: 1, length: 1))
        view.attributedText = text
        view.frame.size.width = 60
        let drawn = try paths(of: try read(view))
        XCTAssertEqual(drawn.map(\.fill), ["#000000", "#ff0000"])
        XCTAssertEqual(try XCTUnwrap(drawn[1].across.min()), 24 + 2.4, accuracy: 0.05)
    }

    func testAMaskedIconStaysAText() throws {
        let view = try label("\u{E900}")
        view.rrMask()
        let node = try read(view)
        XCTAssertEqual(node.type, .text)
        XCTAssertTrue(node.masked)
        XCTAssertNil(node.vector)
        XCTAssertNil(node.glyphs)
    }

    func testATextWithAnyOtherLetterStaysAText() throws {
        let mixed = try read(try label("\u{E900} Save", frame: CGRect(x: 0, y: 0, width: 200, height: 40)))
        XCTAssertEqual(mixed.type, .text)
        XCTAssertEqual(mixed.text, "\u{E900} Save")
        // A letter its font has no shape for is not read: the system draws it in another font.
        let other = UILabel(frame: CGRect(x: 0, y: 0, width: 40, height: 40))
        other.text = "\u{E901}"
        other.font = try icons()
        XCTAssertEqual(try read(other).type, .text)
    }

    func testAnIconThatReachesOutsideItsBoxGrowsTheDrawing() throws {
        // A box lower than the letter: the label draws the letter in the middle, past both edges.
        let node = try read(try label("\u{E900}", frame: CGRect(x: 10, y: 20, width: 40, height: 10)))
        XCTAssertEqual(node.type, .image)
        XCTAssertLessThan(node.frame.minY, 20)
        XCTAssertGreaterThan(node.frame.height, 19)
        XCTAssertEqual(node.frame.minX, 10)
        XCTAssertEqual(node.frame.width, 40)
    }

    func testAParagraphOfReactNativeInTheLettersOfAnIconFontIsADrawing() throws {
        // Feature spec 010, rule 28: an icon of a vector icon library is a `<Text>` with one letter.
        let frame = CGRect(x: 0, y: 0, width: 24, height: 24)
        let paragraph = RNParagraphStandIn(frame: frame)
        paragraph.attributedText = NSAttributedString(string: "\u{E900}", attributes: [.font: try icons(), .foregroundColor: UIColor.red])
        let textView = RNParagraphTextStandIn(frame: frame)
        textView.backgroundColor = .clear
        textView.drawingFrame = frame
        paragraph.contentView = textView
        let node = try read(paragraph)
        let image = try XCTUnwrap(all(node).first { $0.type == .image })
        XCTAssertFalse(all(node).contains { $0.type == .text })
        let path = try XCTUnwrap(paths(of: image).first)
        XCTAssertEqual(path.fill, "#ff0000")
        // React Native draws the lines from the top of the box: the baseline is 19.2 points down.
        XCTAssertEqual(try XCTUnwrap(path.down.max()), 19.2, accuracy: 0.6)
        XCTAssertEqual(try XCTUnwrap(path.down.min()), 0, accuracy: 0.6)
    }
}
