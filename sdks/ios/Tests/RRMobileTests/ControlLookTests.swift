import AuthenticationServices
import UIKit
import XCTest
@testable import RRMobile

/// UIKit draws parts of its controls with pictures. The SDK reads no pixels of them, and records what
/// each control shows and says it shows (specs/platforms/ios.md#controls, rules 5 to 11).
@MainActor
final class ControlLookTests: XCTestCase {
    private var windows: [UIWindow] = []

    override func tearDown() {
        windows.forEach { $0.isHidden = true }
        windows = []
        super.tearDown()
    }

    /// Puts a view in a window, so that UIKit lays it out as on a screen.
    private func show(_ view: UIView, dark: Bool = false, rightToLeft: Bool = false) {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.overrideUserInterfaceStyle = dark ? .dark : .light
        let controller = UIViewController()
        if rightToLeft { view.semanticContentAttribute = .forceRightToLeft }
        controller.view.addSubview(view)
        window.rootViewController = controller
        window.isHidden = false
        window.layoutIfNeeded()
        windows.append(window)
    }

    private func read(_ view: UIView, with reader: TreeReader? = nil) throws -> Node {
        view.window?.layoutIfNeeded()
        let reader = reader ?? TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
        return try XCTUnwrap(reader.view(view, at: view.frame.origin, context: .init(), collapse: false))
    }

    private func segmented(_ titles: [String], selected: Int) -> UISegmentedControl {
        let control = UISegmentedControl(items: titles)
        control.frame = CGRect(x: 20, y: 100, width: 350, height: 32)
        control.selectedSegmentIndex = selected
        return control
    }

    /// The views the SDK adds: they are no text and hold nothing.
    private func boxes(in node: Node) -> [Node] { node.children.filter { $0.type == .view && $0.children.isEmpty } }
    private func selection(in node: Node) -> Node? { boxes(in: node).first { $0.frame.width > 1 } }
    private func lines(in node: Node) -> [Node] { boxes(in: node).filter { $0.frame.width == 1 } }
    private func texts(in node: Node) -> [Node] { node.children.filter { $0.type == .text } }

    // MARK: The segmented control

    func testASegmentedControlIsItsTrackItsSelectionAndItsTitles() throws {
        let control = segmented(["Small", "Medium", "Large"], selected: 1)
        show(control)
        let node = try read(control)

        XCTAssertEqual(node.type, .view)
        XCTAssertEqual(node.style.backgroundColor, "#7676801f")
        let radius = try XCTUnwrap(node.style.borderRadius?.first)
        XCTAssertEqual(radius, control.layer.cornerRadius)
        // No picture of UIKit's is recorded, with or without pixels.
        XCTAssertFalse(node.children.contains { $0.type == .image })
        XCTAssertEqual(texts(in: node).map(\.text), ["Small", "Medium", "Large"])

        let selection = try XCTUnwrap(selection(in: node))
        let medium = try XCTUnwrap(texts(in: node).first { $0.text == "Medium" })
        XCTAssertEqual(selection.style.backgroundColor, "#ffffff")
        XCTAssertEqual(selection.style.borderRadius, [radius - 2])
        XCTAssertEqual(selection.frame.minY, 2)
        XCTAssertEqual(selection.frame.height, 28)
        XCTAssertLessThan(selection.frame.minX, medium.frame.minX)
        XCTAssertGreaterThan(selection.frame.maxX, medium.frame.maxX)
        // The selection is under the titles.
        let order = node.children.map(\.id)
        XCTAssertLessThan(try XCTUnwrap(order.firstIndex(of: selection.id)), try XCTUnwrap(order.firstIndex(of: medium.id)))
    }

    func testANewSelectionMovesTheSameWireframe() throws {
        let control = segmented(["Small", "Medium", "Large"], selected: 0)
        show(control)
        let reader = TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
        let before = try XCTUnwrap(selection(in: try read(control, with: reader)))
        control.selectedSegmentIndex = 2
        let after = try XCTUnwrap(selection(in: try read(control, with: reader)))
        XCTAssertEqual(after.id, before.id)
        XCTAssertGreaterThan(after.frame.minX, before.frame.maxX)
    }

    func testNoSelectionIsNoSelectedSegment() throws {
        let control = segmented(["Small", "Medium", "Large"], selected: UISegmentedControl.noSegment)
        show(control)
        let node = try read(control)
        XCTAssertNil(selection(in: node))
        XCTAssertEqual(texts(in: node).count, 3)
    }

