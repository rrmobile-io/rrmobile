import AuthenticationServices
import UIKit
import XCTest
@testable import RRMobileRecorder

/// UIKit draws parts of its controls with pictures. The SDK reads no pixels of them, and records what
/// each control shows and says it shows (specs/platforms/ios.md#controls, rules 5 to 17).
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

    // MARK: Progress bar and spinner

    private func bar(_ value: Float, style: UIProgressView.Style = .default) -> UIProgressView {
        let bar = UIProgressView(progressViewStyle: style)
        bar.frame = CGRect(x: 20, y: 100, width: 300, height: 4)
        bar.progress = value
        return bar
    }

    func testAProgressBarHoldsItsTrackAndItsFilledPart() throws {
        let bar = bar(0.4)
        show(bar)
        let reader = TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
        let node = try read(bar, with: reader)
        XCTAssertEqual(node.type, .progress)
        XCTAssertEqual(node.shape, "linear")
        XCTAssertEqual(try XCTUnwrap(node.number), 0.4, accuracy: 0.001)
        // No picture of UIKit's is recorded, with or without pixels.
        XCTAssertFalse(all(in: node).contains { $0.node.type == .image })
        XCTAssertEqual(node.children.count, 2)
        let track = node.children[0], filled = node.children[1]
        XCTAssertEqual(track.frame, CGRect(x: 0, y: 0, width: 300, height: bar.bounds.height))
        XCTAssertEqual(track.style.backgroundColor, "#78788033")
        XCTAssertEqual(track.style.borderRadius, [bar.bounds.height / 2])
        XCTAssertEqual(filled.frame.minX, 0, accuracy: 0.5)
        XCTAssertEqual(filled.frame.width, 120, accuracy: 0.5)
        XCTAssertEqual(filled.frame.height, bar.bounds.height)
        XCTAssertEqual(filled.style.backgroundColor, Colors.hex(bar.tintColor, in: bar.traitCollection))
        XCTAssertEqual(filled.style.borderRadius, [bar.bounds.height / 2])

        // More progress makes the same wireframe wider.
        bar.setProgress(0.8, animated: false)
        let more = try read(bar, with: reader)
        XCTAssertEqual(try XCTUnwrap(more.number), 0.8, accuracy: 0.001)
        XCTAssertEqual(more.children.map(\.id), [track.id, filled.id])
        XCTAssertEqual(more.children[1].frame.width, 240, accuracy: 0.5)
    }

    func testAProgressBarWithNoProgressIsItsTrack() throws {
        let bar = bar(0)
        show(bar)
        let node = try read(bar)
        XCTAssertEqual(node.number, 0)
        XCTAssertEqual(node.children.count, 1)
        XCTAssertEqual(node.children[0].frame.width, 300)
    }

    func testAProgressBarsOwnColorsAndItsBarStyle() throws {
        let bar = bar(0.5, style: .bar)
        bar.progressTintColor = UIColor(red: 1, green: 0, blue: 0, alpha: 1)
        bar.trackTintColor = UIColor(red: 0, green: 1, blue: 0, alpha: 1)
        show(bar)
        let node = try read(bar)
        XCTAssertEqual(node.children.map(\.style.backgroundColor), ["#00ff00", "#ff0000"])
        // The bar style has square ends.
        XCTAssertEqual(node.children.map(\.style.borderRadius), [nil, nil])
    }

    func testAProgressBarInTheDarkAppearanceAndFromRightToLeft() throws {
        let dark = bar(0.4)
        show(dark, dark: true)
        let track = try XCTUnwrap(try read(dark).children.first)
        XCTAssertEqual(track.style.backgroundColor, Colors.hex(.systemFill, in: UITraitCollection(userInterfaceStyle: .dark)))
        XCTAssertNotEqual(track.style.backgroundColor, "#78788033")

        // From iOS 26 the bar's parts are laid out by a view inside it, which goes by its own direction.
        let turned = bar(0)
        func fromTheRight(_ view: UIView) {
            view.semanticContentAttribute = .forceRightToLeft
            view.subviews.forEach(fromTheRight)
        }
        fromTheRight(turned)
        show(turned, rightToLeft: true)
        turned.setProgress(0.25, animated: false)
        let node = try read(turned)
        XCTAssertEqual(node.children.count, 2)
        // The filled part is where the bar shows it: it begins at the right.
        XCTAssertEqual(node.children[1].frame.width, 75, accuracy: 0.5)
        XCTAssertEqual(node.children[1].frame.maxX, 300, accuracy: 0.5)
    }

    func testAProgressBarKeepsItsOwnStyle() throws {
        // An app makes a bar thicker by scaling it.
        let bar = bar(0.4)
        bar.transform = CGAffineTransform(scaleX: 1, y: 3)
        bar.alpha = 0.5
        show(bar)
        let node = try read(bar)
        XCTAssertEqual(try XCTUnwrap(node.style.transform).scaleY, 3, accuracy: 0.001)
        XCTAssertEqual(try XCTUnwrap(node.style.opacity), 0.5, accuracy: 0.001)
        XCTAssertEqual(node.children.count, 2)
    }

    func testAProgressBarWithAPictureOfTheAppsHoldsNothing() throws {
        let bar = bar(0.4)
        bar.progressImage = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4)).image { context in
            UIColor.green.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 4, height: 4))
        }
        show(bar)
        let node = try read(bar)
        // The replay draws a bar of its own, with the amount.
        XCTAssertEqual(node.type, .progress)
        XCTAssertEqual(try XCTUnwrap(node.number), 0.4, accuracy: 0.001)
        XCTAssertTrue(node.children.isEmpty)
    }

    private func spinner(_ style: UIActivityIndicatorView.Style, animating: Bool = true) -> UIActivityIndicatorView {
        let spinner = UIActivityIndicatorView(style: style)
        spinner.frame.origin = CGPoint(x: 20, y: 100)
        if animating { spinner.startAnimating() }
        return spinner
    }

    /// The spokes of a spinner's drawing: where each begins and ends, its color and its width.
    private func spokes(in picture: Node) throws -> [(from: CGPoint, to: CGPoint, color: String, width: Double)] {
        guard case .object(let drawing)? = picture.vector, case .array(let paths)? = drawing["children"] else {
            XCTFail("no drawing")
            return []
        }
        return try paths.map { path in
            guard case .object(let parts) = path, case .string(let data)? = parts["d"], case .string(let color)? = parts["stroke"],
                  case .number(let width)? = parts["strokeWidth"] else { throw XCTSkip("not a line") }
            XCTAssertEqual(parts["type"], "path")
            XCTAssertEqual(parts["lineCap"], "round")
            XCTAssertNil(parts["fill"])
            let numbers = data.dropFirst().replacingOccurrences(of: "L", with: " ").split(separator: " ").compactMap { Double($0) }
            XCTAssertEqual(numbers.count, 4)
            return (CGPoint(x: numbers[0], y: numbers[1]), CGPoint(x: numbers[2], y: numbers[3]), color, width)
        }
    }

    func testASpinnerHoldsADrawingOfItsSpokes() throws {
        let spinner = spinner(.medium)
        spinner.color = UIColor(red: 1, green: 0, blue: 0, alpha: 1)
        show(spinner)
        let reader = TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
        let node = try read(spinner, with: reader)
        XCTAssertEqual(node.type, .progress)
        XCTAssertEqual(node.shape, "circular")
        XCTAssertNil(node.number)
        XCTAssertEqual(node.children.count, 1)
        let picture = node.children[0]
        XCTAssertEqual(picture.type, .image)
        XCTAssertEqual(picture.frame, CGRect(x: 0, y: 0, width: 20, height: 20))
        // Paths and no pixels.
        XCTAssertNil(picture.src)
        XCTAssertEqual(picture.fit, "fill")

        let spokes = try spokes(in: picture)
        XCTAssertEqual(spokes.count, 8)
        // The one at the top is the strongest, the three behind it fade, and the rest are faint.
        XCTAssertEqual(spokes.map(\.color), ["#ff0000d9", "#ff000045", "#ff000045", "#ff000045", "#ff000045", "#ff00006b", "#ff00008f", "#ff0000b5"])
        XCTAssertEqual(spokes[0].from.x, 10, accuracy: 0.01)
        XCTAssertEqual(spokes[0].to.x, 10, accuracy: 0.01)
        XCTAssertLessThan(spokes[0].to.y, spokes[0].from.y)
        for spoke in spokes {
            // Around the middle of the box, and inside it with its round ends.
            let near = hypot(spoke.from.x - 10, spoke.from.y - 10), far = hypot(spoke.to.x - 10, spoke.to.y - 10)
            XCTAssertEqual(near, 3.3 + spoke.width / 2, accuracy: 0.02)
            XCTAssertEqual(far, 9.95 - spoke.width / 2, accuracy: 0.02)
            XCTAssertEqual(spoke.width, 2.65, accuracy: 0.01)
        }

        // While it turns, nothing about it changes.
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))
        let later = try read(spinner, with: reader)
        XCTAssertEqual(later.children.first?.id, picture.id)
        XCTAssertEqual(later.children.first?.vector, picture.vector)
    }

    func testASpinnersSizeItsStandardColorAndItsPlace() throws {
        let large = spinner(.large)
        show(large)
        let picture = try XCTUnwrap(try read(large).children.first)
        XCTAssertEqual(picture.frame, CGRect(x: 0, y: 0, width: 37, height: 37))
        let spokes = try spokes(in: picture)
        XCTAssertEqual(try XCTUnwrap(spokes.first).width, 4.1, accuracy: 0.01)
        // The standard color lets what is behind it through, and so does each spoke.
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        XCTAssertTrue(large.color.resolvedColor(with: large.traitCollection).getRed(&red, green: &green, blue: &blue, alpha: &alpha))
        XCTAssertEqual(spokes.first?.color, Colors.hex(red: red, green: green, blue: blue, alpha: alpha * 0.85))

        // A spinner in a larger box is drawn in the middle of it.
        let roomy = spinner(.medium)
        roomy.frame = CGRect(x: 20, y: 200, width: 60, height: 60)
        show(roomy)
        XCTAssertEqual(try XCTUnwrap(try read(roomy).children.first).frame, CGRect(x: 20, y: 20, width: 20, height: 20))
    }

    func testASpinnerThatStandsStill() throws {
        // It is hidden, as it is unless the app says otherwise.
        let hidden = spinner(.medium, animating: false)
        show(hidden)
        let reader = TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
        XCTAssertNil(try reader.view(hidden, at: hidden.frame.origin, context: .init(), collapse: false))

        // One that stays on the screen is the picture it shows, and no progress: a replay turns a round progress.
        let still = spinner(.medium, animating: false)
        still.hidesWhenStopped = false
        show(still)
        let node = try read(still)
        XCTAssertEqual(node.type, .view)
        XCTAssertEqual(node.children.first?.type, .image)
        XCTAssertEqual(try spokes(in: try XCTUnwrap(node.children.first)).count, 8)
        still.startAnimating()
        XCTAssertEqual(try read(still).type, .progress)
    }

    // MARK: The tab bar

    private func tabBar(selected: Int, dark: Bool = false) -> UITabBarController {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        window.overrideUserInterfaceStyle = dark ? .dark : .light
        let tabs = UITabBarController()
        let pages = [("Shop", "bag"), ("Saved", "heart"), ("Orders", "shippingbox"), ("Stores", "mappin.and.ellipse"), ("Account", "person")]
        tabs.viewControllers = pages.map { page in
            let controller = UIViewController()
            controller.tabBarItem = UITabBarItem(title: page.0, image: UIImage(systemName: page.1), selectedImage: UIImage(systemName: page.1 + ".fill"))
            return controller
        }
        tabs.viewControllers?[1].tabBarItem.badgeValue = "3"
        tabs.selectedIndex = selected
        window.rootViewController = tabs
        window.isHidden = false
        window.layoutIfNeeded()
        windows.append(window)
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))
        return tabs
    }

    func testATabBarHoldsEachItemOnceWithItsPicture() throws {
        let tabs = tabBar(selected: 0)
        let found = all(in: try read(tabs.tabBar))

        // Every title once, whole, in the size the bar draws it.
        let titles = found.filter { $0.node.type == .text && $0.node.text != "3" }
        XCTAssertEqual(titles.map { $0.node.text ?? "" }.sorted(), ["Account", "Orders", "Saved", "Shop", "Stores"])
        XCTAssertEqual(Set(titles.map { $0.node.style.fontSize }), [10])
        // The chosen item is in the tint color, and the others are not.
        let tint = try XCTUnwrap(Colors.hex(tabs.tabBar.tintColor, in: tabs.tabBar.traitCollection))
        XCTAssertEqual(titles.filter { $0.node.style.color == tint }.map { $0.node.text }, ["Shop"])

        // Every picture once, with its pixels: UIKit draws them larger than 24 points.
        let pictures = found.filter { $0.node.type == .image }
        XCTAssertEqual(pictures.count, 5)
        XCTAssertTrue(pictures.allSatisfy { $0.node.src?.hasPrefix("data:image/png;base64,") == true })
        XCTAssertTrue(pictures.contains { max($0.node.frame.width, $0.node.frame.height) > 24 })

        // The badge once, in the size the bar draws it.
        let badges = found.filter { $0.node.text == "3" }
        XCTAssertEqual(badges.count, 1)
        XCTAssertNotNil(badges.first?.node.style.fontSize)
    }

    func testTheChosenItemOfATabBarFollowsTheChoice() throws {
        let tabs = tabBar(selected: 3)
        let found = all(in: try read(tabs.tabBar))
        let tint = try XCTUnwrap(Colors.hex(tabs.tabBar.tintColor, in: tabs.tabBar.traitCollection))
        let titles = found.filter { $0.node.type == .text && $0.node.text != "3" }
        XCTAssertEqual(titles.count, 5)
        XCTAssertEqual(titles.filter { $0.node.style.color == tint }.map { $0.node.text }, ["Stores"])
    }

    func testTheChosenItemOfATabBarIsInTheBarsOwnTint() throws {
        // The window has one tint and the bar another, as in an app that tints its content.
        let tabs = tabBar(selected: 0)
        tabs.view.window?.tintColor = .black
        tabs.tabBar.tintColor = .systemPurple
        tabs.view.window?.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.2))
        let found = all(in: try read(tabs.tabBar))
        let purple = try XCTUnwrap(Colors.hex(.systemPurple, in: tabs.tabBar.traitCollection))
        XCTAssertEqual(found.filter { $0.node.type == .text && $0.node.style.color == purple }.map { $0.node.text }, ["Shop"])
    }

    func testAPictureOfATabBarThatIsDrawnThroughAnEffectIsInTheColorOfItsTitle() throws {
        if #available(iOS 26.0, *) { throw XCTSkip("The tab bar draws its pictures through a vibrancy effect before iOS 26.") }
        let tabs = tabBar(selected: 0)
        var pictures: [UIImageView] = []
        func walk(_ view: UIView) {
            if let picture = view as? UIImageView, picture.image?.isSymbolImage == true { pictures.append(picture) }
            view.subviews.forEach(walk)
        }
        walk(tabs.tabBar)
        XCTAssertEqual(pictures.count, 5)
        // The chosen item's picture is in its tint. The others are tinted white, and shown gray, as their titles are.
        let colors = pictures.map { TreeReader.vibrantColor(of: $0).flatMap { Colors.hex($0, in: tabs.tabBar.traitCollection) } }
        XCTAssertEqual(colors.filter { $0 == nil }.count, 1)
        XCTAssertEqual(Set(colors.compactMap { $0 }), ["#929292"])
        // A picture that is drawn through no effect keeps its tint.
        XCTAssertNil(TreeReader.vibrantColor(of: UIImageView(image: UIImage(systemName: "star"))))
    }

    func testTheLensOnTheChosenItemOfATabBarIsACapsule() throws {
        guard #available(iOS 26.0, *) else { throw XCTSkip("The tab bar has a lens from iOS 26.") }
        for (dark, color) in [(false, "#00000012"), (true, "#ffffff26")] {
            let tabs = tabBar(selected: 0, dark: dark)
            let found = all(in: try read(tabs.tabBar))
            let lens = try XCTUnwrap(found.first { $0.node.style.backgroundColor == color })
            XCTAssertEqual(lens.node.style.borderRadius, [lens.node.frame.height / 2])
            // It lies on the chosen item, and on no other.
            let titles = found.filter { $0.node.type == .text && $0.node.text != "3" }
            let inside = titles.filter { lens.frame.contains(CGPoint(x: $0.frame.midX, y: $0.frame.midY)) }
            XCTAssertEqual(inside.map { $0.node.text }, ["Shop"])
        }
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

    // MARK: The paste control (rule 16)

    private func pasteControl(_ mode: UIPasteControl.DisplayMode, corners: UIButton.Configuration.CornerStyle) -> UIPasteControl {
        let configuration = UIPasteControl.Configuration()
        configuration.displayMode = mode
        configuration.cornerStyle = corners
        // A size of its own: before iOS 26 the control knows its size only once the system has drawn it.
        let control = UIPasteControl(configuration: configuration)
        control.frame = CGRect(x: 20, y: 100, width: mode == .iconOnly ? 41 : 100, height: 34)
        return control
    }

    func testAPasteControlIsItsColorItsCornersItsPictureAndItsTitle() throws {
        let control = pasteControl(.iconAndLabel, corners: .capsule)
        show(control)
        let node = try read(control)
        XCTAssertEqual(node.type, .view)
        XCTAssertEqual(node.style.backgroundColor, Colors.hex(.systemBlue, in: control.traitCollection))
        XCTAssertEqual(node.style.borderRadius, [control.frame.height / 2])
        assertNoEmptyPicture(in: node)

        XCTAssertEqual(node.children.map(\.type), [.image, .text])
        let picture = node.children[0], title = node.children[1]
        XCTAssertTrue(picture.isOneColor)
        XCTAssertEqual(title.text, "Paste")
        XCTAssertEqual(title.style.color, "#ffffff")
        XCTAssertEqual(title.style.fontSize, 17)
        // Side by side in the middle of the control, and inside it.
        XCTAssertLessThan(picture.frame.maxX, title.frame.minX)
        XCTAssertEqual((picture.frame.minX + title.frame.maxX) / 2, node.frame.width / 2, accuracy: 1)
        for child in node.children {
            XCTAssertTrue(CGRect(origin: .zero, size: node.frame.size).contains(child.frame))
        }
        // As opaque as the view UIKit shows the control in, which it dims while there is nothing to paste.
        XCTAssertEqual(node.style.opacity ?? 1, Double(control.subviews.first?.alpha ?? 1), accuracy: 0.001)
    }

    func testAPasteControlsOtherModesCornersAndColors() throws {
        let icon = pasteControl(.iconOnly, corners: .medium)
        show(icon)
        let iconNode = try read(icon)
        XCTAssertEqual(iconNode.children.map(\.type), [.image])
        XCTAssertEqual(iconNode.style.borderRadius?.first ?? 0, icon.frame.height * 0.175, accuracy: 0.01)
        XCTAssertEqual(iconNode.children[0].frame.midX, iconNode.frame.width / 2, accuracy: 1)

        let configuration = UIPasteControl.Configuration()
        configuration.displayMode = .labelOnly
        configuration.cornerStyle = .fixed
        configuration.cornerRadius = 5
        configuration.baseBackgroundColor = .red
        configuration.baseForegroundColor = .black
        let label = UIPasteControl(configuration: configuration)
        label.frame = CGRect(x: 20, y: 200, width: 80, height: 34)
        show(label)
        let labelNode = try read(label)
        XCTAssertEqual(labelNode.style.backgroundColor, "#ff0000")
        XCTAssertEqual(labelNode.style.borderRadius, [5])
        XCTAssertEqual(labelNode.children.map(\.type), [.text])
        XCTAssertEqual(labelNode.children.first?.style.color, "#000000")
    }

    func testFromRightToLeftThePictureIsRightOfTheTitle() throws {
        let control = pasteControl(.iconAndLabel, corners: .capsule)
        show(control, rightToLeft: true)
        let node = try read(control)
        XCTAssertEqual(node.children.map(\.type), [.image, .text])
        XCTAssertGreaterThan(node.children[0].frame.minX, node.children[1].frame.maxX)
    }

    func testAPasteControlInAMaskedViewIsMaskedAsAnyText() throws {
        let box = UIView(frame: CGRect(x: 0, y: 0, width: 390, height: 300))
        box.addSubview(pasteControl(.iconAndLabel, corners: .capsule))
        box.rrMask()
        show(box)
        let node = try read(box)
        let picture = try XCTUnwrap(all(in: node).first { $0.node.type == .image })
        XCTAssertNil(picture.node.src)
        XCTAssertEqual(all(in: node).first { $0.node.type == .text }?.node.maskDecision, true)
    }

    // MARK: The search bar (rule 17, and Inputs, rule 7)

    private func searchBar(_ style: UISearchBar.Style) -> UISearchBar {
        let bar = UISearchBar(frame: CGRect(x: 0, y: 100, width: 390, height: 56))
        bar.searchBarStyle = style
        bar.placeholder = "Search the shop"
        return bar
    }

    func testTheBackgroundOfASearchBarIsLeftOutOrIsItsTint() throws {
        let bar = searchBar(.prominent)
        show(bar)
        let plain = try read(bar)
        assertNoEmptyPicture(in: plain)
        XCTAssertFalse(all(in: plain).contains { $0.frame.width == 390 && $0.node.style.backgroundColor != nil })

        bar.barTintColor = .red
        bar.layoutIfNeeded()
        let tinted = try read(bar)
        assertNoEmptyPicture(in: tinted)
        XCTAssertTrue(all(in: tinted).contains { $0.frame.width == 390 && $0.node.style.backgroundColor == "#ff0000" })
    }

    func testABackgroundPictureOfTheAppsIsReadAsAnyPicture() throws {
        let bar = searchBar(.prominent)
        bar.backgroundImage = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4)).image { context in
            UIColor.green.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 4, height: 4))
        }
        show(bar)
        XCTAssertTrue(all(in: try read(bar)).contains { $0.node.type == .image && $0.frame.width == 390 })
    }

    private func tokens() -> UISearchTextField {
        let field = UISearchTextField(frame: CGRect(x: 20, y: 100, width: 350, height: 36))
        field.placeholder = "Search"
        field.tokens = [UISearchToken(icon: UIImage(systemName: "leaf"), text: "Plant"), UISearchToken(icon: nil, text: "Linen")]
        return field
    }

    func testTheTokensOfASearchFieldAreTextsMaskedAsItsValue() throws {
        let field = tokens()
        show(field)
        let node = try read(field)
        // The two tokens, and no placeholder while the field holds them.
        let texts = all(in: node).map(\.node).filter { $0.type == .text }
        XCTAssertEqual(texts.map(\.text), ["Plant", "Linen"])
        XCTAssertTrue(texts.allSatisfy { $0.inputKind == .search })
        XCTAssertTrue(all(in: node).contains { $0.node.type == .input && $0.node.value == "" })

        Privacy(options: RecordOptions()).apply(to: node)
        XCTAssertEqual(texts.map(\.text), ["*****", "*****"])
        XCTAssertTrue(texts.allSatisfy(\.masked))
    }

    func testAMaskedTokenKeepsNoPictureOfItsText() {
        // Masked as a value, the token's U+FFFC becomes a star like every other character.
        let token = Node(id: 2, type: .text, frame: CGRect(x: 0, y: 0, width: 80, height: 20))
        token.text = "Plant\u{FFFC}"
        token.inputKind = .search
        let picture = Node(id: 3, type: .image, frame: CGRect(x: 0, y: 0, width: 12, height: 12))
        picture.src = "data:image/png;base64,AAAA"
        token.inline = [InlineBox(offset: 5, size: CGSize(width: 12, height: 12), verticalAlign: nil, children: [picture])]

        Privacy(options: RecordOptions()).apply(to: token)
        XCTAssertEqual(token.text, "******")
        XCTAssertTrue(token.masked)
        XCTAssertNil(token.inline)
    }

    func testTheTokensFollowTheInputsOptionsAndFunction() throws {
        let field = tokens()
        show(field)
        var options = RecordOptions()
        options.maskAllInputs = false
        let reader = TreeReader(options: options, ids: IDStore(), pictures: Pictures())
        let shown = try read(field, with: reader)
        Privacy(options: options).apply(to: shown)
        XCTAssertEqual(all(in: shown).map(\.node).filter { $0.type == .text }.map(\.text), ["Plant", "Linen"])

        // The function is asked as for the field's value.
        options.maskAllInputs = true
        options.maskInputFn = { text, info in
            info.kind == .input && info.inputKind == .search && !info.isPassword ? String(text.reversed()) : "?"
        }
        let masked = try read(field, with: TreeReader(options: options, ids: IDStore(), pictures: Pictures()))
        Privacy(options: options).apply(to: masked)
        XCTAssertEqual(all(in: masked).map(\.node).filter { $0.type == .text }.map(\.text), ["tnalP", "neniL"])
    }

    func testTheTextOfALabelInsideAFieldIsStillNotRead() throws {
        let field = UITextField(frame: CGRect(x: 20, y: 100, width: 350, height: 36))
        field.text = "4111 1111"
        let inside = UILabel(frame: CGRect(x: 0, y: 0, width: 100, height: 20))
        inside.text = "4111 1111"
        field.addSubview(inside)
        show(field)
        XCTAssertFalse(all(in: try read(field)).contains { $0.node.type == .text && $0.node.text == "4111 1111" })
    }

    // MARK: Glass beside a view (Blur, rule 10)

    func testGlassThatUIKitPutsBesideAViewIsOnTheView() throws {
        guard #available(iOS 26.0, *) else { throw XCTSkip("Glass is from iOS 26") }
        let bar = searchBar(.prominent)
        show(bar)
        let field = bar.searchTextField
        guard let glass = Blur.glassBeside(field) else { throw XCTSkip("This release puts no glass beside the field") }
        let node = try read(bar)
        let placed = try XCTUnwrap(all(in: node).first { $0.node.style.backdropBlur == 2 * Blur.glassRadius })
        XCTAssertEqual(placed.node.style.backgroundColor, Blur.glassTint(dark: false))
        XCTAssertEqual(placed.node.style.borderRadius, [Blur.corner(of: glass, beside: field)])
        XCTAssertEqual(placed.frame.size, field.bounds.size)
    }

    func testTheSelectionOfAScopeBarOnGlassIsALens() throws {
        guard #available(iOS 26.0, *) else { throw XCTSkip("Glass is from iOS 26") }
        let bar = searchBar(.minimal)
        bar.scopeButtonTitles = ["All", "Shirts", "Shoes"]
        bar.showsScopeBar = true
        bar.frame.size.height = 111
        show(bar)
        let node = try read(bar)
        guard let track = all(in: node).first(where: { $0.node.style.backdropBlur != nil && $0.node.children.count > 3 }) else {
            throw XCTSkip("This release puts no glass behind the scope bar")
        }
        let selection = try XCTUnwrap(track.node.children.first { $0.type == .view && $0.children.isEmpty && $0.frame.width > 1 })
        XCTAssertEqual(selection.style.backgroundColor, Blur.lensTint(dark: false))
    }

    func testTheCornersOfGlass() {
        let view = UIView(frame: CGRect(x: 0, y: 0, width: 200, height: 44))
        let glass = UIView(frame: view.bounds)
        XCTAssertEqual(Blur.corner(of: glass, beside: view), 22)
        glass.layer.cornerRadius = 10
        XCTAssertEqual(Blur.corner(of: glass, beside: view), 10)
        glass.layer.cornerRadius = 40
        XCTAssertEqual(Blur.corner(of: glass, beside: view), 22)
    }

    func testGlassBesideAViewThatHoldsGlassIsTheGlassOfThat() throws {
        guard #available(iOS 26.0, *) else { throw XCTSkip("Glass is from iOS 26") }
        let navigation = UINavigationController(rootViewController: UIViewController())
        navigation.viewControllers[0].navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .add)
        navigation.viewControllers[0].navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .edit)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        window.rootViewController = navigation
        window.isHidden = false
        window.layoutIfNeeded()
        windows.append(window)
        var views = [navigation.navigationBar as UIView]
        var holders: [UIView] = []
        while let view = views.popLast() {
            views += view.subviews
            if Blur.glassBeside(view) != nil { holders.append(view) }
        }
        // No view of the bar wider than its buttons is glass.
        XCTAssertFalse(holders.contains { $0.bounds.width > 200 })
    }

    func testAViewWithNoGlassBesideIt() {
        let view = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 44))
        let holder = UIView()
        holder.addSubview(view)
        XCTAssertNil(Blur.glassBeside(view))
    }
}
