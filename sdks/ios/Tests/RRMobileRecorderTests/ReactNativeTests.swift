import UIKit
import XCTest
@_spi(ReactNative) @testable import RRMobileRecorder

// Stand-ins for React Native's own views, registered under the names the Objective-C runtime gives
// React Native's classes, with the members the SDK reads (specs/feature-specs/010-react-native-views.md).
// The tests hold the names: a release that renames one breaks them here first.

/// `RCTViewComponentView`: every view of the New Architecture, with its `nativeID` and its content view.
@objc(RCTViewComponentView)
class RNViewStandIn: UIView {
    @objc var nativeId: String?
    @objc var contentView: UIView? {
        didSet {
            oldValue?.removeFromSuperview()
            if let contentView { addSubview(contentView) }
        }
    }
}

/// `RCTParagraphComponentView`: a `<Text>`, with its public `attributedText`.
@objc(RCTParagraphComponentView)
final class RNParagraphStandIn: RNViewStandIn {
    @objc var attributedText: NSAttributedString?
}

/// `RCTParagraphTextView`: the paragraph's content view, which draws the text in `draw(_:)`.
@objc(RCTParagraphTextView)
final class RNParagraphTextStandIn: UIView {
    @objc var drawingFrame: CGRect = .zero
    override func draw(_ rect: CGRect) {
        attributedTextOfParagraph?.draw(in: drawingFrame)
    }

    private var attributedTextOfParagraph: NSAttributedString? { (superview as? RNParagraphStandIn)?.attributedText }
}

/// `RCTImageComponentView`, which shows its picture in a `UIImageView` of React Native's.
@objc(RCTImageComponentView)
final class RNImageStandIn: RNViewStandIn {}

/// `RCTUIImageViewAnimated`, React Native's `UIImageView`.
@objc(RCTUIImageViewAnimated)
final class RNImageViewStandIn: UIImageView {}

/// The property wrapper Expo's records keep each field in, `Field`: a class with the value in `wrappedValue`.
@propertyWrapper
final class ExpoFieldStandIn<Value> {
    var wrappedValue: Value
    init(wrappedValue: Value) { self.wrappedValue = wrappedValue }
}

/// One source of an expo-image view, `ImageSource`: a record with the address in `uri`.
struct ExpoSourceStandIn {
    @ExpoFieldStandIn var uri: URL?
    @ExpoFieldStandIn var width: Double = 0
}

/// expo-image's view, `ExpoImage.ImageView`: a Swift class, so its properties are not Objective-C's.
/// The Objective-C runtime knows a Swift class by its mangled name, which is how this one has the
/// name of a class in the module `ExpoImage`.
@objc(_TtC9ExpoImage9ImageView)
final class ExpoImageStandIn: RNViewStandIn {
    let sdImageView = UIImageView(frame: .zero)
    var sources: [ExpoSourceStandIn]?
    var placeholderImage: UIImage?

    static func make(_ addresses: [String], frame: CGRect = CGRect(x: 0, y: 0, width: 80, height: 60)) -> ExpoImageStandIn {
        let view = ExpoImageStandIn(frame: frame)
        view.sources = addresses.map { ExpoSourceStandIn(uri: URL(string: $0)) }
        view.sdImageView.frame = view.bounds
        view.sdImageView.contentMode = .scaleAspectFill
        view.addSubview(view.sdImageView)
        return view
    }
}

@MainActor
final class ReactNativeTests: XCTestCase {
    private func reader(_ options: RecordOptions = RecordOptions(), ids: IDStore = IDStore()) -> TreeReader {
        TreeReader(options: options, ids: ids, pictures: Pictures())
    }

    private func read(_ view: UIView, with reader: TreeReader? = nil) throws -> Node {
        try XCTUnwrap((reader ?? self.reader()).view(view, at: view.frame.origin, context: .init(), collapse: false))
    }

    private func all(_ node: Node) -> [Node] {
        [node] + node.children.flatMap(all)
    }

    /// A `<Text>` as React Native mounts it: the paragraph, and its text view as its content view, as large
    /// as the paragraph, with the text drawn inside the padding.
    private func paragraph(_ string: NSAttributedString?, frame: CGRect = CGRect(x: 0, y: 0, width: 240, height: 40), padding: CGFloat = 0) -> RNParagraphStandIn {
        let paragraph = RNParagraphStandIn(frame: frame)
        paragraph.attributedText = string
        let textView = RNParagraphTextStandIn(frame: CGRect(origin: .zero, size: frame.size))
        textView.backgroundColor = .clear
        textView.drawingFrame = CGRect(origin: .zero, size: frame.size).insetBy(dx: padding, dy: padding)
        paragraph.contentView = textView
        return paragraph
    }

    private func string(_ text: String, size: CGFloat = 17) -> NSAttributedString {
        NSAttributedString(string: text, attributes: [.font: UIFont.systemFont(ofSize: size), .foregroundColor: UIColor.black])
    }

    // MARK: Finding React Native's views (rules 1 to 3)

