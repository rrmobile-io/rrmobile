import SwiftUI
import UIKit
import XCTest
@testable import RRMobileRecorder

/// An app's own UIKit screens (specs/feature-specs/009-uikit.md): markers and identifiers on UIKit
/// views, the layers an app adds, what a view draws in `draw(_:)`, and the toolkit of a screen.
@MainActor
final class UIKitTests: XCTestCase {
    private func reader() -> TreeReader {
        TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
    }

    private func read(_ view: UIView, with reader: TreeReader? = nil) throws -> Node {
        try XCTUnwrap((reader ?? self.reader()).view(view, at: view.frame.origin, context: .init(), collapse: false))
    }

    private func label(_ text: String, in parent: UIView) -> UILabel {
        let label = UILabel(frame: CGRect(x: 0, y: 0, width: 200, height: 24))
        label.text = text
        parent.addSubview(label)
        return label
    }

    private func all(_ node: Node) -> [Node] {
        [node] + node.children.flatMap(all)
    }

    // MARK: Markers (rules 5 to 8)

    func testTheMethodsAndTheFieldSetTheSameWords() {
        let view = UIView()
        view.rrMask()
        view.rrIgnore()
        XCTAssertEqual(view.rrClass, "rr-mask rr-ignore")
        view.rrMask(false)
        XCTAssertEqual(view.rrClass, "rr-ignore")
        // A storyboard sets the field by its key.
        view.setValue("rr-block  rr-unmask", forKey: "rrClass")
        XCTAssertEqual(UIKitMarkers.words(of: view), [.block, .unmask])
        view.rrBlock(false)
        XCTAssertEqual(view.rrClass, "rr-unmask")
        view.rrUnmask(false)
        XCTAssertNil(view.rrClass)
    }

    func testAWordThatIsNoneOfTheFourIsNoMarker() {
        XCTAssertEqual(UIKitMarkers.words(in: "card rr-mask RR-BLOCK rr-blocked"), [.mask])
        XCTAssertEqual(UIKitMarkers.words(in: ""), [])
    }

    func testABlockedViewIsAPlaceholder() throws {
        let box = UIView(frame: CGRect(x: 0, y: 0, width: 200, height: 100))
        _ = label("Account 1234", in: box)
        box.rrClass = "rr-block"
        let node = try read(box)
        XCTAssertEqual(node.type, .placeholder)
        XCTAssertEqual(node.label, "blocked")
        XCTAssertTrue(node.children.isEmpty)
    }

    func testAMaskHoldsForEverythingInside() throws {
        let box = UIView(frame: CGRect(x: 0, y: 0, width: 200, height: 100))
        box.backgroundColor = .white
        let inner = label("Jane Doe", in: box)
        box.rrMask()
        let node = try read(box)
        let text = try XCTUnwrap(all(node).first { $0.type == .text })
        XCTAssertEqual(text.maskDecision, true)
        // An unmask marker inside it wins for the view it is on.
        inner.rrUnmask()
        let again = try XCTUnwrap(all(try read(box)).first { $0.type == .text })
        XCTAssertEqual(again.maskDecision, false)
    }

    func testAViewThatCarriesBothIsMasked() throws {
        let box = UIView(frame: CGRect(x: 0, y: 0, width: 200, height: 100))
        box.backgroundColor = .white
        _ = label("Jane Doe", in: box)
        box.rrClass = "rr-unmask rr-mask"
        let text = try XCTUnwrap(all(try read(box)).first { $0.type == .text })
        XCTAssertEqual(text.maskDecision, true)
    }

    func testAnUnmaskOnAPasswordFieldItselfUnmasksIt() throws {
        let field = UITextField(frame: CGRect(x: 0, y: 0, width: 200, height: 34))
        field.text = "secret"
        field.isSecureTextEntry = true
        field.rrUnmask()
        let node = try read(field)
        XCTAssertTrue(node.isPassword)
        XCTAssertTrue(node.unmaskedItself)
    }