    func testTheStandardColorsInTheDarkAppearance() throws {
        let control = segmented(["Small", "Medium", "Large"], selected: 1)
        show(control, dark: true)
        let node = try read(control)
        XCTAssertEqual(node.style.backgroundColor, "#7676803d")
        XCTAssertEqual(try XCTUnwrap(selection(in: node)).style.backgroundColor, "#636366")
        // The titles are white there, as on the screen.
        XCTAssertEqual(texts(in: node).map(\.style.color), ["#ffffff", "#ffffff", "#ffffff"])
    }

    func testALabelsColorIsTheOneOfItsOwnAppearance() throws {
        let label = UILabel(frame: CGRect(x: 20, y: 300, width: 200, height: 24))
        label.text = "Label"
        label.textColor = .label
        show(label, dark: true)
        XCTAssertEqual(try read(label).style.color, "#ffffff")

        let light = UILabel(frame: CGRect(x: 20, y: 300, width: 200, height: 24))
        light.text = "Label"
        light.textColor = .label
        show(light)
        XCTAssertEqual(try read(light).style.color, "#000000")
    }

    func testTheControlsOwnColors() throws {
        let control = segmented(["Small", "Medium", "Large"], selected: 1)
        control.backgroundColor = UIColor(red: 0, green: 0, blue: 1, alpha: 1)
        control.selectedSegmentTintColor = UIColor(red: 1, green: 0, blue: 0, alpha: 1)
        show(control)
        let node = try read(control)
        XCTAssertEqual(node.style.backgroundColor, "#0000ff")
        XCTAssertEqual(try XCTUnwrap(selection(in: node)).style.backgroundColor, "#ff0000")
    }

    func testFromRightToLeftTheFirstSegmentIsOnTheRight() throws {
        let control = segmented(["Small", "Medium", "Large"], selected: 0)
        show(control, rightToLeft: true)
        let node = try read(control)
        let selection = try XCTUnwrap(selection(in: node))
        let small = try XCTUnwrap(texts(in: node).first { $0.text == "Small" })
        XCTAssertLessThan(selection.frame.minX, small.frame.minX)
        XCTAssertGreaterThan(selection.frame.maxX, small.frame.maxX)
        XCTAssertGreaterThan(selection.frame.minX, control.bounds.midX)
    }

    func testLinesStandBetweenSegmentsThatAreNotSelected() throws {
        let control = segmented(["One", "Two", "Three", "Four"], selected: 0)
        show(control)
        let node = try read(control)
        let lines = lines(in: node)
        guard TreeReader.keepsLines(control) else {
            // iOS 26 draws no lines.
            if #available(iOS 26.0, *) { return XCTAssertTrue(lines.isEmpty) }
            return XCTFail("before iOS 26 a segmented control keeps pictures for its lines")
        }
        // None beside the selected segment: between Two and Three, and between Three and Four.
        XCTAssertEqual(lines.count, 2)
        let titles = texts(in: node)
        for (line, sides) in zip(lines, [("Two", "Three"), ("Three", "Four")]) {
            let left = try XCTUnwrap(titles.first { $0.text == sides.0 }), right = try XCTUnwrap(titles.first { $0.text == sides.1 })
            XCTAssertGreaterThan(line.frame.minX, left.frame.maxX)
            XCTAssertLessThan(line.frame.maxX, right.frame.minX)
            XCTAssertEqual(line.frame.height, 32 * 0.54, accuracy: 0.01)
            XCTAssertEqual(line.frame.midY, 16, accuracy: 0.01)
            XCTAssertEqual(line.style.backgroundColor, "#78788033")
        }
    }

    func testADisabledControl() throws {
        let control = segmented(["Small", "Medium"], selected: 0)
        control.isEnabled = false
        show(control)
        let node = try read(control)
        XCTAssertTrue(node.disabled)
        XCTAssertNotNil(selection(in: node))
    }