    func testTheStandInsCarryReactNativesNames() {
        XCTAssertTrue(ReactNative.isView(RNViewStandIn()))
        XCTAssertTrue(ReactNative.isView(RNParagraphStandIn()), "a paragraph is a React Native view")
        XCTAssertTrue(ReactNative.isParagraph(RNParagraphStandIn()))
        XCTAssertTrue(ReactNative.isParagraphText(RNParagraphTextStandIn()))
        XCTAssertFalse(ReactNative.isView(UIView()))
        XCTAssertFalse(ReactNative.isParagraph(RNViewStandIn()))
    }

    func testAViewThatLacksAMemberIsReadByTheNativeRules() throws {
        // Feature spec 010, rule 1: a text view that is in no paragraph, or in one with no text to read,
        // is a view that draws in code.
        let holder = RNViewStandIn(frame: CGRect(x: 0, y: 0, width: 100, height: 40))
        let textView = RNParagraphTextStandIn(frame: holder.bounds)
        holder.contentView = textView
        let node = try read(holder)
        XCTAssertTrue(all(node).contains { $0.type == .placeholder && $0.label == "drawing" })
        XCTAssertFalse(all(node).contains { $0.type == .text })
        // A view with no `nativeId` has only its accessibility identifier.
        XCTAssertNil(ReactNative.nativeId(of: UIView()))
        XCTAssertNil(ReactNative.attributedText(of: RNViewStandIn()))
    }

    // MARK: Text (rules 9 to 11)

    func testAParagraphIsRecordedAsATextAndNotAsADrawing() throws {
        // Feature spec 010, rules 9 and 10.
        let text = NSMutableAttributedString(attributedString: string("Hello "))
        text.append(NSAttributedString(string: "world", attributes: [.font: UIFont.systemFont(ofSize: 17, weight: .bold), .foregroundColor: UIColor.black]))
        let view = paragraph(text, padding: 4)
        view.backgroundColor = .yellow
        let node = try read(view)
        XCTAssertFalse(all(node).contains { $0.type == .placeholder }, "no placeholder labelled drawing")
        XCTAssertEqual(node.style.backgroundColor, "#ffff00", "the paragraph keeps its own look")
        let wireframe = try XCTUnwrap(all(node).first { $0.type == .text })
        XCTAssertEqual(wireframe.text, "Hello world")
        XCTAssertEqual(wireframe.frame, CGRect(x: 4, y: 4, width: 232, height: 32), "the text lies where the text view draws it")
        XCTAssertEqual(wireframe.style.fontSize, 17)
        XCTAssertEqual(wireframe.spans?.count, 1)
        XCTAssertEqual(wireframe.spans?.first?.start, 6)
        XCTAssertEqual(wireframe.spans?.first?.style.fontWeight, 700)
        XCTAssertEqual(wireframe.lineBreaks, [])
    }

    func testATextViewThatDoesNotSayWhereItDrawsHasTheTextInItsBox() throws {
        let view = paragraph(string("Hello"))
        (view.contentView as! RNParagraphTextStandIn).drawingFrame = .zero
        let wireframe = try XCTUnwrap(all(try read(view)).first { $0.type == .text })
        XCTAssertEqual(wireframe.frame, CGRect(x: 0, y: 0, width: 240, height: 40))
    }

    func testAnEmptyParagraphIsAViewWithItsBox() throws {
        let view = paragraph(NSAttributedString())
        view.backgroundColor = .white
        let node = try read(view)
        XCTAssertEqual(node.type, .view)
        XCTAssertTrue(node.children.isEmpty, "no text and no drawing")
    }

    func testAParagraphShowsTheLinesItHasRoomFor() throws {
        // React Native lays out a text with a number of lines in a box with room for those lines only.
        let long = "A long sentence that does not fit on one line of this narrow paragraph at all"
        let view = paragraph(string(long), frame: CGRect(x: 0, y: 0, width: 120, height: 21))
        let wireframe = try XCTUnwrap(all(try read(view)).first { $0.type == .text })
        XCTAssertEqual(wireframe.lineBreaks, [])
        XCTAssertTrue(wireframe.text?.hasSuffix(TextReader.ellipsis) == true, "cut at its end with an ellipsis")
        XCTAssertEqual(wireframe.wholeText, long)
    }

    func testAParagraphIsCutAsTheReactNativeSDKSays() throws {
        // Feature spec 010, rule 9: the ellipsis at the start, and no ellipsis for `clip`.
        let long = "A long sentence that does not fit on one line of this narrow paragraph at all"
        let head = paragraph(string(long), frame: CGRect(x: 0, y: 0, width: 120, height: 21))
        head.rrDrawnParagraph(DrawnParagraph(lineLimit: 1, truncation: .byTruncatingHead, shrinksToFit: false, minimumFontSize: nil, minimumFontScale: nil))
        var wireframe = try XCTUnwrap(all(try read(head)).first { $0.type == .text })
        XCTAssertTrue(wireframe.text?.hasPrefix(TextReader.ellipsis) == true, "cut at its start")
        XCTAssertTrue(wireframe.text?.hasSuffix("at all") == true)

        let clipped = paragraph(string(long), frame: CGRect(x: 0, y: 0, width: 120, height: 21))
        clipped.rrDrawnParagraph(DrawnParagraph(lineLimit: 1, truncation: .byClipping, shrinksToFit: false, minimumFontSize: nil, minimumFontScale: nil))
        wireframe = try XCTUnwrap(all(try read(clipped)).first { $0.type == .text })
        XCTAssertFalse(wireframe.text?.contains(TextReader.ellipsis) == true)
        XCTAssertTrue(wireframe.style.clip, "cut at the edge of its box")
    }