    func testIgnoreHoldsForTheInputsInside() throws {
        let box = UIView(frame: CGRect(x: 0, y: 0, width: 200, height: 100))
        box.backgroundColor = .white
        let field = UITextField(frame: CGRect(x: 0, y: 0, width: 200, height: 34))
        field.text = "query"
        box.addSubview(field)
        box.rrIgnore()
        let input = try XCTUnwrap(all(try read(box)).first { $0.type == .input })
        XCTAssertTrue(input.ignored)
    }

    func testAMarkerOnAUIKitViewHoldsForSwiftUIInside() throws {
        let host = UIHostingController(rootView: Text("Inside SwiftUI").frame(width: 200, height: 40))
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let box = UIView(frame: CGRect(x: 0, y: 100, width: 300, height: 100))
        box.backgroundColor = .white
        host.view.frame = CGRect(x: 0, y: 0, width: 300, height: 100)
        box.addSubview(host.view)
        let root = UIViewController()
        root.view.addSubview(box)
        window.rootViewController = root
        window.isHidden = false
        box.rrBlock()
        let reader = reader()
        let node = try reader.read(key: window, windows: [window])
        XCTAssertTrue(all(node).contains { $0.label == "blocked" })
        XCTAssertFalse(all(node).contains { $0.text?.contains("Inside") == true })
        window.isHidden = true
    }

    // MARK: Identifiers (rules 9 to 11)

    func testTheIdentifierIsTheAccessibilityIdentifier() throws {
        let view = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
        view.backgroundColor = .red
        view.rrIdentifier("card")
        XCTAssertEqual(view.accessibilityIdentifier, "card")
        XCTAssertEqual(try read(view).identifier, "card")
    }