    func testAControlWithABackgroundPictureOfTheAppsIsReadAsAnyView() throws {
        let control = segmented(["Small", "Medium", "Large"], selected: 1)
        let picture = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4)).image { context in
            UIColor.green.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 4, height: 4))
        }
        control.setBackgroundImage(picture, for: .normal, barMetrics: .default)
        show(control)
        let node = try read(control)
        XCTAssertNil(node.style.backgroundColor)
        XCTAssertTrue(node.children.contains { $0.type == .image })
    }

    // MARK: The Sign in with Apple button

    private func appleButton(_ style: ASAuthorizationAppleIDButton.Style) -> ASAuthorizationAppleIDButton {
        let button = ASAuthorizationAppleIDButton(type: .signIn, style: style)
        button.frame = CGRect(x: 20, y: 200, width: 350, height: 44)
        return button
    }

    func testTheBlackButton() throws {
        let button = appleButton(.black)
        show(button)
        let node = try read(button)
        XCTAssertEqual(node.type, .view)
        XCTAssertEqual(node.style.backgroundColor, "#000000")
        XCTAssertEqual(node.style.borderRadius, [button.cornerRadius])
        XCTAssertNil(node.style.borderWidth)

        XCTAssertEqual(node.children.count, 1)
        let title = try XCTUnwrap(node.children.first)
        XCTAssertEqual(title.type, .text)
        XCTAssertEqual(title.text, button.accessibilityLabel)
        XCTAssertEqual(title.text, "Sign in with Apple")
        XCTAssertEqual(title.style.color, "#ffffff")
        XCTAssertEqual(title.style.fontSize, 16)
        XCTAssertEqual(title.style.fontWeight, 600)
        XCTAssertEqual(title.lineBreaks, [])
        // In the middle of the button, and inside it.
        XCTAssertEqual(title.frame.midX, 175, accuracy: 1)
        XCTAssertEqual(title.frame.midY, 22, accuracy: 1)
        XCTAssertTrue(CGRect(origin: .zero, size: node.frame.size).contains(title.frame))
    }

    func testTheWhiteButtons() throws {
        let white = appleButton(.white)
        show(white)
        let plain = try read(white)
        XCTAssertEqual(plain.style.backgroundColor, "#ffffff")
        XCTAssertNil(plain.style.borderWidth)
        XCTAssertEqual(plain.children.first?.style.color, "#000000")

        let outline = appleButton(.whiteOutline)
        show(outline)
        let outlined = try read(outline)
        XCTAssertEqual(outlined.style.backgroundColor, "#ffffff")
        XCTAssertEqual(outlined.style.borderWidth, 1)
        XCTAssertEqual(outlined.style.borderColor, "#000000")
        XCTAssertEqual(outlined.children.first?.style.color, "#000000")
    }

    func testTheButtonsOwnCorners() throws {
        let button = appleButton(.black)
        button.cornerRadius = 22
        show(button)
        XCTAssertEqual(try read(button).style.borderRadius, [22])
    }

    func testTheTitleKeepsItsWireframeAndIsMaskedAsAnyText() throws {
        let button = appleButton(.black)
        button.accessibilityIdentifier = "apple"
        show(button)
        let reader = TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
        let first = try XCTUnwrap(try read(button, with: reader).children.first)
        let second = try XCTUnwrap(try read(button, with: reader).children.first)
        XCTAssertEqual(first.id, second.id)
        XCTAssertNil(first.maskDecision)

        var options = RecordOptions()
        options.maskTextSelector = [.exact("apple")]
        let masking = TreeReader(options: options, ids: IDStore(), pictures: Pictures())
        XCTAssertEqual(try XCTUnwrap(try read(button, with: masking).children.first).maskDecision, true)
    }

    // MARK: Switch, slider, stepper, wheel and color well

    /// A wireframe with its box in the control that was read.
    private struct Placed {
        let node: Node
        let frame: CGRect
    }

    /// Every wireframe inside one, with its box in that one.
    private func all(in node: Node) -> [Placed] {
        var found: [Placed] = []
        func walk(_ node: Node, _ origin: CGPoint) {
            for child in node.children {
                let frame = child.frame.offsetBy(dx: origin.x, dy: origin.y)
                found.append(Placed(node: child, frame: frame))
                walk(child, frame.origin)
            }
        }
        walk(node, .zero)
        return found
    }

    /// No picture without pixels or paths: such a picture is an empty box in the replay.
    private func assertNoEmptyPicture(in node: Node, file: StaticString = #filePath, line: UInt = #line) {
        for placed in all(in: node) where placed.node.type == .image {
            XCTAssertTrue(placed.node.src != nil || placed.node.vector != nil, "a picture with nothing to show", file: file, line: line)
        }
    }

    /// The thumb: the white part with round corners.
    private func thumb(in node: Node, color: String = "#ffffff") -> Placed? {
        all(in: node).first { $0.node.style.backgroundColor == color && $0.node.style.borderRadius != nil && $0.frame.width < node.frame.width - 4 }
    }

    private func toggle(on: Bool) -> UISwitch {
        let toggle = UISwitch()
        toggle.frame.origin = CGPoint(x: 20, y: 100)
        toggle.isOn = on
        return toggle
    }

    func testASwitchHoldsItsTrackAndItsThumb() throws {
        let toggle = toggle(on: true)
        toggle.onTintColor = .red
        show(toggle)
        let reader = TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
        let on = try read(toggle, with: reader)

        XCTAssertEqual(on.type, .switchControl)
        XCTAssertEqual(on.checked, true)
        assertNoEmptyPicture(in: on)
        let track = try XCTUnwrap(all(in: on).first { $0.node.style.backgroundColor == "#ff0000" })
        XCTAssertEqual(track.frame.width, toggle.bounds.width, accuracy: 0.5)
        XCTAssertEqual(try XCTUnwrap(track.node.style.borderRadius?.first), toggle.bounds.height / 2, accuracy: 0.5)
        let right = try XCTUnwrap(thumb(in: on))
        XCTAssertGreaterThan(right.frame.midX, toggle.bounds.midX)
        XCTAssertEqual(right.frame.minY, 2, accuracy: 0.5)
        XCTAssertEqual(right.frame.height, toggle.bounds.height - 4, accuracy: 0.5)

        toggle.setOn(false, animated: false)
        let off = try read(toggle, with: reader)
        XCTAssertEqual(off.checked, false)
        XCTAssertNil(all(in: off).first { $0.node.style.backgroundColor == "#ff0000" })
        let left = try XCTUnwrap(thumb(in: off))
        XCTAssertLessThan(left.frame.midX, toggle.bounds.midX)
        // The thumb is the same wireframe, moved.
        XCTAssertEqual(left.node.id, right.node.id)
    }

    func testASwitchThatIsNotEnabledIsDimmed() throws {
        let toggle = toggle(on: true)
        toggle.isEnabled = false
        show(toggle)
        let node = try read(toggle)
        XCTAssertTrue(node.disabled)
        XCTAssertNotNil(thumb(in: node))
        XCTAssertTrue(all(in: node).contains { ($0.node.style.opacity ?? 1) < 1 })
    }

    private func slider(_ value: Float) -> UISlider {
        let slider = UISlider(frame: CGRect(x: 20, y: 100, width: 300, height: 34))
        slider.value = value
        return slider
    }

    func testASliderHoldsItsTrackItsFilledPartAndItsThumb() throws {
        let slider = slider(0.25)
        slider.tintColor = .red
        show(slider)
        let reader = TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
        let low = try read(slider, with: reader)

        XCTAssertEqual(low.type, .slider)
        XCTAssertEqual(low.number, 0.25)
        assertNoEmptyPicture(in: low)
        let filled = try XCTUnwrap(all(in: low).first { $0.node.style.backgroundColor == "#ff0000" })
        let knob = try XCTUnwrap(thumb(in: low))
        XCTAssertLessThan(filled.frame.height, 8)
        XCTAssertLessThan(filled.frame.maxX, slider.bounds.midX)
        XCTAssertLessThan(knob.frame.midX, slider.bounds.midX)
        // The track goes from one end to the other, under the filled part.
        let track = try XCTUnwrap(all(in: low).first {
            $0.node.style.backgroundColor != nil && $0.node.id != filled.node.id && $0.frame.width > 280 && $0.frame.height < 8
        })
        XCTAssertEqual(track.frame.midY, filled.frame.midY, accuracy: 0.5)

        slider.setValue(0.75, animated: false)
        let high = try read(slider, with: reader)
        let wider = try XCTUnwrap(all(in: high).first { $0.node.style.backgroundColor == "#ff0000" })
        XCTAssertGreaterThan(wider.frame.maxX, slider.bounds.midX)
        XCTAssertEqual(wider.node.id, filled.node.id)
        let moved = try XCTUnwrap(thumb(in: high))
        XCTAssertGreaterThan(moved.frame.midX, slider.bounds.midX)
        XCTAssertEqual(moved.node.id, knob.node.id)
    }

    func testASliderThatIsNotEnabledIsDimmed() throws {
        let slider = slider(0.5)
        slider.isEnabled = false
        show(slider)
        let node = try read(slider)
        XCTAssertTrue(node.disabled)
        XCTAssertTrue(all(in: node).contains { ($0.node.style.opacity ?? 1) < 1 })
    }

    func testAStepperHoldsItsBackgroundItsLineAndItsTwoSigns() throws {
        let stepper = UIStepper()
        stepper.frame.origin = CGPoint(x: 20, y: 100)
        show(stepper)
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))
        let node = try read(stepper)

        XCTAssertEqual(node.type, .view)
        assertNoEmptyPicture(in: node)
        let parts = all(in: node)
        // The minus and the plus, the left one first.
        let signs = parts.filter { $0.node.type == .image }.sorted { $0.frame.minX < $1.frame.minX }
        XCTAssertEqual(signs.count, 2)
        XCTAssertLessThan(signs[0].frame.maxX, stepper.bounds.midX)
        XCTAssertGreaterThan(signs[1].frame.minX, stepper.bounds.midX)
        XCTAssertLessThan(signs[0].frame.height, signs[1].frame.height)
        // A background with round corners, and the line between the two buttons.
        XCTAssertTrue(parts.contains { $0.node.style.backgroundColor != nil && $0.frame.width > 40 })
        XCTAssertTrue(parts.contains { $0.node.style.borderRadius != nil && $0.frame.width > 80 })
        let line = try XCTUnwrap(parts.first { $0.node.style.backgroundColor != nil && $0.frame.width <= 1 })
        XCTAssertEqual(line.frame.midX, stepper.bounds.midX, accuracy: 1.5)
        XCTAssertLessThan(line.frame.height, stepper.bounds.height)
    }

    func testAStepperThatIsNotEnabled() throws {
        let stepper = UIStepper()
        stepper.frame.origin = CGPoint(x: 20, y: 100)
        stepper.isEnabled = false
        show(stepper)
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))
        let node = try read(stepper)
        XCTAssertTrue(node.disabled)
        XCTAssertEqual(all(in: node).filter { $0.node.type == .image }.count, 2)
    }

    func testAHostingViewOfUIKitsOwnIsAHostingView() {
        XCTAssertTrue(TreeReader.isHostingViewName("UIKit.UICoreHostingView<UIKit.DesignLibraryStepper>"))
        XCTAssertFalse(TreeReader.isHostingViewName("UIKit.UIStepper"))
        XCTAssertFalse(TreeReader.isHostingViewName("App.UICoreHostingView<App.Row>"))
    }

    private final class Sizes: NSObject, UIPickerViewDataSource, UIPickerViewDelegate {
        let titles = ["XS", "S", "M", "L", "XL"]
        func numberOfComponents(in pickerView: UIPickerView) -> Int { 1 }
        func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int { titles.count }
        func pickerView(_ pickerView: UIPickerView, titleForRow row: Int, forComponent component: Int) -> String? { titles[row] }
    }

    func testAWheelHoldsItsRowsWhereTheyAreAndDoesNotScroll() throws {
        let sizes = Sizes()
        let wheel = UIPickerView(frame: CGRect(x: 20, y: 100, width: 350, height: 120))
        wheel.dataSource = sizes
        wheel.delegate = sizes
        show(wheel)
        wheel.selectRow(2, inComponent: 0, animated: false)
        wheel.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))
        let node = try read(wheel)
        let parts = all(in: node)

        XCTAssertEqual(node.type, .view)
        XCTAssertNil(node.scroll)
        XCTAssertFalse(parts.contains { $0.node.scroll != nil }, "a wheel's rows are read where they are")
        // The band behind the selected row, with round corners.
        let band = try XCTUnwrap(parts.first { $0.node.style.backgroundColor != nil && $0.node.style.borderRadius != nil && $0.frame.width > 200 })
        XCTAssertEqual(band.frame.midY, wheel.bounds.midY, accuracy: 1)
        // The selected row is in the band, and the others above and below it.
        func rows(_ title: String) -> [Placed] { parts.filter { $0.node.type == .text && $0.node.text == title } }
        XCTAssertTrue(rows("M").contains { abs($0.frame.midY - wheel.bounds.midY) < 3 })
        XCTAssertTrue(rows("S").contains { $0.frame.midY < band.frame.minY + 4 })
        XCTAssertTrue(rows("L").contains { $0.frame.midY > band.frame.maxY - 4 })
        // A row away from the middle is turned, which is recorded as a lower row.
        XCTAssertTrue(parts.contains { ($0.node.style.transform?.scaleY ?? 1) < 0.95 })
        XCTAssertFalse(parts.contains { ($0.node.style.transform?.scaleY ?? 1) > 1.01 })
    }

    func testAWheelsRowsFadeAsTheWheelFadesThem() throws {
        let wheel = UIPickerView(frame: CGRect(x: 0, y: 0, width: 300, height: 120))
        let holder = CALayer()
        holder.frame = wheel.bounds
        let fade = CAGradientLayer()
        fade.frame = CGRect(x: 0, y: 10, width: 300, height: 100)
        fade.colors = [UIColor.black.withAlphaComponent(0).cgColor, UIColor.black.withAlphaComponent(0.8).cgColor, UIColor.black.withAlphaComponent(0).cgColor]
        fade.locations = [0, 0.5, 1]
        fade.compositingFilter = "destIn"
        holder.addSublayer(fade)
        wheel.layer.addSublayer(holder)

        XCTAssertEqual(TreeReader.wheelFade(of: wheel, at: 60), 0.8, accuracy: 0.001)
        XCTAssertEqual(TreeReader.wheelFade(of: wheel, at: 35), 0.4, accuracy: 0.001)
        XCTAssertEqual(TreeReader.wheelFade(of: wheel, at: 0), 0, accuracy: 0.001)
        XCTAssertEqual(TreeReader.wheelFade(of: wheel, at: 120), 0, accuracy: 0.001)
        // A wheel with no such layer shows its rows as they are.
        XCTAssertEqual(TreeReader.wheelFade(of: UIPickerView(), at: 10), 1)
    }

    func testAViewTurnedInThreeDimensionsIsRecordedFlat() throws {
        let row = UIView(frame: CGRect(x: 20, y: 100, width: 200, height: 40))
        row.backgroundColor = .red
        show(row)
        row.layer.transform = CATransform3DMakeRotation(.pi / 3, 1, 0, 0)
        let node = try read(row)
        XCTAssertEqual(try XCTUnwrap(node.style.transform).scaleY, 0.5, accuracy: 0.01)
        XCTAssertEqual(try XCTUnwrap(node.style.transform).scaleX, 1, accuracy: 0.01)
    }

    func testAViewIsWhereTheViewAroundItMovesIt() throws {
        // Each column of a wheel moves its rows to the side, and looks at them from its middle.
        let column = UIView(frame: CGRect(x: 20, y: 100, width: 200, height: 120))
        let row = UIView(frame: CGRect(x: 60, y: 40, width: 80, height: 40))
        row.backgroundColor = .red
        column.addSubview(row)
        show(column)
        var moves = CATransform3DMakeTranslation(-50, 0, 0)
        column.layer.sublayerTransform = moves
        func placed() throws -> Placed { try XCTUnwrap(all(in: try read(column)).first { $0.node.style.backgroundColor == "#ff0000" }) }
        XCTAssertEqual(try placed().frame.minX, 10, accuracy: 0.01)
        XCTAssertNil(try placed().node.style.transform)

        // A row that stands further back is drawn smaller, and nearer the middle.
        moves.m34 = -1.0 / 900
        column.layer.sublayerTransform = moves
        row.layer.transform = CATransform3DMakeTranslation(0, 0, -100)
        let back = try placed()
        let scale = 1 / (1 + 100.0 / 900)
        XCTAssertEqual(try XCTUnwrap(back.node.style.transform).scaleX, scale, accuracy: 0.001)
        XCTAssertEqual(try XCTUnwrap(back.node.style.transform).scaleY, scale, accuracy: 0.001)
        // The row's middle was 50 to the left of the column's. It is 50 times the scale to the left now.
        XCTAssertEqual(back.frame.midX, 100 - 50 * scale, accuracy: 0.01)
    }

    func testAColorWellIsItsColorInARing() throws {
        let well = UIColorWell(frame: CGRect(x: 20, y: 100, width: 28, height: 28))
        well.selectedColor = .red
        show(well)
        let node = try read(well)

        XCTAssertEqual(node.type, .view)
        assertNoEmptyPicture(in: node)
        XCTAssertFalse(all(in: node).contains { $0.node.type == .image })
        XCTAssertEqual(node.style.backgroundGradient, TreeReader.colorWellRing)
        XCTAssertEqual(node.style.borderRadius, [14])
        let chosen = try XCTUnwrap(all(in: node).first { $0.node.style.backgroundColor == "#ff0000" })
        XCTAssertEqual(chosen.frame.midX, 14, accuracy: 0.5)
        let white = try XCTUnwrap(all(in: node).first { $0.node.style.backgroundColor == "#ffffff" })
        XCTAssertGreaterThan(white.frame.width, chosen.frame.width)
    }
}