    func testAParagraphThatShrinksToFitIsDrawnSmaller() throws {
        // Feature spec 010, rule 9: `adjustsFontSizeToFit`.
        let long = "A sentence that is a little too long"
        let natural = (long as NSString).size(withAttributes: [.font: UIFont.systemFont(ofSize: 17)]).width
        let view = paragraph(string(long), frame: CGRect(x: 0, y: 0, width: natural * 0.8, height: 21))
        view.rrDrawnParagraph(DrawnParagraph(lineLimit: 1, truncation: .byTruncatingTail, shrinksToFit: true, minimumFontSize: nil, minimumFontScale: 0.5))
        let wireframe = try XCTUnwrap(all(try read(view)).first { $0.type == .text })
        XCTAssertEqual(wireframe.text, long, "shown whole")
        // The system font is set a little wider at a smaller size, so the size is under 0.8 of 17.
        XCTAssertEqual(try XCTUnwrap(wireframe.style.fontSize), 17 * 0.8, accuracy: 1)

        // It stops at the smallest size, and is cut there.
        let least = paragraph(string(long), frame: CGRect(x: 0, y: 0, width: natural * 0.4, height: 21))
        least.rrDrawnParagraph(DrawnParagraph(lineLimit: 1, truncation: .byTruncatingTail, shrinksToFit: true, minimumFontSize: nil, minimumFontScale: 0.5))
        let cut = try XCTUnwrap(all(try read(least)).first { $0.type == .text })
        XCTAssertEqual(try XCTUnwrap(cut.style.fontSize), 8.5, accuracy: 0.1)
        XCTAssertTrue(cut.text?.hasSuffix(TextReader.ellipsis) == true)
    }

    func testAParagraphThatShrinksOntoTwoLinesKeepsItsLines() throws {
        // Feature spec 010, rule 9: a large text on a small line height, shrunk to fit two lines.
        let lines = NSMutableParagraphStyle()
        lines.minimumLineHeight = 20
        lines.maximumLineHeight = 20
        let text = NSAttributedString(string: "Free delivery over 80", attributes: [
            .font: UIFont.systemFont(ofSize: 40), .foregroundColor: UIColor.black, .paragraphStyle: lines,
        ])
        let view = paragraph(text, frame: CGRect(x: 0, y: 0, width: 198, height: 40.33))
        view.clipsToBounds = true
        view.rrDrawnParagraph(DrawnParagraph(lineLimit: 2, truncation: .byTruncatingTail, shrinksToFit: true, minimumFontSize: nil, minimumFontScale: nil))
        let node = try read(view)
        let wireframe = try XCTUnwrap(all(node).first { $0.type == .text })
        XCTAssertEqual(wireframe.text, "Free delivery over 80")
        XCTAssertEqual(wireframe.lineBreaks, [14], "two lines, as it was laid out")
        XCTAssertLessThan(try XCTUnwrap(wireframe.style.fontSize), 40)
        // Its letters are taller than its lines, and the paragraph cuts them off at its box.
        XCTAssertTrue(node.style.clip || wireframe.style.clip)
    }

    func testAParagraphThatClipsIsCutOnlyWhenItsTextIs() throws {
        // Feature spec 010, rule 9: a text that fits is not cut at its paragraph's box.
        let fits = paragraph(string("Hello"))
        fits.clipsToBounds = true
        XCTAssertFalse(try read(fits).style.clip)
        let long = "A long sentence that does not fit on one line of this narrow paragraph at all"
        let cut = paragraph(string(long), frame: CGRect(x: 0, y: 0, width: 120, height: 21))
        cut.clipsToBounds = true
        XCTAssertTrue(try read(cut).style.clip)
    }

    func testTheLinesReactNativeDrawsItselfAreTheTextsDecoration() throws {
        // Feature spec 010, rule 24: a dotted, dashed or wavy line is an attribute of React Native's own.
        let text = NSMutableAttributedString(attributedString: string("Plain "))
        text.append(NSAttributedString(string: "dotted", attributes: [
            .font: UIFont.systemFont(ofSize: 17), .foregroundColor: UIColor.black,
            NSAttributedString.Key("RCTCustomDecoration"): ["lines": ["underline"], "style": "dotted", "color": UIColor.red] as [String: Any],
        ]))
        let wireframe = try XCTUnwrap(all(try read(paragraph(text))).first { $0.type == .text })
        let span = try XCTUnwrap(wireframe.spans?.first)
        XCTAssertEqual(span.start, 6)
        XCTAssertEqual(span.style.textDecoration, "underline")
        XCTAssertEqual(span.style.textDecorationStyle, "dotted")
        XCTAssertEqual(span.style.textDecorationColor, "#ff0000")
    }

