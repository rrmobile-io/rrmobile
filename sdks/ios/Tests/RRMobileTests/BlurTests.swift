import SwiftUI
import XCTest
@testable import RRMobile

/// Blur (specs/features/006-blur.md): a view that blurs what is behind it, and a view that is drawn blurred.
@MainActor
final class BlurTests: XCTestCase {
    private var windows: [UIWindow] = []

    override func tearDown() {
        windows.forEach { $0.isHidden = true }
        windows = []
        super.tearDown()
    }

    private func reader() -> TreeReader {
        TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
    }

    /// Puts a SwiftUI view on a window and reads it once SwiftUI has drawn the text "ready".
    private func read<Screen: View>(_ screen: Screen, dark: Bool = false) throws -> Node {
        let host = UIHostingController(rootView: ZStack(alignment: .topLeading) {
            Color.orange
            VStack(alignment: .leading, spacing: 8) {
                Text("ready")
                screen
            }
        })
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.overrideUserInterfaceStyle = dark ? .dark : .light
        window.rootViewController = host
        window.isHidden = false
        window.layoutIfNeeded()
        windows.append(window)
        let reader = reader()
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

    private func box(_ width: CGFloat, _ height: CGFloat, in root: Node) throws -> Node {
        try XCTUnwrap(all(in: root).first { abs($0.frame.width - width) < 0.5 && abs($0.frame.height - height) < 0.5 })
    }

    private func alpha(_ hex: String?) -> Int {
        hex.map { Colors.alpha(of: $0) } ?? -1
    }

    // MARK: SwiftUI

    func testAMaterialBlursWhatIsBehindIt() throws {
        let root = try read(Rectangle().fill(.regularMaterial).frame(width: 101, height: 31))
        let material = try box(101, 31, in: root)
        XCTAssertEqual(material.type, .view)
        XCTAssertEqual(material.style.backdropBlur, 59, "twice the radius SwiftUI gives for the regular material")
        XCTAssertNil(material.style.blur)
        XCTAssertTrue(material.children.isEmpty, "the material and its shape are one wireframe")
        // The color is partly transparent, and light in the light appearance.
        let tint = try XCTUnwrap(material.style.backgroundColor)
        XCTAssertTrue((1..<255).contains(alpha(tint)), tint)
        XCTAssertTrue(tint.hasPrefix("#f") || tint.hasPrefix("#e"), tint)
        guard case .object(let style)? = material.style.json() else { return XCTFail("no style") }
        XCTAssertEqual(style["backdropBlur"], .number(59))
        XCTAssertNil(style["blur"])
    }

    func testAThinnerMaterialIsWeakerAndMoreTransparent() throws {
        let root = try read(VStack {
            Rectangle().fill(.regularMaterial).frame(width: 101, height: 31)
            Rectangle().fill(.ultraThinMaterial).frame(width: 102, height: 32)
        })
        let regular = try box(101, 31, in: root)
        let thin = try box(102, 32, in: root)
        let strong = try XCTUnwrap(regular.style.backdropBlur)
        let weak = try XCTUnwrap(thin.style.backdropBlur)
        XCTAssertLessThan(weak, strong)
        XCTAssertGreaterThan(weak, 0)
        XCTAssertLessThan(alpha(thin.style.backgroundColor), alpha(regular.style.backgroundColor))
    }

    func testAMaterialHasTheCornersOfItsShape() throws {
        let root = try read(RoundedRectangle(cornerRadius: 9).fill(.regularMaterial).frame(width: 103, height: 33))
        let material = try box(103, 33, in: root)
        XCTAssertEqual(material.style.backdropBlur, 59)
        XCTAssertEqual(material.style.borderRadius, [9])
    }

    func testAMaterialIsDarkInTheDarkAppearance() throws {
        let root = try read(Rectangle().fill(.regularMaterial).frame(width: 101, height: 31), dark: true)
        let material = try box(101, 31, in: root)
        XCTAssertEqual(material.style.backdropBlur, 59)
        let tint = try XCTUnwrap(material.style.backgroundColor)
        XCTAssertTrue((1..<255).contains(alpha(tint)), tint)
        let first = try XCTUnwrap(Int(tint.dropFirst().prefix(2), radix: 16))
        XCTAssertLessThan(first, 0x60, tint)
    }

    func testABlurredViewHasItsBlurAndItsText() throws {
        let root = try read(Text("blurred").frame(width: 104, height: 34).blur(radius: 6))
        let blurred = try XCTUnwrap(all(in: root).first { $0.style.blur != nil })
        XCTAssertEqual(blurred.style.blur, 12, "twice the radius")
        XCTAssertNil(blurred.style.backdropBlur)
        // A blur is how the view looks. The text is recorded as a text.
        XCTAssertTrue(all(in: blurred).contains { $0.type == .text && $0.text == "blurred" })
        guard case .object(let style)? = blurred.style.json() else { return XCTFail("no style") }
        XCTAssertEqual(style["blur"], .number(12))
    }

    func testABlurOfNothingIsNoBlur() throws {
        let root = try read(Text("sharp").frame(width: 104, height: 34).blur(radius: 0))
        XCTAssertFalse(all(in: root).contains { $0.style.blur != nil || $0.style.backdropBlur != nil })
        XCTAssertNil(Style(backdropBlur: 0, blur: 0).json())
    }

    func testGlassBlursWhatIsBehindItInItsShape() throws {
        guard #available(iOS 26.0, *) else { throw XCTSkip("glass is from iOS 26") }
        let root = try read(Text("glass").frame(width: 105, height: 35).glassEffect())
        let glass = try XCTUnwrap(all(in: root).first { $0.style.backdropBlur != nil })
        XCTAssertEqual(glass.frame.size, CGSize(width: 105, height: 35))
        XCTAssertEqual(glass.style.backdropBlur, 2 * Blur.glassRadius)
        XCTAssertEqual(glass.style.borderRadius, [17.5], "glass is a capsule unless the app gives it a shape")
        XCTAssertTrue((1..<255).contains(alpha(glass.style.backgroundColor)))
    }

    func testAMaterialInABlockedViewIsNotRecorded() throws {
        let root = try read(Rectangle().fill(.regularMaterial).frame(width: 101, height: 31).rrBlock())
        XCTAssertFalse(all(in: root).contains { $0.style.backdropBlur != nil })
        XCTAssertTrue(all(in: root).contains { $0.type == .placeholder && $0.label == "blocked" })
    }

    // MARK: UIKit

    private func read(_ view: UIView, dark: Bool = false) throws -> Node {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.overrideUserInterfaceStyle = dark ? .dark : .light
        window.backgroundColor = .white
        window.addSubview(view)
        window.isHidden = false
        window.layoutIfNeeded()
        windows.append(window)
        RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        return try XCTUnwrap(try reader().view(window, at: .zero, context: .init(), collapse: false))
    }

    func testAnEffectViewWithABlurEffectBlursWhatIsBehindIt() throws {
        let effect = UIVisualEffectView(effect: UIBlurEffect(style: .systemMaterial))
        effect.frame = CGRect(x: 10, y: 20, width: 106, height: 36)
        let label = UILabel(frame: CGRect(x: 4, y: 4, width: 80, height: 20))
        label.text = "over the blur"
        effect.contentView.addSubview(label)
        let root = try read(effect)
        let node = try box(106, 36, in: root)
        XCTAssertEqual(node.style.backdropBlur, 2 * Blur.regularRadius)
        XCTAssertEqual(node.style.backgroundColor, Blur.materialTint(dark: false))
        XCTAssertTrue(all(in: node).contains { $0.text == "over the blur" }, "what the effect view holds is read")
    }

    func testAnEffectViewIsDarkInTheDarkAppearance() throws {
        let effect = UIVisualEffectView(effect: UIBlurEffect(style: .systemMaterial))
        effect.frame = CGRect(x: 10, y: 20, width: 106, height: 36)
        let node = try box(106, 36, in: try read(effect, dark: true))
        XCTAssertEqual(node.style.backgroundColor, Blur.materialTint(dark: true))
    }

    func testAnEffectViewWithNoEffectDoesNotBlur() throws {
        let effect = UIVisualEffectView(effect: nil)
        effect.frame = CGRect(x: 10, y: 20, width: 106, height: 36)
        effect.contentView.backgroundColor = .red
        let root = try read(effect)
        XCTAssertFalse(all(in: root).contains { $0.style.backdropBlur != nil })
    }

    func testAnEffectViewThatOnlyMakesItsContentVibrantDoesNotBlur() throws {
        let effect = UIVisualEffectView(effect: UIVibrancyEffect(blurEffect: UIBlurEffect(style: .systemMaterial)))
        effect.frame = CGRect(x: 10, y: 20, width: 106, height: 36)
        effect.contentView.backgroundColor = .red
        let root = try read(effect)
        XCTAssertFalse(all(in: root).contains { $0.style.backdropBlur != nil })
    }

    func testAnEffectViewOfGlassBlursLessThanAMaterial() throws {
        guard #available(iOS 26.0, *) else { throw XCTSkip("glass is from iOS 26") }
        let effect = UIVisualEffectView(effect: UIGlassEffect())
        effect.frame = CGRect(x: 10, y: 20, width: 106, height: 36)
        let node = try XCTUnwrap(all(in: try read(effect)).first { $0.style.backdropBlur != nil })
        XCTAssertEqual(node.style.backdropBlur, 2 * Blur.glassRadius)
        XCTAssertLessThan(Blur.glassRadius, Blur.regularRadius)
    }

    func testABarThatIsScrolledUnderBlursWhatIsBehindIt() throws {
        let bar = UINavigationBar(frame: CGRect(x: 0, y: 47, width: 390, height: 44))
        let appearance = UINavigationBarAppearance()
        appearance.configureWithDefaultBackground()
        bar.standardAppearance = appearance
        bar.scrollEdgeAppearance = appearance
        bar.items = [UINavigationItem(title: "Title")]
        let root = try read(bar)
        if #available(iOS 26.0, *) {
            // From iOS 26 a bar has no background of its own: the scrolling view under it has an edge.
            XCTAssertFalse(all(in: root).contains { $0.style.backdropBlur == 2 * Blur.regularRadius })
        } else {
            let blurred = try XCTUnwrap(all(in: root).first { $0.style.backdropBlur != nil }, "the bar sets no effect, and blurs")
            XCTAssertEqual(blurred.style.backdropBlur, 2 * Blur.regularRadius)
            XCTAssertEqual(blurred.frame.width, 390)
        }
        XCTAssertTrue(all(in: root).contains { $0.text == "Title" })
    }