    func testTheImageURLMarkerOfAnImageView() throws {
        let image = UIImageView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        image.image = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4)).image { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 2, height: 4))
            UIColor.blue.setFill()
            context.fill(CGRect(x: 2, y: 0, width: 2, height: 4))
        }
        image.rrImageUrl(URL(string: "https://example.com/photo.jpg"))
        let node = try read(image)
        XCTAssertEqual(node.src, "https://example.com/photo.jpg")
        XCTAssertTrue(node.hasNetworkSrc)
        // Only a network address is an image URL.
        image.rrImageUrl("data:image/png;base64,AAAA")
        XCTAssertNil(try read(image).src)
        image.rrImageUrl(nil as String?)
        XCTAssertNil(try read(image).src)
    }

    func testATintedPictureLargerThanAnIconHasItsURL() throws {
        let ring = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).image { _ in
            UIColor.black.setFill()
            UIBezierPath(ovalIn: CGRect(x: 0, y: 0, width: 8, height: 8)).fill()
        }.withRenderingMode(.alwaysTemplate)
        let image = UIImageView(image: ring)
        image.tintColor = .red
        image.rrImageUrl("https://example.com/ring.png")
        // Small, the picture is recorded with its pixels and the URL is not used.
        image.frame = CGRect(x: 0, y: 0, width: 24, height: 24)
        XCTAssertEqual(try read(image).src?.hasPrefix("data:image/png"), true)
        // Larger than an icon, it has no pixels, and its URL is recorded.
        image.frame = CGRect(x: 0, y: 0, width: 64, height: 64)
        let large = try read(image)
        XCTAssertEqual(large.src, "https://example.com/ring.png")
        XCTAssertTrue(large.hasNetworkSrc)
    }

    // MARK: Layers (rules 12 to 17)

    func testAShapeLayerIsItsPath() throws {
        let box = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        let ring = CAShapeLayer()
        ring.path = UIBezierPath(ovalIn: CGRect(x: 10, y: 10, width: 80, height: 80)).cgPath
        ring.fillColor = nil
        ring.strokeColor = UIColor(red: 0, green: 0, blue: 1, alpha: 1).cgColor
        ring.lineWidth = 8
        ring.lineCap = .round
        ring.strokeEnd = 0.6
        box.layer.addSublayer(ring)
        let node = try read(box)
        let image = try XCTUnwrap(all(node).first { $0.type == .image })
        XCTAssertEqual(image.frame, CGRect(x: 6, y: 6, width: 88, height: 88))
        guard case .object(let vector) = image.vector, case .array(let children) = vector["children"],
              case .object(let group) = children.first, case .array(let paths) = group["children"],
              case .object(let path) = paths.first else { return XCTFail("No drawing") }
        XCTAssertEqual(path["stroke"], "#0000ff")
        XCTAssertNil(path["fill"])
        XCTAssertEqual(path["strokeWidth"], 8)
        XCTAssertEqual(path["lineCap"], "round")
        XCTAssertEqual(path["trim"], [0, 0.6, 0])
    }

    func testGradientLayers() throws {
        func gradient(_ type: CAGradientLayerType) throws -> Node {
            let box = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 50))
            let layer = CAGradientLayer()
            layer.frame = box.bounds
            layer.type = type
            layer.colors = [UIColor.red.cgColor, UIColor.blue.cgColor]
            layer.startPoint = CGPoint(x: 0, y: 0.5)
            layer.endPoint = CGPoint(x: 1, y: 0.5)
            box.layer.addSublayer(layer)
            return try XCTUnwrap(try read(box).children.first)
        }
        let axial = try gradient(.axial)
        XCTAssertEqual(axial.style.backgroundGradient?.linear, true)
        XCTAssertEqual(axial.style.backgroundGradient?.stops.map(\.color), ["#ff0000", "#0000ff"])
        XCTAssertEqual(axial.style.backgroundGradient?.from, CGPoint(x: 0, y: 0.5))
        let radial = try gradient(.radial)
        XCTAssertEqual(radial.style.backgroundGradient?.linear, false)
        let conic = try gradient(.conic)
        XCTAssertNil(conic.style.backgroundGradient)
        XCTAssertEqual(conic.style.backgroundColor, "#ff0000")
    }

    func testATextLayerIsAText() throws {
        let box = UIView(frame: CGRect(x: 0, y: 0, width: 200, height: 50))
        let text = CATextLayer()
        text.frame = CGRect(x: 10, y: 10, width: 180, height: 30)
        text.string = "Layer text"
        text.fontSize = 20
        text.foregroundColor = UIColor(red: 1, green: 0, blue: 0, alpha: 1).cgColor
        text.alignmentMode = .center
        box.layer.addSublayer(text)
        let node = try XCTUnwrap(all(try read(box)).first { $0.type == .text })
        XCTAssertEqual(node.text, "Layer text")
        XCTAssertEqual(node.style.fontSize, 20)
        XCTAssertEqual(node.style.color, "#ff0000")
        XCTAssertEqual(node.style.textAlign, "center")
    }

    func testATextLayerGoesByItsScriptAndCoreTextsColor() throws {
        let box = UIView(frame: CGRect(x: 0, y: 0, width: 200, height: 50))
        box.semanticContentAttribute = .forceRightToLeft
        let text = CATextLayer()
        text.frame = CGRect(x: 0, y: 0, width: 200, height: 30)
        let coreText = NSAttributedString.Key(kCTForegroundColorAttributeName as String)
        text.string = NSAttributedString(string: "Accent", attributes: [.font: UIFont.systemFont(ofSize: 17), coreText: UIColor(red: 1, green: 0, blue: 0, alpha: 1).cgColor])
        box.layer.addSublayer(text)
        let reader = TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.semanticContentAttribute = .forceRightToLeft
        window.addSubview(box)
        window.isHidden = false
        defer { window.isHidden = true }
        let root = try reader.read(key: window, windows: [window])
        let node = try XCTUnwrap(all(root).first { $0.type == .text })
        XCTAssertEqual(node.style.color, "#ff0000")
        XCTAssertNotEqual(node.style.textAlign, "right")
        XCTAssertTrue(Layers.isRightToLeft("שלום עולם, מה שלומך היום"))
        XCTAssertFalse(Layers.isRightToLeft("Hello"))
    }

    func testLayersAreDrawnAmongTheSubviewsByTheirOrder() throws {
        let box = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        let back = UIView(frame: CGRect(x: 0, y: 0, width: 50, height: 50))
        back.backgroundColor = .red
        box.addSubview(back)
        let middle = CALayer()
        middle.frame = CGRect(x: 10, y: 10, width: 50, height: 50)
        middle.backgroundColor = UIColor.green.cgColor
        box.layer.addSublayer(middle)
        let front = UIView(frame: CGRect(x: 20, y: 20, width: 50, height: 50))
        front.backgroundColor = .blue
        box.addSubview(front)
        XCTAssertEqual(try read(box).children.map(\.style.backgroundColor), ["#ff0000", "#00ff00", "#0000ff"])
        // A layer raised by its zPosition is drawn in front.
        middle.zPosition = 1
        XCTAssertEqual(try read(box).children.map(\.style.backgroundColor), ["#ff0000", "#0000ff", "#00ff00"])
    }

    func testLayersThatTheSDKCannotReadArePlaceholders() throws {
        let box = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        let emitter = CAEmitterLayer()
        emitter.frame = box.bounds
        box.layer.addSublayer(emitter)
        let node = try XCTUnwrap(try read(box).children.first)
        XCTAssertEqual(node.type, .placeholder)
        XCTAssertEqual(node.label, "drawing")
    }

    func testAHiddenLayerIsLeftOut() throws {
        let box = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        let layer = CALayer()
        layer.frame = box.bounds
        layer.backgroundColor = UIColor.red.cgColor
        layer.isHidden = true
        box.layer.addSublayer(layer)
        XCTAssertTrue(try read(box).children.isEmpty)
    }

    func testACircularMaskClipsWithRoundCorners() throws {
        let view = UIView(frame: CGRect(x: 0, y: 0, width: 80, height: 80))
        view.backgroundColor = .red
        let mask = CAShapeLayer()
        mask.path = UIBezierPath(ovalIn: view.bounds).cgPath
        view.layer.mask = mask
        let node = try read(view)
        XCTAssertTrue(node.style.clip)
        let radius = try XCTUnwrap(node.style.borderRadius?.first)
        XCTAssertEqual(radius, 40, accuracy: 1)

        let rounded = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 80))
        rounded.backgroundColor = .red
        let roundMask = CAShapeLayer()
        roundMask.path = UIBezierPath(roundedRect: rounded.bounds, cornerRadius: 16).cgPath
        rounded.layer.mask = roundMask
        XCTAssertEqual(try XCTUnwrap(try read(rounded).style.borderRadius?.first), 16, accuracy: 1.5)

        // A star cuts at the box only.
        let star = UIView(frame: CGRect(x: 0, y: 0, width: 80, height: 80))
        star.backgroundColor = .red
        let starMask = CAShapeLayer()
        let path = UIBezierPath()
        path.move(to: CGPoint(x: 40, y: 0))
        path.addLine(to: CGPoint(x: 50, y: 30))
        path.addLine(to: CGPoint(x: 80, y: 30))
        path.addLine(to: CGPoint(x: 55, y: 50))
        path.addLine(to: CGPoint(x: 65, y: 80))
        path.addLine(to: CGPoint(x: 40, y: 60))
        path.addLine(to: CGPoint(x: 15, y: 80))
        path.addLine(to: CGPoint(x: 25, y: 50))
        path.addLine(to: CGPoint(x: 0, y: 30))
        path.addLine(to: CGPoint(x: 30, y: 30))
        path.close()
        starMask.path = path.cgPath
        star.layer.mask = starMask
        let cut = try read(star)
        XCTAssertTrue(cut.style.clip)
        XCTAssertNil(cut.style.borderRadius)
    }

    // MARK: Drawing in code (rules 18 to 21)

    private final class Sketch: UIView {
        override func draw(_ rect: CGRect) {
            UIColor.red.setFill()
            UIRectFill(rect)
        }
    }

    private final class Plain: UIView {}

    private final class Scribble: UIView {
        override class var layerClass: AnyClass { Pad.self }
    }

    private final class Pad: CALayer {
        override func draw(in context: CGContext) {}
    }

    func testAViewThatDrawsInCodeHoldsAPlaceholderBehindItsSubviews() throws {
        let sketch = Sketch(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        sketch.backgroundColor = .white
        let button = UIView(frame: CGRect(x: 10, y: 10, width: 20, height: 20))
        button.backgroundColor = .blue
        sketch.addSubview(button)
        let node = try read(sketch)
        XCTAssertEqual(node.style.backgroundColor, "#ffffff")
        XCTAssertEqual(node.children.map(\.type), [.placeholder, .view])
        XCTAssertEqual(node.children.first?.label, "drawing")
        XCTAssertEqual(node.children.first?.frame, CGRect(x: 0, y: 0, width: 100, height: 100))
        XCTAssertTrue(Layers.drawsItself(sketch))
        XCTAssertFalse(Layers.drawsItself(Plain()))
        // UIKit's own classes do not count.
        XCTAssertFalse(Layers.drawsItself(UIView()))
        XCTAssertFalse(Layers.drawsItself(UILabel()))
    }

    func testAViewWhoseLayerDrawsInCodeHoldsAPlaceholder() throws {
        let scribble = Scribble(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        scribble.backgroundColor = .white
        let node = try read(scribble)
        XCTAssertEqual(node.style.backgroundColor, "#ffffff")
        XCTAssertEqual(node.children.first?.type, .placeholder)
        XCTAssertEqual(node.children.first?.label, "drawing")
    }

    private final class Ring: UIView {
        override class var layerClass: AnyClass { CAShapeLayer.self }
    }

    func testAViewWhoseLayerIsAShapeLayerIsItsPath() throws {
        let ring = Ring(frame: CGRect(x: 0, y: 0, width: 40, height: 40))
        let shape = ring.layer as! CAShapeLayer
        shape.path = UIBezierPath(ovalIn: ring.bounds).cgPath
        shape.fillColor = UIColor.red.cgColor
        let node = try read(ring)
        XCTAssertEqual(all(node).filter { $0.type == .image }.count, 1)
    }

    func testTheLayersInsideAViewOfApplesAreUIKitsOwn() throws {
        let button = UIButton(type: .system)
        button.frame = CGRect(x: 0, y: 0, width: 100, height: 40)
        button.setTitle("Go", for: .normal)
        let gradient = CAGradientLayer()
        gradient.frame = button.bounds
        gradient.colors = [UIColor.red.cgColor, UIColor.blue.cgColor]
        button.layer.insertSublayer(gradient, at: 0)
        XCTAssertFalse(all(try read(button)).contains { $0.style.backgroundGradient != nil })
        XCTAssertTrue(Layers.isApps(UIView()))
        XCTAssertFalse(Layers.isApps(UIStackView()))
    }

    func testAPlainViewInsideAControlOfUIKitsIsUIKits() throws {
        let picker = UIDatePicker(frame: CGRect(x: 0, y: 0, width: 320, height: 216))
        picker.preferredDatePickerStyle = .wheels
        let inside = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        let fade = CAGradientLayer()
        fade.frame = inside.bounds
        fade.colors = [UIColor.clear.cgColor, UIColor.black.cgColor]
        inside.layer.addSublayer(fade)
        picker.addSubview(inside)
        XCTAssertFalse(all(try read(picker)).contains { $0.style.backgroundGradient != nil })
        // A view of the app's inside it is the app's again.
        final class Badge: UIView {}
        let badge = Badge(frame: CGRect(x: 0, y: 0, width: 40, height: 40))
        let shine = CAGradientLayer()
        shine.frame = badge.bounds
        shine.colors = [UIColor.red.cgColor, UIColor.blue.cgColor]
        badge.layer.addSublayer(shine)
        let bar = UIToolbar(frame: CGRect(x: 0, y: 0, width: 320, height: 44))
        bar.addSubview(badge)
        XCTAssertTrue(all(try read(bar)).contains { $0.style.backgroundGradient != nil })
    }

    func testAPictureSetAsALayersContents() throws {
        let box = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        let layer = CALayer()
        layer.frame = CGRect(x: 10, y: 10, width: 50, height: 50)
        layer.contents = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4)).image { _ in }.cgImage
        layer.contentsGravity = .resizeAspectFill
        box.layer.addSublayer(layer)
        let image = try XCTUnwrap(all(try read(box)).first { $0.type == .image })
        XCTAssertEqual(image.fit, "cover")
        XCTAssertNil(image.src)
    }

    func testALabelThatDrawsItsOwnTextIsStillAText() throws {
        final class Boxed: UILabel {
            override func drawText(in rect: CGRect) { super.drawText(in: rect.insetBy(dx: 4, dy: 4)) }
        }
        let label = Boxed(frame: CGRect(x: 0, y: 0, width: 200, height: 30))
        label.text = "Boxed"
        XCTAssertEqual(try read(label).type, .text)
    }

    // MARK: Text as a mask (rule 15)

    private final class GradientView: UIView {
        override class var layerClass: AnyClass { CAGradientLayer.self }
    }

    func testALabelAsAMaskFillsItsLettersWithTheGradient() throws {
        let view = GradientView(frame: CGRect(x: 0, y: 0, width: 200, height: 40))
        let gradient = view.layer as! CAGradientLayer
        gradient.colors = [UIColor.red.cgColor, UIColor.blue.cgColor]
        gradient.startPoint = CGPoint(x: 0, y: 0.5)
        gradient.endPoint = CGPoint(x: 1, y: 0.5)
        let label = UILabel(frame: CGRect(x: 50, y: 0, width: 100, height: 40))
        label.text = "Sale"
        label.textColor = .black
        view.mask = label
        let node = try read(view)
        XCTAssertNil(node.style.backgroundGradient)
        XCTAssertFalse(node.style.clip)
        XCTAssertEqual(node.children.count, 1)
        let text = try XCTUnwrap(node.children.first)
        XCTAssertEqual(text.type, .text)
        XCTAssertEqual(text.text, "Sale")
        XCTAssertEqual(text.frame, CGRect(x: 50, y: 0, width: 100, height: 40))
        XCTAssertNil(text.style.color)
        // The gradient runs over the view's box: in the label's box it starts before it and ends after it.
        let fill = try XCTUnwrap(text.style.colorGradient)
        XCTAssertEqual(fill.stops.map(\.color), ["#ff0000", "#0000ff"])
        XCTAssertEqual(fill.from.x, -0.5, accuracy: 0.001)
        XCTAssertEqual(fill.to.x, 1.5, accuracy: 0.001)
        XCTAssertEqual(fill.from.y, 0.5, accuracy: 0.001)
    }

    func testALabelAsAMaskOverAColorIsATextInThatColor() throws {
        let view = UIView(frame: CGRect(x: 0, y: 0, width: 200, height: 40))
        view.backgroundColor = .red
        let label = UILabel(frame: view.bounds)
        label.text = "Red letters"
        view.mask = label
        let text = try XCTUnwrap(try read(view).children.first)
        XCTAssertEqual(text.text, "Red letters")
        XCTAssertEqual(text.style.color, "#ff0000")
        XCTAssertNil(text.style.colorGradient)
    }

    func testATextLayerAsTheMaskOfAGradientLayer() throws {
        let box = GradientView(frame: CGRect(x: 0, y: 0, width: 200, height: 100))
        let gradient = CAGradientLayer()
        gradient.frame = CGRect(x: 0, y: 0, width: 200, height: 40)
        gradient.colors = [UIColor.red.cgColor, UIColor.blue.cgColor]
        let letters = CATextLayer()
        letters.frame = gradient.bounds
        letters.string = "Layered"
        letters.fontSize = 20
        gradient.mask = letters
        box.layer.addSublayer(gradient)
        let text = try XCTUnwrap(all(try read(box)).first { $0.type == .text })
        XCTAssertEqual(text.text, "Layered")
        XCTAssertNotNil(text.style.colorGradient)
    }

    func testAMaskThatIsNoTextStillClipsAtTheBox() throws {
        let view = GradientView(frame: CGRect(x: 0, y: 0, width: 200, height: 40))
        (view.layer as! CAGradientLayer).colors = [UIColor.red.cgColor, UIColor.blue.cgColor]
        let mask = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 40))
        mask.backgroundColor = .black
        view.mask = mask
        let node = try read(view)
        XCTAssertNotNil(node.style.backgroundGradient)
        XCTAssertTrue(node.style.clip)
        XCTAssertFalse(all(node).contains { $0.type == .text })
    }

    // MARK: Text views (rules 26 to 29)

    private let longText = String(repeating: "The court sneaker returns in full-grain leather with a stitched cupsole. ", count: 3)

    private func shownText(_ frame: CGRect) -> UITextView {
        let view = UITextView(frame: frame)
        view.isEditable = false
        view.isScrollEnabled = false
        view.font = .systemFont(ofSize: 17)
        return view
    }

    func testATextViewHoldsItsTextInsideItsInsets() throws {
        let view = shownText(CGRect(x: 0, y: 0, width: 300, height: 120))
        view.text = "Inset"
        view.textContainerInset = UIEdgeInsets(top: 16, left: 12, bottom: 16, right: 12)
        view.backgroundColor = .white
        let node = try read(view)
        XCTAssertEqual(node.type, .view)
        XCTAssertEqual(node.style.backgroundColor, "#ffffff")
        XCTAssertEqual(node.scroll, .zero)
        let text = try XCTUnwrap(node.children.first)
        XCTAssertEqual(text.type, .text)
        XCTAssertEqual(text.text, "Inset")
        // The inset, and the padding at each end of a line.
        XCTAssertEqual(text.frame.minX, 12 + 5, accuracy: 0.01)
        XCTAssertEqual(text.frame.minY, 16, accuracy: 0.01)
        XCTAssertEqual(text.frame.width, 300 - 24 - 10, accuracy: 0.01)
        view.textContainer.lineFragmentPadding = 0
        XCTAssertEqual(try XCTUnwrap(try read(view).children.first).frame.minX, 12, accuracy: 0.01)
    }

    func testTextFlowsAroundAnExclusionPathInRunsOfLines() throws {
        let view = shownText(CGRect(x: 0, y: 0, width: 300, height: 400))
        view.text = longText
        view.textContainerInset = .zero
        view.textContainer.exclusionPaths = [UIBezierPath(rect: CGRect(x: 0, y: 0, width: 80, height: 60))]
        let box = UIView(frame: CGRect(x: 0, y: 0, width: 72, height: 56))
        box.backgroundColor = .red
        view.addSubview(box)
        view.layoutIfNeeded()
        let node = try read(view)
        let texts = node.children.filter { $0.type == .text }
        XCTAssertGreaterThanOrEqual(texts.count, 2)
        // The lines beside the shape begin after it; those below it at the padding.
        XCTAssertGreaterThanOrEqual(texts[0].frame.minX, 80)
        XCTAssertEqual(texts[1].frame.minX, 5, accuracy: 0.01)
        XCTAssertGreaterThan(texts[1].frame.minY, texts[0].frame.minY)
        XCTAssertEqual(texts.compactMap(\.text).joined(), longText)
        // The view the app put in the text view lies over the text.
        let last = try XCTUnwrap(node.children.last)
        XCTAssertEqual(last.style.backgroundColor, "#ff0000")
        XCTAssertEqual(last.frame.size, CGSize(width: 72, height: 56))
    }

    func testEachTextContainerShowsItsOwnPartOfTheText() throws {
        let storage = NSTextStorage(string: longText, attributes: [.font: UIFont.systemFont(ofSize: 17)])
        let layout = NSLayoutManager()
        storage.addLayoutManager(layout)
        let views = (0..<2).map { index -> UITextView in
            let container = NSTextContainer(size: CGSize(width: 140, height: 60))
            layout.addTextContainer(container)
            let view = UITextView(frame: CGRect(x: CGFloat(index) * 150, y: 0, width: 140, height: 60), textContainer: container)
            view.isEditable = false
            view.isScrollEnabled = false
            view.textContainerInset = .zero
            return view
        }
        let first = try XCTUnwrap(all(try read(views[0])).first { $0.type == .text }?.text)
        let second = try XCTUnwrap(all(try read(views[1])).first { $0.type == .text }?.text)
        XCTAssertTrue(longText.hasPrefix(first + second))
        XCTAssertLessThan((first + second).count, longText.count)
        XCTAssertFalse(second.isEmpty)
    }

    func testReadingATextViewKeepsItOnTextKit2() throws {
        let view = shownText(CGRect(x: 0, y: 0, width: 300, height: 120))
        view.text = "TextKit 2"
        XCTAssertNotNil(view.textLayoutManager)
        _ = try read(view)
        XCTAssertNotNil(view.textLayoutManager)
    }

    // MARK: The toolkit (rules 22 and 23)

    func testTheToolkitOfAScreen() throws {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let root = UIViewController()
        _ = label("UIKit only", in: root.view)
        window.rootViewController = root
        window.isHidden = false
        let reader = reader()
        _ = try reader.read(key: window, windows: [window])
        XCTAssertFalse(reader.sawSwiftUI)

        let host = UIHostingController(rootView: Text("SwiftUI"))
        root.addChild(host)
        host.view.frame = CGRect(x: 0, y: 100, width: 390, height: 100)
        root.view.addSubview(host.view)
        host.didMove(toParent: root)
        _ = try reader.read(key: window, windows: [window])
        XCTAssertTrue(reader.sawSwiftUI)
        window.isHidden = true
    }

    func testTheToolkitIsTheScreenInFronts() throws {
        // A UIKit screen on a navigation stack, with a SwiftUI screen beside it that is still on the
        // screen while it leaves, as a popped screen is while it slides away.
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let page = UIViewController()
        _ = label("UIKit page", in: page.view)
        let navigation = UINavigationController(rootViewController: page)
        window.rootViewController = navigation
        window.isHidden = false
        defer { window.isHidden = true }
        let leaving = UIHostingController(rootView: Text("Leaving"))
        leaving.view.frame = CGRect(x: 200, y: 0, width: 390, height: 844)
        window.addSubview(leaving.view)
        let reader = reader()
        _ = try reader.read(key: window, windows: [window])
        XCTAssertTrue(reader.sawSwiftUI)
        XCTAssertTrue(Recorder.frontController(in: window) === page)
        XCTAssertFalse(reader.sawSwiftUI(inside: page.view))

        // A SwiftUI screen pushed on top is the screen in front.
        leaving.view.removeFromSuperview()
        let pushed = UIHostingController(rootView: Text("Pushed"))
        navigation.pushViewController(pushed, animated: false)
        navigation.view.layoutIfNeeded()
        _ = try reader.read(key: window, windows: [window])
        XCTAssertTrue(Recorder.frontController(in: window) === pushed)
        XCTAssertTrue(reader.sawSwiftUI(inside: pushed.view))
    }

    func testTheMetaEventNamesTheToolkit() {
        guard case .object(let data) = Meta.data(screenName: "home", size: CGSize(width: 390, height: 844), window: nil, includePii: false, toolkit: "uikit"),
              case .object(let rrmobile) = data["rrmobile"] else { return XCTFail("No meta") }
        XCTAssertEqual(rrmobile["toolkit"], "uikit")
    }

    // MARK: The look

    func testTheLookTakesTheLayersAndTheMarkers() {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.isHidden = false
        defer { window.isHidden = true }
        let box = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        window.addSubview(box)
        let ring = CAShapeLayer()
        ring.path = UIBezierPath(ovalIn: box.bounds).cgPath
        ring.strokeColor = UIColor.blue.cgColor
        box.layer.addSublayer(ring)
        let before = Look.signature(of: [window], key: window)
        ring.strokeEnd = 0.5
        let after = Look.signature(of: [window], key: window)
        XCTAssertNotEqual(before, after)
        box.rrMask()
        XCTAssertNotEqual(after, Look.signature(of: [window], key: window))
    }
}