    func testAViewInsideATextKeepsItsRoomAndIsReadAsAChild() throws {
        // Feature spec 010, rule 10.
        let text = NSMutableAttributedString(attributedString: string("Tap "))
        let attachment = NSTextAttachment()
        attachment.bounds = CGRect(x: 0, y: 0, width: 16, height: 16)
        text.append(NSAttributedString(attachment: attachment))
        text.append(string(" to go on"))
        let view = paragraph(text)
        let icon = RNImageStandIn(frame: CGRect(x: 34, y: 12, width: 16, height: 16))
        icon.backgroundColor = .red
        view.addSubview(icon)
        let node = try read(view)
        let wireframe = try XCTUnwrap(all(node).first { $0.type == .text })
        let room = try XCTUnwrap(wireframe.inline)
        XCTAssertEqual(room.count, 1)
        XCTAssertEqual(room[0].offset, 4)
        XCTAssertEqual(room[0].size, CGSize(width: 16, height: 16))
        XCTAssertTrue(room[0].children.isEmpty, "the room holds nothing: the view is drawn as the paragraph's child")
        XCTAssertTrue(node.children.contains { $0.style.backgroundColor == "#ff0000" && $0.frame.origin == CGPoint(x: 34, y: 12) })
    }

    func testAParagraphsTextIsMaskedInAMaskedView() throws {
        // Feature spec 010, rule 11.
        let view = paragraph(string("Jane Doe"))
        view.rrMask()
        let wireframe = try XCTUnwrap(all(try read(view)).first { $0.type == .text })
        XCTAssertEqual(wireframe.maskDecision, true)
        Privacy(options: RecordOptions()).apply(to: wireframe)
        XCTAssertEqual(wireframe.text, "**** ***")
    }

    // MARK: Identifiers (rules 12, 15 and 16)

    func testATestIDThatHoldsAKeywordMasksTheText() throws {
        // Acceptance check: a <Text testID="account_number"> is masked by the default keywords.
        let view = paragraph(string("12345678"))
        view.accessibilityIdentifier = "account_number"
        let node = try read(view)
        let wireframe = try XCTUnwrap(all(node).first { $0.type == .text })
        XCTAssertEqual(wireframe.identifier, "account_number", "the identifier is on the text itself")
        XCTAssertNil(node.identifier, "and not also on the paragraph around it")
        Privacy(options: RecordOptions()).apply(to: node)
        XCTAssertEqual(wireframe.text, "********")
    }

    func testANativeIDOfDigitsOnlyIsNotRead() throws {
        // Feature spec 010, rule 12: Reanimated gives its animated views a nativeID such as "0".
        let view = paragraph(string("Zero"))
        view.nativeId = "0"
        XCTAssertNil(ReactNative.nativeId(of: view))
        view.nativeId = "shelf7"
        XCTAssertEqual(ReactNative.nativeId(of: view), "shelf7")
    }

    func testANativeIDThatHoldsAKeywordMasksTheText() throws {
        // Feature spec 010, rule 12: a keyword that is a word of either identifier masks the text.
        let view = paragraph(string("Jane Doe"))
        view.accessibilityIdentifier = "profile_name"
        view.nativeId = "homeAddress"
        let node = try read(view)
        let wireframe = try XCTUnwrap(all(node).first { $0.type == .text })
        XCTAssertEqual(wireframe.identifier, "profile_name")
        XCTAssertEqual(wireframe.otherIdentifier, "homeAddress")
        Privacy(options: RecordOptions()).apply(to: node)
        XCTAssertEqual(wireframe.text, "**** ***")
    }

    func testABlockSelectorMatchesANativeID() throws {
        // Acceptance check: a <View nativeID="card"> and blockSelector: ['card'] is a placeholder labelled blocked.
        let card = RNViewStandIn(frame: CGRect(x: 0, y: 0, width: 200, height: 100))
        card.backgroundColor = .white
        card.addSubview(paragraph(string("Visa 1234")))
        card.nativeId = "card"
        let options = RecordOptions(blockSelector: ["card"])
        let node = try read(card, with: reader(options))
        XCTAssertEqual(node.type, .placeholder)
        XCTAssertEqual(node.label, "blocked")
        XCTAssertTrue(node.children.isEmpty)
        // A selector matches either identifier: the testID does not hide the nativeID.
        card.accessibilityIdentifier = "wallet_item"
        let again = try read(card, with: reader(options))
        XCTAssertEqual(again.label, "blocked")
    }

    func testTheMaskAndIgnoreSelectorsMatchANativeID() throws {
        let box = RNViewStandIn(frame: CGRect(x: 0, y: 0, width: 240, height: 40))
        box.nativeId = "notes"
        box.addSubview(paragraph(string("A note")))
        let options = RecordOptions(ignoreSelector: [], maskTextSelector: ["notes"])
        let wireframe = try XCTUnwrap(all(try read(box, with: reader(options))).first { $0.type == .text })
        XCTAssertEqual(wireframe.maskDecision, true)
    }