    func testTheButtonsOfABarHaveGlassBehindThemFromIOS26() throws {
        guard #available(iOS 26.0, *) else { throw XCTSkip("bar buttons have glass from iOS 26") }
        let bar = UINavigationBar(frame: CGRect(x: 0, y: 47, width: 390, height: 44))
        let item = UINavigationItem(title: "Title")
        item.leftBarButtonItem = UIBarButtonItem(systemItem: .add)
        bar.items = [item]
        // UIKit makes a bar dark over dark content. The glass stays as the window is.
        bar.overrideUserInterfaceStyle = .dark
        let root = try read(bar)
        let glass = try XCTUnwrap(all(in: root).first { $0.style.backdropBlur != nil }, "a bar button's glass")
        XCTAssertEqual(glass.style.backdropBlur, 2 * Blur.glassRadius)
        XCTAssertEqual(glass.style.backgroundColor, Blur.glassTint(dark: false))
        XCTAssertNotNil(glass.style.borderRadius)
        XCTAssertEqual(glass.frame.width, glass.frame.height, "a round button")
    }

    // MARK: The edge of a scrolling view

    /// Views with the names and the places the edge of a scrolling view has on iOS 26.5.
    private func edge(top: Bool, blurs: Bool, lighten: CGFloat, darken: CGFloat) -> UIView {
        let holder = UIView(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let edge = FakeEdge(frame: CGRect(x: 0, y: top ? 0 : 744, width: 390, height: 100))
        let blur = FakeBlur(frame: edge.bounds)
        blur.isHidden = !blurs
        let luminance = FakeLuminance(frame: edge.bounds)
        let replay = FakeReplay(frame: edge.bounds)
        replay.alpha = lighten
        let dark = UIView(frame: edge.bounds)
        dark.backgroundColor = .black
        dark.alpha = darken
        luminance.addSubview(replay)
        luminance.addSubview(dark)
        edge.addSubview(blur)
        edge.addSubview(luminance)
        holder.addSubview(edge)
        return holder
    }

    func testTheEdgeOfAScrollingViewBlursUnderTheBarAndFadesOut() throws {
        let root = try read(edge(top: true, blurs: true, lighten: 0.85, darken: 0))
        let node = try box(390, 100, in: root)
        XCTAssertNil(node.style.backdropBlur, "the blur covers a part of the box")
        let gradient = try XCTUnwrap(node.style.backgroundGradient)
        XCTAssertEqual(gradient.from, CGPoint(x: 0.5, y: 0))
        XCTAssertEqual(gradient.to, CGPoint(x: 0.5, y: 1))
        XCTAssertEqual(gradient.stops.first?.color, "#ffffffd9")
        XCTAssertEqual(gradient.stops.last?.color, "#ffffff00")
        XCTAssertEqual(node.children.count, 1, "what UIKit draws the edge with is not read")
        let blurred = try XCTUnwrap(node.children.first)
        XCTAssertEqual(blurred.style.backdropBlur, 2 * Blur.edgeRadius)
        XCTAssertEqual(blurred.frame, CGRect(x: 0, y: 0, width: 390, height: 100 * Blur.edgeBlurred))
    }

    func testAnEdgeAtTheBottomFadesOutUpwardsAndCanDarken() throws {
        let root = try read(edge(top: false, blurs: false, lighten: 0, darken: 0.25))
        let node = try box(390, 100, in: root)
        XCTAssertTrue(node.children.isEmpty, "this edge does not blur")
        let gradient = try XCTUnwrap(node.style.backgroundGradient)
        XCTAssertEqual(gradient.from, CGPoint(x: 0.5, y: 1))
        XCTAssertEqual(gradient.to, CGPoint(x: 0.5, y: 0))
        XCTAssertEqual(gradient.stops.first?.color, "#00000040")
    }

    func testAnEdgeThatShowsNothingIsNotRecorded() throws {
        let root = try read(edge(top: true, blurs: false, lighten: 0, darken: 0))
        XCTAssertFalse(all(in: root).contains { abs($0.frame.height - 100) < 0.5 })
    }

    // MARK: The material's numbers

    func testAMaterialThatSaysNothingHasTheRegularRadiusAndNoColor() {
        struct Unknown { let filters: [Int] = [] }
        XCTAssertEqual(Blur.material(Unknown()), Blur.Backdrop(blur: 2 * Blur.regularRadius))
        XCTAssertEqual(Blur.material("not a material"), Blur.Backdrop(blur: 2 * Blur.regularRadius))
        XCTAssertFalse(Blur.isGlass(nil))
        XCTAssertFalse(Blur.isGlass("plain"))
    }
}

// The names the Objective-C runtime gives the views of an edge on iOS 26.5, without UIKit's module.
@objc(ScrollEdgeEffectView) private final class FakeEdge: UIView {}
@objc(RRTestEdgePocketBlur) private final class FakeBlur: UIView {}
@objc(RRTestEdgeLuminanceAdjustment) private final class FakeLuminance: UIView {}
@objc(RRTestEdgeBackdropView) private final class FakeReplay: UIView {}
