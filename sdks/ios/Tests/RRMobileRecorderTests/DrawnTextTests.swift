import SwiftUI
import XCTest
@testable import RRMobileRecorder

/// A text that SwiftUI hands to its renderer as a drawing, such as a text over a material, is read from
/// what the drawing says about itself (specs/platforms/ios.md#text, rules 10 to 15).
@MainActor
final class DrawnTextTests: XCTestCase {
    private var windows: [UIWindow] = []

    override func tearDown() {
        windows.forEach { $0.isHidden = true }
        windows = []
        super.tearDown()
    }

    /// A description as iOS 17.5, 18.5 and 26.5 give it, around what it draws.
    private func description(_ draws: String) -> String {
        "(display-list\n  (layer\n    (contents\n" + draws + ")))"
    }

    private func draw(_ glyphs: String, x: CGFloat = 0, baseline: CGFloat = 16.3333, size: CGFloat = 17, font: String = ".SFUI-Regular_wdth_opsz110000_GRAD_wght", more: String = "") -> String {
        let names = glyphs.split(separator: " ")
        let places = names.indices.map { "\(Double($0) * 0.5) 0" }.joined(separator: " ")
        return "      (draw \(more)(CTM [\(size) 0; 0 -\(size); \(x) \(baseline)])\n        (font \"name(\(font))\")\n"
            + "        (glyphs \"\(glyphs)\")\n        (positions \"\(places)\")\n        (rendering-style \"61\") (color \"rgb(1, 1, 1)\"))\n"
    }

    private func read(_ draws: String) -> DrawnText.Read? {
        DrawnText.read(description(draws)) { $0 }
    }

    private func font(_ read: DrawnText.Read, at index: Int) -> UIFont? {
        read.string.attribute(.font, at: index, effectiveRange: nil) as? UIFont
    }

    // MARK: The description