    func testTheTestIDComesFirstAndEqualIdentifiersAreOne() throws {
        // Feature spec 010, rules 15 and 16: the accessibility identifier, which is the testID and what
        // rrIdentifier sets, then the nativeID.
        let view = RNViewStandIn(frame: CGRect(x: 0, y: 0, width: 50, height: 50))
        view.backgroundColor = .white
        view.nativeId = "card"
        var node = try read(view)
        XCTAssertEqual(node.identifier, "card", "a nativeID alone is the identifier")
        XCTAssertNil(node.otherIdentifier)
        view.rrIdentifier("pay_button")
        node = try read(view)
        XCTAssertEqual(node.identifier, "pay_button")
        XCTAssertEqual(node.otherIdentifier, "card")
        view.nativeId = "pay_button"
        node = try read(view)
        XCTAssertEqual(node.identifier, "pay_button")
        XCTAssertNil(node.otherIdentifier, "a testID and a nativeID that are equal are one identifier")
        // The nativeID is not part of the wireframe.
        XCTAssertNil(node.properties["otherIdentifier"])
    }

    func testANativeIDOnAViewOfAnotherClassIsNotRead() throws {
        // Only React Native's views have a nativeID: a view of the app's with a member of that name has none.
        final class Other: UIView { @objc var nativeId: String? = "card" }
        let view = Other(frame: CGRect(x: 0, y: 0, width: 50, height: 50))
        view.backgroundColor = .white
        XCTAssertNil(try read(view).identifier)
    }

    // MARK: Images (rule 19)

    func testTheImageViewInsideAnImageIsReadAsAUIImageView() throws {
        let image = RNImageStandIn(frame: CGRect(x: 0, y: 0, width: 80, height: 60))
        let inner = RNImageViewStandIn(frame: image.bounds)
        inner.contentMode = .scaleAspectFill
        inner.image = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 6)).image { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 4, height: 6))
            UIColor.blue.setFill()
            context.fill(CGRect(x: 4, y: 0, width: 4, height: 6))
        }
        inner.accessibilityIdentifier = "avatar"
        image.contentView = inner
        let node = try read(image)
        let picture = try XCTUnwrap(all(node).first { $0.type == .image })
        XCTAssertEqual(picture.frame.size, CGSize(width: 80, height: 60))
        XCTAssertEqual(picture.fit, "cover")
        XCTAssertNil(picture.src, "a picture in full color is an empty image box")
        XCTAssertEqual(picture.identifier, "avatar", "React Native puts an image's testID on its image view")
    }

    // MARK: expo-image (rule 27)

    private func photo() -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 8, height: 6)).image { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 4, height: 6))
            UIColor.blue.setFill()
            context.fill(CGRect(x: 4, y: 0, width: 4, height: 6))
        }
    }

    private func picture(in view: UIView) throws -> Node {
        try XCTUnwrap(all(try read(view)).first { $0.type == .image })
    }

    func testAnImageOfExpoImageIsRecordedByItsAddress() throws {
        XCTAssertEqual(NSStringFromClass(type(of: ExpoImageStandIn.make([]))), "ExpoImage.ImageView")
        let web = ExpoImageStandIn.make(["https://cdn.example.com/bag.webp"])
        web.sdImageView.image = photo()
        let recorded = try picture(in: web)
        XCTAssertEqual(recorded.src, "https://cdn.example.com/bag.webp")
        XCTAssertEqual(recorded.fit, "cover")
        XCTAssertEqual(recorded.frame.size, CGSize(width: 80, height: 60))

        // The first source that is an http or https address.
        let second = ExpoImageStandIn.make(["blurhash:/abc", "https://cdn.example.com/hat.webp", "https://cdn.example.com/hat@2x.webp"])
        second.sdImageView.image = photo()
        XCTAssertEqual(try picture(in: second).src, "https://cdn.example.com/hat.webp")

        // A picture of the app's own has no address.
        let own = ExpoImageStandIn.make(["file:///var/bag.webp"])
        own.sdImageView.image = photo()
        XCTAssertNil(try picture(in: own).src)

        // Any other image view inside the view is not the picture of its sources.
        let plain = UIImageView(frame: CGRect(x: 0, y: 0, width: 80, height: 60))
        plain.image = photo()
        XCTAssertNil(try picture(in: plain).src)
    }

    func testAnImageOfExpoImageHasNoAddressWhileItsPlaceholderShows() throws {
        let view = ExpoImageStandIn.make(["https://cdn.example.com/bag.webp"])
        let placeholder = photo()
        view.placeholderImage = placeholder
        view.sdImageView.image = placeholder
        XCTAssertNil(try picture(in: view).src, "the placeholder is not the picture at the address")
        // The picture arrives: the sources are read again for it.
        view.sdImageView.image = photo()
        XCTAssertEqual(try picture(in: view).src, "https://cdn.example.com/bag.webp")
        // Another picture, from other sources, as when React Native uses the view again.
        view.sources = [ExpoSourceStandIn(uri: URL(string: "https://cdn.example.com/hat.webp"))]
        view.sdImageView.image = photo()
        XCTAssertEqual(try picture(in: view).src, "https://cdn.example.com/hat.webp")
    }

    func testTheImageUrlMarkerWinsOverTheSourceOfExpoImage() throws {
        let view = ExpoImageStandIn.make(["https://cdn.example.com/bag.webp?token=secret"])
        view.sdImageView.image = photo()
        view.sdImageView.rrImageUrl("https://cdn.example.com/bag.webp")
        XCTAssertEqual(try picture(in: view).src, "https://cdn.example.com/bag.webp")
    }

    // MARK: Borders on iOS (rule 20)

    private func borderPicture() -> CGImage {
        UIGraphicsImageRenderer(size: CGSize(width: 10, height: 10)).image { context in
            UIColor.black.setFill()
            context.fill(CGRect(x: 0, y: 9, width: 10, height: 1))
        }.cgImage!
    }

    /// A view with a border on one side only, as React Native draws it: its background in a layer of its
    /// own at the back, and the border as a picture in a layer just in front of that.
    private func bordered<V: UIView>(_ view: V) -> V {
        let background = CALayer()
        background.frame = view.bounds
        background.zPosition = -1024
        background.backgroundColor = UIColor.white.cgColor
        view.layer.addSublayer(background)
        let border = CALayer()
        border.frame = view.bounds
        border.zPosition = -1023
        border.contents = borderPicture()
        view.layer.addSublayer(border)
        return view
    }

    func testABorderOnOneSideIsNoImage() throws {
        // Acceptance check: a view with a border on one side only emits no image wireframe for the border.
        let view = bordered(RNViewStandIn(frame: CGRect(x: 0, y: 0, width: 100, height: 50)))
        let child = UIView(frame: CGRect(x: 10, y: 10, width: 20, height: 20))
        child.backgroundColor = .blue
        view.addSubview(child)
        let node = try read(view)
        XCTAssertFalse(all(node).contains { $0.type == .image })
        XCTAssertTrue(all(node).contains { $0.style.backgroundColor == "#ffffff" }, "the background is kept")
        XCTAssertTrue(all(node).contains { $0.style.backgroundColor == "#0000ff" }, "and so are the subviews")
    }

    func testADrawnBoxGivesTheBackgroundCornersAndBorder() throws {
        // A rounded, bordered view as React Native draws it: the React Native SDK gives its box.
        let view = bordered(RNViewStandIn(frame: CGRect(x: 0, y: 0, width: 100, height: 50)))
        view.rrDrawnBox(DrawnBox(
            backgroundColor: .red, borderWidths: [2, 2, 2, 2], borderColors: [.black, .black, .black, .black],
            cornerRadii: [8, 8, 0, 0],
            outlineWidth: 0, outlineColor: nil, outlineOffset: 0
        ))
        let node = try read(view)
        XCTAssertEqual(node.style.backgroundColor, "#ff0000")
        XCTAssertEqual(node.style.borderRadius, [8, 8, 0, 0])
        XCTAssertEqual(node.style.borderWidth, 2)
        XCTAssertEqual(node.style.borderColor, "#000000")
        // The layers the box takes the place of are not recorded: no second background, no image.
        XCTAssertFalse(node.children.contains { $0.style.backgroundColor == "#ffffff" })
        XCTAssertFalse(all(node).contains { $0.type == .image })
        // Taken off, the view is read as before.
        view.rrDrawnBox(nil)
        XCTAssertNil(try read(view).style.borderWidth)
    }

    func testADrawnOutlineIsABoxAroundTheView() throws {
        let view = RNViewStandIn(frame: CGRect(x: 0, y: 0, width: 100, height: 50))
        let outline = CALayer()
        outline.frame = view.bounds.insetBy(dx: -6, dy: -6)
        outline.zPosition = -1022
        outline.contents = borderPicture()
        view.layer.addSublayer(outline)
        view.rrDrawnBox(DrawnBox(
            backgroundColor: nil, borderWidths: [0, 0, 0, 0], borderColors: [nil, nil, nil, nil], cornerRadii: [10, 10, 10, 10],
            outlineWidth: 2, outlineColor: .blue, outlineOffset: 4
        ))
        let node = try read(view)
        let ring = try XCTUnwrap(node.children.first { $0.style.borderColor == "#0000ff" })
        XCTAssertEqual(ring.frame, CGRect(x: -6, y: -6, width: 112, height: 62))
        XCTAssertEqual(ring.style.borderWidth, 2)
        XCTAssertEqual(ring.style.borderRadius, [16])
        XCTAssertFalse(all(node).contains { $0.type == .image }, "the outline's picture is no image")
    }

    func testBoxShadowsAreBoxesWithAShadowOrARing() throws {
        // Feature spec 010, rule 25. React Native adds a layer for each shadow, the last of the list first.
        let view = RNViewStandIn(frame: CGRect(x: 0, y: 0, width: 100, height: 50))
        for _ in 0..<3 {
            let layer = CALayer()
            layer.frame = view.bounds
            layer.shadowOpacity = 1
            layer.shadowPath = CGPath(rect: view.bounds, transform: nil)
            layer.mask = CAShapeLayer()
            view.layer.addSublayer(layer)
        }
        view.rrDrawnBox(DrawnBox(
            backgroundColor: .white, borderWidths: [0, 0, 0, 0], borderColors: [nil, nil, nil, nil], cornerRadii: [10, 10, 10, 10],
            outlineWidth: 0, outlineColor: nil, outlineOffset: 0,
            shadows: [
                DrawnShadow(color: .black, offsetX: 0, offsetY: 4, blur: 8, spread: 0, inset: false),
                DrawnShadow(color: .red, offsetX: 0, offsetY: 0, blur: 0, spread: 6, inset: false),
                DrawnShadow(color: .black, offsetX: 0, offsetY: 4, blur: 10, spread: 0, inset: true),
            ]
        ))
        let node = try read(view)
        XCTAssertEqual(node.children.count, 2, "the shadow inside the box is not recorded")
        let ring = try XCTUnwrap(node.children.first)
        XCTAssertEqual(ring.frame, CGRect(x: -6, y: -6, width: 112, height: 62))
        XCTAssertEqual(ring.style.borderWidth, 6)
        XCTAssertEqual(ring.style.borderColor, "#ff0000")
        XCTAssertEqual(ring.style.borderRadius, [16])
        XCTAssertNil(ring.style.shadow)
        let soft = try XCTUnwrap(node.children.last)
        XCTAssertEqual(soft.frame, CGRect(x: 0, y: 0, width: 100, height: 50))
        XCTAssertEqual(soft.style.shadow, Shadow(color: "#000000", offsetX: 0, offsetY: 4, blur: 8))
        XCTAssertEqual(soft.style.borderRadius, [10])
        XCTAssertNil(soft.style.backgroundColor)
    }

    func testAGradientTheBoxSaysFillsTheView() throws {
        // Feature spec 010, rule 20: React Native's own gradient layers are not read, the box is.
        let view = RNViewStandIn(frame: CGRect(x: 0, y: 0, width: 64, height: 64))
        let own = CAGradientLayer()
        own.frame = view.bounds
        own.zPosition = -1024
        own.colors = [UIColor.green.cgColor, UIColor.yellow.cgColor]
        view.layer.addSublayer(own)
        let told = CAGradientLayer()
        told.frame = view.bounds
        told.colors = [UIColor.red.cgColor, UIColor.blue.cgColor]
        told.startPoint = CGPoint(x: 0, y: 0)
        told.endPoint = CGPoint(x: 1, y: 1)
        view.rrDrawnBox(DrawnBox(
            backgroundColor: nil, borderWidths: [0, 0, 0, 0], borderColors: [nil, nil, nil, nil], cornerRadii: [12, 12, 12, 12],
            outlineWidth: 0, outlineColor: nil, outlineOffset: 0, backgroundGradient: told
        ))
        let node = try read(view)
        let gradient = try XCTUnwrap(node.style.backgroundGradient)
        XCTAssertEqual(gradient.stops.map(\.color), ["#ff0000", "#0000ff"])
        XCTAssertEqual(gradient.to, CGPoint(x: 1, y: 1))
        XCTAssertEqual(node.style.borderRadius, [12])
        XCTAssertTrue(node.children.isEmpty, "React Native's own layer is not read again")
    }

    func testAViewWithOneSideThatIsTurnedAwayIsNotRecorded() throws {
        // Feature spec 010, rule 26: `backfaceVisibility: 'hidden'` and a half turn.
        let parent = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        let front = RNViewStandIn(frame: parent.bounds)
        front.backgroundColor = .black
        let back = RNViewStandIn(frame: parent.bounds)
        back.backgroundColor = .red
        back.layer.isDoubleSided = false
        back.layer.transform = CATransform3DMakeRotation(.pi, 0, 1, 0)
        parent.addSubview(front)
        parent.addSubview(back)
        XCTAssertFalse(all(try read(parent)).contains { $0.style.backgroundColor == "#ff0000" })
        // Turned to the front again, or with two sides, it shows.
        back.layer.transform = CATransform3DIdentity
        XCTAssertTrue(all(try read(parent)).contains { $0.style.backgroundColor == "#ff0000" })
        back.layer.transform = CATransform3DMakeRotation(.pi, 0, 1, 0)
        back.layer.isDoubleSided = true
        XCTAssertTrue(all(try read(parent)).contains { $0.style.backgroundColor == "#ff0000" })
    }

    func testABorderWhoseSidesDifferIsADrawingOfItsSides() throws {
        // GFX-11's "by side": each side in its own color, behind the view's children.
        let view = bordered(RNViewStandIn(frame: CGRect(x: 0, y: 0, width: 64, height: 50)))
        view.rrDrawnBox(DrawnBox(
            backgroundColor: .white, borderWidths: [2, 4, 6, 0], borderColors: [.red, .blue, .green, .black],
            cornerRadii: [0, 0, 0, 0], outlineWidth: 0, outlineColor: nil, outlineOffset: 0
        ))
        let node = try read(view)
        XCTAssertNil(node.style.borderWidth, "no one width says it")
        let sides = try XCTUnwrap(node.children.first { $0.vector != nil })
        XCTAssertEqual(sides.frame, CGRect(x: 0, y: 0, width: 64, height: 50))
        guard case .object(let vector) = sides.vector, case .array(let paths) = vector["children"] else { return XCTFail("a drawing") }
        // Three sides: the left one is 0 wide.
        XCTAssertEqual(paths.count, 3)
        XCTAssertEqual(paths.compactMap { path -> String? in
            guard case .object(let fields) = path, case .string(let fill) = fields["fill"] else { return nil }
            return fill
        }, ["#ff0000", "#0000ff", "#00ff00"])
    }

    func testRoundSidesAreCutToTheRing() throws {
        let view = bordered(RNViewStandIn(frame: CGRect(x: 0, y: 0, width: 64, height: 50)))
        view.rrDrawnBox(DrawnBox(
            backgroundColor: nil, borderWidths: [2, 2, 2, 2], borderColors: [.red, .red, .blue, .red],
            cornerRadii: [12, 12, 12, 12], outlineWidth: 0, outlineColor: nil, outlineOffset: 0
        ))
        let node = try read(view)
        XCTAssertEqual(node.style.borderRadius, nil, "nothing fills the box")
        let sides = try XCTUnwrap(node.children.first { $0.vector != nil })
        guard case .object(let vector) = sides.vector, case .array(let children) = vector["children"],
              case .object(let group) = children.first else { return XCTFail("a drawing") }
        XCTAssertEqual(group["type"], "group")
        XCTAssertEqual(group["clipRule"], "evenodd")
        XCTAssertNotNil(group["clip"])
    }

    func testAViewWithNoHeightShowsWhatItHolds() throws {
        // The step markers of the community slider: a row that `flex: 1` leaves 0 high, whose markers
        // React Native draws below it.
        let screen = RNViewStandIn(frame: CGRect(x: 0, y: 0, width: 200, height: 100))
        let row = RNViewStandIn(frame: CGRect(x: 0, y: 20, width: 200, height: 0))
        let marker = RNViewStandIn(frame: CGRect(x: 10, y: 4, width: 6, height: 6))
        marker.backgroundColor = .red
        row.addSubview(marker)
        screen.addSubview(row)
        XCTAssertTrue(all(try read(screen)).contains { $0.style.backgroundColor == "#ff0000" })
        // A row that clips shows nothing, and is left out.
        row.clipsToBounds = true
        XCTAssertFalse(all(try read(screen)).contains { $0.style.backgroundColor == "#ff0000" })
        // So is a view of the app's own with no size, by the native rules.
        let plain = UIView(frame: CGRect(x: 0, y: 20, width: 200, height: 0))
        plain.addSubview(marker)
        row.removeFromSuperview()
        screen.addSubview(plain)
        XCTAssertFalse(all(try read(screen)).contains { $0.style.backgroundColor == "#ff0000" })
    }

    func testTheSameLayerInAViewOfTheAppsIsAPicture() throws {
        // The native rules: a layer the app added whose contents is a picture is an image.
        let view = bordered(UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 50)))
        XCTAssertTrue(all(try read(view)).contains { $0.type == .image })
    }

    // MARK: Recycling (rules 21 and 22)

    func testAViewHandedOutAgainWithAnotherTagIsANewView() throws {
        // Acceptance check: a row given to another element gets a new wireframe ID.
        let ids = IDStore()
        let reader = reader(ids: ids)
        let row = RNViewStandIn(frame: CGRect(x: 0, y: 0, width: 200, height: 44))
        row.backgroundColor = .white
        row.tag = 12
        let text = paragraph(string("First row"))
        text.tag = 13
        row.addSubview(text)
        let inner = UIView(frame: CGRect(x: 150, y: 0, width: 44, height: 44))
        inner.backgroundColor = .gray
        row.addSubview(inner)

        let first = try read(row, with: reader)
        let again = try read(row, with: reader)
        XCTAssertEqual(first.id, again.id, "a view that keeps its tag keeps its id")
        XCTAssertEqual(Set(all(first).map(\.id)), Set(all(again).map(\.id)))

        // React Native puts the row back in its pool and hands it out for another element.
        row.tag = 0
        text.tag = 0
        row.tag = 40
        text.tag = 41
        text.attributedText = string("Fifth row")
        let recycled = try read(row, with: reader)
        XCTAssertNotEqual(recycled.id, first.id)
        XCTAssertTrue(Set(all(recycled).map(\.id)).isDisjoint(with: all(first).map(\.id)), "everything inside it is new as well")
    }

    func testAViewOfTheAppsKeepsItsIDWhenItsTagChanges() throws {
        let ids = IDStore()
        let view = UIView(frame: CGRect(x: 0, y: 0, width: 50, height: 50))
        view.backgroundColor = .white
        view.tag = 1
        let first = try read(view, with: reader(ids: ids))
        view.tag = 2
        XCTAssertEqual(try read(view, with: reader(ids: ids)).id, first.id)
    }
}