    func testADescriptionIsListsOfWords() {
        let parts = DrawnText.parts(of: #"(draw (CTM [17 0; 0 -17; 0 16.3333]) (glyphs "\p \r") (alpha 0))"#)
        XCTAssertEqual(parts, .list([
            .word("draw"), .list([.word("CTM"), .word("17 0; 0 -17; 0 16.3333")]),
            .list([.word("glyphs"), .word(#"\p \r"#)]), .list([.word("alpha"), .word("0")]),
        ]))
        // A list that does not end, text after the list, and brackets that close nothing are no description.
        XCTAssertNil(DrawnText.parts(of: "(draw (CTM [1 0]"))
        XCTAssertNil(DrawnText.parts(of: "(draw) (draw)"))
        XCTAssertNil(DrawnText.parts(of: ")"))
        XCTAssertNil(DrawnText.parts(of: #"(glyphs "\p"#))
        XCTAssertNil(DrawnText.parts(of: String(repeating: "(", count: 200)))
    }

    func testATextIsItsGlyphsInItsFont() throws {
        let read = try XCTUnwrap(read(draw(#"\O \r \d \e \r \space \four \two \colon \space \dollarsign \nine \period \five \zero \comma \space \eacute \space \germandbls \space \endash \space \quotedblleft \o \k \quotedblright"#)))
        XCTAssertEqual(read.string.string, "Order 42: $9.50, é ß – “ok”")
        XCTAssertEqual(read.lineBreaks, [])
        XCTAssertNil(read.side)
        let font = try XCTUnwrap(font(read, at: 0))
        XCTAssertEqual(font.pointSize, 17)
        var style = Style()
        TextReader.apply(font, to: &style)
        XCTAssertEqual(style.fontWeight, 400)
        XCTAssertEqual(style.fontFamily, "sans-serif")
    }

    func testTheSystemFontsNameSaysItsWeightAndItsDesign() throws {
        func style(_ name: String) throws -> Style {
            var style = Style()
            TextReader.apply(try XCTUnwrap(DrawnText.font(named: name, size: 17)), to: &style)
            return style
        }
        XCTAssertEqual(try style(".SFUI-Regular_wdth_opsz110000_GRAD_wght").fontWeight, 400)
        XCTAssertEqual(try style(".SFUI-Regular_wdth_opsz110000_GRAD_wght1FE0000").fontWeight, 500)
        XCTAssertEqual(try style(".SFUI-Regular_wdth_opsz110000_GRAD_wght24E0000").fontWeight, 600)
        XCTAssertEqual(try style(".SFUI-Regular_wdth_opsz110000_GRAD_wght35C0000").fontWeight, 800)
        XCTAssertEqual(try style(".SFUI-Regular_wdth_opsz110000_GRAD_wght11250A3").fontWeight, 300)
        XCTAssertEqual(try style(".SFUI-Semibold").fontWeight, 600)
        XCTAssertEqual(try style(".SFUI-RegularItalic_opsz110000_YAXS_wght").italic, true)
        XCTAssertEqual(try style(".SFUIMono-Regular").fontFamily, "monospace")
        XCTAssertEqual(try style(".NewYork-Regular_opsz110000_wght_GRAD").fontFamily, "serif")
        XCTAssertEqual(try style(".SFUIRounded-Regular").fontFamily, "sans-serif")
        XCTAssertEqual(try style("Georgia").fontFamily, "Georgia")
        // A font of the system's that the SDK does not know, and a font that is not there.
        XCTAssertNil(DrawnText.font(named: ".SomeOtherUIFont-Regular", size: 17))
        XCTAssertNil(DrawnText.font(named: "NoSuchFontAtAll", size: 17))
    }

    func testEveryLineIsALineBreak() throws {
        let read = try XCTUnwrap(read(
            draw(#"\T \h \e \space"#, baseline: 16.3333) + draw(#"\f \i \r \s \t \space"#, baseline: 38.3333) + draw(#"\l \i \n \e"#, baseline: 60.3333)
        ))
        XCTAssertEqual(read.string.string, "The first line")
        XCTAssertEqual(read.lineBreaks, [4, 10])
        XCTAssertEqual(read.side, "left")
        // A line that the text ended itself has its line break in the text.
        let ended = try XCTUnwrap(self.read(draw(#"\f \i \r \s \t"#, baseline: 16.3333) + draw(#"\s \e \c \o \n \d"#, baseline: 38.3333)))
        XCTAssertEqual(ended.string.string, "first\nsecond")
        XCTAssertEqual(ended.lineBreaks, [6])
        // Lines that share their middle are centered, and lines that share their end sit on the right.
        let centered = try XCTUnwrap(self.read(draw(#"\a \b \c \d \e"#, x: 10, baseline: 16.3333) + draw(#"\a \b \c"#, x: 18.7, baseline: 38.3333)))
        XCTAssertEqual(centered.side, "center")
        let right = try XCTUnwrap(self.read(draw(#"\a \b \c \d \e"#, x: 10, baseline: 16.3333) + draw(#"\a \b \e"#, x: 27, baseline: 38.3333)))
        XCTAssertEqual(right.side, "right")
    }

    func testRunsOnOneLineAreOneLine() throws {
        let read = try XCTUnwrap(read(
            draw(#"\B \o \l \d \space"#, font: ".SFUI-Regular_wdth_opsz110000_GRAD_wght24E0000")
                + draw(#"\m \o \n \o"#, x: 43, font: ".SFUIMono-Regular") + draw(#"\ellipsis"#, x: 80)
        ))
        XCTAssertEqual(read.string.string, "Bold mono…")
        XCTAssertEqual(read.lineBreaks, [])
        let node = Node(id: 1, type: .text, frame: CGRect(x: 0, y: 0, width: 100, height: 21))
        TextReader.fill(node, shown: read.string, lineBreaks: read.lineBreaks, side: read.side, rightToLeft: false)
        XCTAssertEqual(node.text, "Bold mono…")
        XCTAssertEqual(node.lineBreaks, [])
        XCTAssertEqual(node.style.textAlign, "left")
        XCTAssertEqual(node.style.fontWeight, 600)
        // The runs are not spaced alike, and a span cannot take spacing away: no run's spacing is the text's
        // (specs/format/wireframes.md#spans, rule 3).
        XCTAssertNil(node.style.letterSpacing)
        XCTAssertEqual(node.spans?.first(where: { $0.start == 5 })?.style.fontFamily, "monospace")
    }

    func testLetterSpacingIsTheDistanceTheGlyphsAreMovedApart() throws {
        let font = UIFont.systemFont(ofSize: 17) as CTFont
        func line(_ letters: String, spacing: CGFloat) -> String {
            var x: CGFloat = 0
            var places: [String] = []
            var names: [String] = []
            for letter in letters.unicodeScalars {
                var unit = UniChar(letter.value)
                var glyph: CGGlyph = 0
                CTFontGetGlyphsForCharacters(font, &unit, &glyph, 1)
                names.append("\\" + String(letter))
                places.append("\(Double(x / 17)) 0")
                x += CGFloat(CTFontGetAdvancesForGlyphs(font, .horizontal, &glyph, nil, 1)) + spacing
            }
            return "      (draw (CTM [17 0; 0 -17; 0 16.3333])\n        (font \"name(.SFUI-Regular_wdth_opsz110000_GRAD_wght)\")\n"
                + "        (glyphs \"\(names.joined(separator: " "))\")\n        (positions \"\(places.joined(separator: " "))\")\n        (rendering-style \"61\") (color \"rgb(1, 1, 1)\"))\n"
        }
        let wide = try XCTUnwrap(read(line("kerned", spacing: 3)))
        XCTAssertEqual(wide.string.string, "kerned")
        XCTAssertEqual((wide.string.attribute(.kern, at: 0, effectiveRange: nil) as? NSNumber)?.doubleValue ?? 0, 3, accuracy: 0.11)
        // The little that the system font is set tighter by itself is no letter spacing.
        let plain = try XCTUnwrap(read(line("kerned", spacing: -0.4)))
        XCTAssertNil(plain.string.attribute(.kern, at: 0, effectiveRange: nil))
    }

    func testGlyphNamesOfEveryKind() throws {
        // A name with an ending the font gives no character for is read without it: a small capital.
        XCTAssertEqual(read(draw(#"\C.sc \A.sc \P.sc \S.sc"#))?.string.string, "CAPS")
        // A name of the font's own for a letter of another script, and the letter mu, not the micro sign.
        XCTAssertEqual(read(draw(#"\Pe.cyrl \er.cyrl \Omega.grek \mu.grek"#))?.string.string, "ПрΩμ")
        // A name that says the character itself.
        XCTAssertEqual(read(draw(#"\uni0041 \u1F600"#))?.string.string, "A😀")
        // Glyphs that are not drawn hold the place of an emoji. They are in the text, in its color.
        let emoji = try XCTUnwrap(read(draw(#"\h \i \space"#) + draw(#"\u1F600"#, x: 30, font: ".AppleColorEmojiUI", more: "(alpha 0) ")))
        XCTAssertEqual(emoji.string.string, "hi 😀")
        XCTAssertEqual((emoji.string.attribute(.foregroundColor, at: 3, effectiveRange: nil) as? UIColor).flatMap { Colors.hex($0) }, "#ffffff")
    }

    func testAFontIOSFallsBackToIsFoundByItsName() throws {
        // The name iOS gives the font it draws a Chinese character with, and the glyph of the character
        // for "day", by its number. It is that character, and not the radical that shares its glyph.
        let base = UIFont.systemFont(ofSize: 17) as CTFont
        let fallback = CTFontCreateForString(base, "日" as CFString, CFRange(location: 0, length: 1))
        let name = CTFontCopyPostScriptName(fallback) as String
        try XCTSkipUnless(name.hasPrefix("."), "this simulator draws Chinese with a font that is no fallback font")
        var unit: UniChar = 0x65E5
        var glyph: CGGlyph = 0
        XCTAssertTrue(CTFontGetGlyphsForCharacters(fallback, &unit, &glyph, 1))
        XCTAssertEqual(read(draw("\\gid\(glyph)", font: name))?.string.string, "日")
    }

    func testWhatIsNotUnderstoodIsNoText() {
        // A picture, such as an emoji drawn by itself.
        XCTAssertNil(DrawnText.read(description(#"      (draw (CTM [1 0; 0 -1; 3 19]) (rect "34 -4 20 20") (image "placeholder(1, 64, 64, 1)"))"#)) { $0 })
        // A glyph the font has no character for, and a glyph by a number in a font that is not known.
        XCTAssertNil(read(draw(#"\a \nosuchglyphname"#)))
        XCTAssertNil(read(draw(#"\gid208"#, font: ".SomeOtherUIFont-Regular")))
        // A script whose glyphs are not in the order of its text.
        XCTAssertNil(read(draw(#"\uni0627.fina \uni0645.init"#)))
        XCTAssertNil(read(draw(#"\uni0E44 \uni0E17"#)))
        XCTAssertNil(read(draw(#"\uni093F \uni0915"#)))
        // Glyphs that are turned, a word the SDK does not know, and a line above the one before.
        XCTAssertNil(DrawnText.read(description(draw(#"\a"#).replacingOccurrences(of: "[17.0 0; 0 -17.0;", with: "[12 12; 12 -12;"))) { $0 })
        XCTAssertNil(DrawnText.read(description(draw(#"\a"#).replacingOccurrences(of: "(rendering-style", with: "(shadow \"1\") (rendering-style"))) { $0 })
        XCTAssertNil(read(draw(#"\a"#, baseline: 40) + draw(#"\b"#, baseline: 16)))
        // Nothing, another list around it, and more than the SDK reads.
        XCTAssertNil(read(""))
        XCTAssertNil(DrawnText.read("(display-list (layer (contents)) (layer (contents)))") { $0 })
        XCTAssertNil(DrawnText.read("<RBDisplayListContents: 0x600000c0a100>") { $0 })
        XCTAssertNil(read(String(repeating: draw(#"\a \b \c \d \e \f \g \h"#), count: 400)))
    }

    func testALineUnderATextAndThroughIt() throws {
        func line(at y: CGFloat) -> String {
            "      (draw (CTM [1 0; 0 -1; 0 16.3333])\n        (stroked-path \"0 \(y) m 45 \(y) l\")\n"
                + "        (transform \"matrix(1, 0; 0, -1; -0, 16.3333)\") (line-width \"1\")\n        (color \"rgb(1, 1, 1)\"))\n"
        }
        let under = try XCTUnwrap(read(draw(#"\u \n \d \e \r"#) + line(at: 18.8333)))
        XCTAssertNotNil(under.string.attribute(.underlineStyle, at: 0, effectiveRange: nil))
        XCTAssertNil(under.string.attribute(.strikethroughStyle, at: 0, effectiveRange: nil))
        let through = try XCTUnwrap(read(draw(#"\s \t \r \i \k \e"#) + line(at: 11.8333)))
        XCTAssertNotNil(through.string.attribute(.strikethroughStyle, at: 5, effectiveRange: nil))
        // A line that is not level is not one of the two.
        XCTAssertNil(read(draw(#"\a"#) + line(at: 18).replacingOccurrences(of: "45 18.0 l", with: "45 30 l")))
    }

    func testTheColorIsTheOneTheEffectsAroundItGive() {
        let white = DrawnText.Tone.white
        // The style of a text on a material: white, multiplied by black that is nearly whole.
        let primary: [DrawnText.Filter] = [.multiply(.init(red: 0, green: 0, blue: 0, alpha: 0.96)), .multiply(.init(red: 0, green: 0, blue: 0, alpha: 1))]
        XCTAssertEqual(DrawnText.tinted(white, by: primary, dark: false).hex, "#000000f5")
        XCTAssertEqual(DrawnText.tinted(white, by: [], dark: false).hex, "#ffffff")
        // The second level of iOS 26.5: made from what is behind, which is white in light and black in dark.
        let light: [CGFloat] = [
            1.551948, -0.8804954, -0.169953, 0, 0.04425, -0.4477795, 1.12044, -0.171161, 0, 0.04425,
            -0.4489875, -0.8786834, 1.829171, 0, 0.04425, 0, 0, 0, 1, 0,
        ]
        XCTAssertEqual(DrawnText.tinted(white, by: [.vibrant(light)], dark: false).hex, "#8b8b8b")
        let dark: [CGFloat] = [
            1.173492, -0.641661, -0.123831, 0, 0.556, -0.326304, 0.859041, -0.124737, 0, 0.556,
            -0.32721, -0.640302, 1.375512, 0, 0.556, 0, 0, 0, 1, 0,
        ]
        XCTAssertEqual(DrawnText.tinted(white, by: [.vibrant(dark)], dark: true).hex, "#8e8e8e")
        // A matrix that is not whole changes nothing.
        XCTAssertEqual(DrawnText.tinted(white, by: [.vibrant([1, 2, 3])], dark: false).hex, "#ffffff")
    }

    // MARK: SwiftUI

    private func all(in node: Node) -> [Node] {
        [node] + node.children.flatMap(all)
    }

    /// Puts a SwiftUI view on a window and reads it once SwiftUI has drawn the text "ready".
    private func read<Screen: View>(_ screen: Screen, dark: Bool = false) throws -> Node {
        let host = UIHostingController(rootView: ZStack(alignment: .topLeading) {
            Color.orange
            VStack(alignment: .leading, spacing: 8) {
                Text("ready").foregroundStyle(Color.black)
                screen
            }
        })
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.overrideUserInterfaceStyle = dark ? .dark : .light
        window.rootViewController = host
        window.isHidden = false
        window.layoutIfNeeded()
        windows.append(window)
        let reader = TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
        var root: Node?
        for _ in 0..<40 {
            RunLoop.main.run(until: Date().addingTimeInterval(0.05))
            root = try reader.read(key: window, windows: [window])
            if let root, all(in: root).contains(where: { $0.text == "ready" }) { break }
        }
        let read = try XCTUnwrap(root)
        try XCTSkipUnless(all(in: read).contains { $0.text == "ready" }, "SwiftUI draws nothing in a test with no app around it")
        return read
    }

    private func text(_ text: String, in root: Node) throws -> Node {
        try XCTUnwrap(all(in: root).first { $0.type == .text && $0.text == text }, "no text \(text)")
    }

    func testATextOverAMaterialIsAText() throws {
        let root = try read(VStack(alignment: .leading, spacing: 8) {
            Text("Order 42: $9.50").padding(12).background(.regularMaterial)
            Text("Quiet").foregroundStyle(.secondary).padding(12).background(.thinMaterial)
            Text("Semibold title").font(.title2.weight(.semibold)).padding(12).background(.regularMaterial)
            Text("The first line is long enough to wrap onto a second line of text here").frame(width: 200).padding(12).background(.regularMaterial)
        })
        XCTAssertFalse(all(in: root).contains { $0.type == .placeholder }, "a text over a material is not a placeholder")
        let order = try text("Order 42: $9.50", in: root)
        XCTAssertEqual(order.style.color, "#000000f5")
        XCTAssertEqual(order.style.fontSize, 17)
        XCTAssertEqual(order.style.fontWeight, 400)
        XCTAssertEqual(order.style.fontFamily, "sans-serif")
        XCTAssertEqual(order.lineBreaks, [])
        // Its box holds the line, from the top of the text's own box.
        XCTAssertGreaterThan(order.frame.height, 16)
        XCTAssertLessThan(order.frame.height, 23)
        // A style that takes its color from what is behind: grey, on what is taken for white.
        let quiet = try text("Quiet", in: root)
        let grey = try XCTUnwrap(quiet.style.color)
        XCTAssertTrue(grey.hasPrefix("#") && grey.count == 7 && grey != "#000000" && grey != "#ffffff", grey)
        XCTAssertEqual(try text("Semibold title", in: root).style.fontWeight, 600)
        XCTAssertEqual(try text("Semibold title", in: root).style.fontSize, 22)
        let lines = try text("The first line is long enough to wrap onto a second line of text here", in: root)
        XCTAssertEqual(lines.lineBreaks?.count, 2)
        XCTAssertEqual(lines.style.textAlign, "left")
    }

    func testATextOverAMaterialInTheDarkAppearance() throws {
        let root = try read(VStack(alignment: .leading, spacing: 8) {
            Text("Bright").padding(12).background(.regularMaterial)
            Text("Quiet").foregroundStyle(.secondary).padding(12).background(.regularMaterial)
        }, dark: true)
        XCTAssertEqual(try text("Bright", in: root).style.color?.prefix(7), "#ffffff")
        let quiet = try XCTUnwrap(try text("Quiet", in: root).style.color)
        XCTAssertTrue(quiet > "#606060" && quiet < "#c0c0c0", quiet)
    }

    func testATextOverAMaterialIsMaskedLikeAnyText() throws {
        let root = try read(VStack(alignment: .leading, spacing: 8) {
            Text("Card 4242").rrMask().padding(12).background(.regularMaterial)
            Text("Shown").padding(12).background(.regularMaterial)
        })
        Privacy(options: RecordOptions()).apply(to: root)
        let texts = all(in: root).filter { $0.type == .text }.compactMap(\.text)
        XCTAssertFalse(texts.contains("Card 4242"))
        XCTAssertTrue(texts.contains(Privacy.maskText("Card 4242")))
        XCTAssertTrue(texts.contains("Shown"))
        XCTAssertEqual(all(in: root).first { $0.text == Privacy.maskText("Card 4242") }?.masked, true)
    }

    func testATextTheSDKCannotReadStaysAPlaceholder() throws {
        let root = try read(Text("مرحبا").padding(12).background(.regularMaterial))
        XCTAssertFalse(all(in: root).contains { $0.type == .text && $0.text != "ready" })
        XCTAssertEqual(all(in: root).first { $0.type == .placeholder }?.label, "drawing")
    }

    func testASymbolOverAMaterialHasTheColorOfItsStyle() throws {
        let root = try read(Label("Bag", systemImage: "bag").padding(12).background(.regularMaterial))
        XCTAssertEqual(try text("Bag", in: root).style.color, "#000000f5")
        let icon = try XCTUnwrap(all(in: root).first { $0.type == .image })
        // iOS 17 draws a symbol over a material another way, which the SDK records with no pixels.
        if #unavailable(iOS 18), icon.src == nil { throw XCTSkip("iOS 17 draws a symbol over a material through a mask") }
        let source = try XCTUnwrap(icon.src)
        let data = try XCTUnwrap(Data(base64Encoded: String(source.dropFirst("data:image/png;base64,".count))))
        let image = try XCTUnwrap(UIImage(data: data)?.cgImage)
        // The picture is drawn onto white: a symbol in the style of its place is dark, where it was white before.
        var pixels = [UInt8](repeating: 255, count: image.width * image.height * 4)
        let context = try XCTUnwrap(CGContext(
            data: &pixels, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.setFillColor(UIColor.white.cgColor)
        context.fill(CGRect(x: 0, y: 0, width: image.width, height: image.height))
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        let darkest = stride(from: 0, to: pixels.count, by: 4).map { pixels[$0] }.min() ?? 255
        XCTAssertLessThan(darkest, 80)
    }
}
