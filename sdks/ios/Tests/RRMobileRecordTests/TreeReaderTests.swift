import SwiftUI
import UIKit
import XCTest

@testable import RRMobileRecord

/// Reads real UIKit views, and a SwiftUI view in a window, the way a recording does.
@MainActor
final class TreeReaderTests: XCTestCase {
  private func reader(_ change: (inout RecordOptions) -> Void = { _ in }) -> TreeReader {
    var options = RecordOptions()
    change(&options)
    return TreeReader(options: options, ids: IDStore(), pictures: Pictures())
  }

  private func read(_ view: UIView, with reader: TreeReader? = nil) throws -> Node {
    try XCTUnwrap(
      (reader ?? self.reader()).view(view, at: view.frame.origin, context: .init(), collapse: false)
    )
  }

  func testALabel() throws {
    let label = UILabel(frame: CGRect(x: 10, y: 20, width: 200, height: 24))
    label.text = "Hello"
    label.font = .systemFont(ofSize: 18, weight: .bold)
    label.textColor = UIColor(red: 1, green: 0, blue: 0, alpha: 1)
    label.textAlignment = .center
    label.accessibilityIdentifier = "title"
    let node = try read(label)
    XCTAssertEqual(
      node.json,
      [
        "id": 2, "type": "text", "x": 10, "y": 20, "width": 200, "height": 24,
        "identifier": "title", "text": "Hello",
        "lineBreaks": [],
        "style": ["color": "#ff0000", "fontSize": 18, "fontWeight": 700, "textAlign": "center"],
      ])
  }

  func testAViewsLayerIsItsStyle() throws {
    let view = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 50))
    view.backgroundColor = UIColor(red: 0, green: 1, blue: 0, alpha: 1)
    view.layer.cornerRadius = 12
    view.layer.borderWidth = 2
    view.layer.borderColor = UIColor.black.cgColor
    view.alpha = 0.5
    view.clipsToBounds = true
    let node = try read(view)
    XCTAssertEqual(
      node.json,
      [
        "id": 2, "type": "view", "x": 0, "y": 0, "width": 100, "height": 50,
        "style": [
          "backgroundColor": "#00ff00", "borderRadius": 12, "borderWidth": 2,
          "borderColor": "#000000", "opacity": 0.5, "clip": true,
        ],
      ])
  }

  func testAnInputAndAPassword() throws {
    let field = UITextField(frame: CGRect(x: 0, y: 0, width: 200, height: 34))
    field.text = "someone@example.com"
    field.keyboardType = .emailAddress
    let node = try read(field)
    XCTAssertEqual(node.type, .input)
    XCTAssertEqual(node.inputKind, .email)
    XCTAssertEqual(node.value, "someone@example.com")
    XCTAssertFalse(node.isPassword)
    // What the field shows of its value is not read a second time as a text.
    XCTAssertFalse(texts(in: node).contains { $0.contains("someone") })

    let password = UITextField(frame: CGRect(x: 0, y: 0, width: 200, height: 34))
    password.text = "secret"
    password.isSecureTextEntry = true
    XCTAssertTrue(try read(password).isPassword)

    let fresh = UITextField(frame: CGRect(x: 0, y: 0, width: 200, height: 34))
    fresh.textContentType = .newPassword
    XCTAssertTrue(try read(fresh).isPassword)
  }

  func testAnInputWithABorderIsABoxThatHoldsTheInput() throws {
    let field = UITextField(frame: CGRect(x: 0, y: 0, width: 200, height: 34))
    field.borderStyle = .roundedRect
    field.text = "Rounded"
    field.accessibilityIdentifier = "city"
    field.layoutIfNeeded()
    let reader = reader()
    let box = try read(field, with: reader)
    XCTAssertEqual(box.type, .view)
    XCTAssertNil(box.identifier)
    let input = try XCTUnwrap(box.children.last)
    XCTAssertEqual(input.type, .input)
    XCTAssertEqual(input.value, "Rounded")
    XCTAssertEqual(input.identifier, "city")
    // The input's own box is where the text is, inside the border.
    XCTAssertGreaterThan(input.frame.minX, 0)
    XCTAssertLessThan(input.frame.width, 200)
    XCTAssertNotEqual(input.id, box.id)
    XCTAssertEqual(try read(field, with: reader).children.last?.id, input.id)
  }

  func testAViewBlendedInAWayOfItsOwnIsLeftOut() throws {
    let view = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
    view.backgroundColor = .black
    view.layer.compositingFilter = "destOut"
    XCTAssertNil(try reader().view(view, at: .zero, context: .init()))
  }

  func testAnEmptyInputShowsItsPlaceholder() throws {
    let field = UITextField(frame: CGRect(x: 0, y: 0, width: 200, height: 34))
    field.placeholder = "Search"
    field.returnKeyType = .search
    let node = try read(field)
    XCTAssertEqual(node.inputKind, .search)
    XCTAssertEqual(node.value, "")
    XCTAssertEqual(texts(in: node), ["Search"])
  }

  func testAPlaceholderWithAFontButNoColorIsInThePlaceholderColor() throws {
    // React Native's text field gives its placeholder the field's font and no color when the app
    // sets no placeholderTextColor; UIKit draws it in placeholderText.
    let field = UITextField(frame: CGRect(x: 0, y: 0, width: 200, height: 34))
    field.attributedPlaceholder = NSAttributedString(
      string: "Password", attributes: [.font: UIFont.systemFont(ofSize: 16)])
    let node = try read(field)
    let placeholder = try XCTUnwrap(node.children.first { $0.type == .text })
    XCTAssertEqual(
      placeholder.style.color, Colors.hex(UIColor.placeholderText, in: field.traitCollection))
  }

  func testHostingViewsAreKnownByTheirClassName() {
    XCTAssertTrue(
      TreeReader.isHostingViewName(
        "SwiftUI._UIHostingView<SwiftUI.ModifiedContent<App.RootView, SwiftUI.EmptyModifier>>"))
    XCTAssertTrue(
      TreeReader.isHostingViewName(
        "SwiftUI.(unknown context at $1d2f3a4b8).NavigationStackHostingController<SwiftUI.AnyView>.HostingView"
      ))
    XCTAssertTrue(TreeReader.isHostingViewName("SwiftUI.CellHostingView<SwiftUI.AnyView>"))
    XCTAssertFalse(TreeReader.isHostingViewName("SwiftUI.HostingScrollView"))
    XCTAssertFalse(
      TreeReader.isHostingViewName("SwiftUI.PlatformViewHost<SwiftUI._UIHostingView<App.Row>>"))
    XCTAssertFalse(TreeReader.isHostingViewName("App.MyHostingView"))
    XCTAssertTrue(TreeReader.isHostingView(UIHostingController(rootView: Text("x")).view))
  }

  func testInputKinds() {
    XCTAssertEqual(
      TreeReader.inputKind(
        keyboard: .decimalPad, returnKey: .default, search: false, multiline: false), .number)
    XCTAssertEqual(
      TreeReader.inputKind(
        keyboard: .phonePad, returnKey: .default, search: false, multiline: false), .tel)
    XCTAssertEqual(
      TreeReader.inputKind(keyboard: .URL, returnKey: .default, search: false, multiline: false),
      .url)
    XCTAssertEqual(
      TreeReader.inputKind(keyboard: .default, returnKey: .default, search: true, multiline: false),
      .search)
    XCTAssertEqual(
      TreeReader.inputKind(keyboard: .default, returnKey: .default, search: false, multiline: true),
      .textarea)
    XCTAssertEqual(
      TreeReader.inputKind(
        keyboard: .default, returnKey: .default, search: false, multiline: false), .text)
    XCTAssertEqual(
      TreeReader.inputKind(
        keyboard: .asciiCapableNumberPad, returnKey: .default, search: false, multiline: false),
      .number)
  }

  func testTheKeysOfAKeyboardThatItsKindDoesNotSay() throws {
    let field = UITextField(frame: CGRect(x: 0, y: 0, width: 200, height: 34))
    let plain = try read(field)
    XCTAssertNil(plain.json["keyboard"])
    XCTAssertNil(plain.json["enterKey"])

    let keyboards: [(UIKeyboardType, String?)] = [
      (.numbersAndPunctuation, "numbers-and-signs"), (.namePhonePad, "text"),
      (.webSearch, "web-search"), (.numberPad, nil), (.asciiCapableNumberPad, nil),
    ]
    for (type, name) in keyboards {
      field.keyboardType = type
      XCTAssertEqual(try read(field).json["keyboard"], name.map { .string($0) })
    }
    let enterKeys: [(UIReturnKeyType, String?)] = [
      (.done, "done"), (.go, "go"), (.send, "send"), (.next, "next"), (.search, "search"),
      (.google, "search"), (.join, "join"), (.route, "route"), (.continue, "continue"),
      (.default, nil), (.emergencyCall, nil),
    ]
    for (type, name) in enterKeys {
      field.returnKeyType = type
      XCTAssertEqual(try read(field).json["enterKey"], name.map { .string($0) })
    }

    let editor = UITextView(frame: CGRect(x: 0, y: 0, width: 200, height: 80))
    editor.returnKeyType = .send
    XCTAssertEqual(try read(editor).json["enterKey"], .string("send"))

    field.keyboardType = .numbersAndPunctuation
    field.returnKeyType = .done
    field.isSecureTextEntry = true
    let password = try read(field)
    XCTAssertNil(password.json["keyboard"])
    XCTAssertNil(password.json["enterKey"])
  }

  func testControls() throws {
    let toggle = UISwitch()
    toggle.isOn = true
    toggle.isEnabled = false
    let on = try read(toggle)
    XCTAssertEqual(on.type, .switchControl)
    XCTAssertEqual(on.checked, true)
    XCTAssertTrue(on.disabled)
    // A switch holds what it shows (ControlLookTests).
    XCTAssertFalse(on.children.isEmpty)

    let slider = UISlider(frame: CGRect(x: 0, y: 0, width: 200, height: 30))
    slider.minimumValue = 0
    slider.maximumValue = 10
    slider.value = 4
    let read = try read(slider)
    XCTAssertEqual([read.number, read.minimum, read.maximum], [4, 0, 10])

    let progress = UIProgressView(frame: CGRect(x: 0, y: 0, width: 200, height: 4))
    progress.progress = 0.5
    let bar = try self.read(progress)
    XCTAssertEqual(bar.shape, "linear")
    XCTAssertEqual(bar.number, 0.5)
    // What a bar and a spinner hold is in ControlLookTests.

    let spinner = UIActivityIndicatorView(style: .medium)
    spinner.startAnimating()
    let circle = try self.read(spinner)
    XCTAssertEqual(circle.shape, "circular")
    XCTAssertNil(circle.number)
  }

  func testAScrollingViewPlacesItsChildrenInItsContent() throws {
    let scroll = UIScrollView(frame: CGRect(x: 0, y: 0, width: 200, height: 300))
    scroll.contentInsetAdjustmentBehavior = .never
    scroll.contentSize = CGSize(width: 200, height: 1000)
    let label = UILabel(frame: CGRect(x: 10, y: 500, width: 100, height: 20))
    label.text = "Far down"
    scroll.addSubview(label)
    scroll.contentOffset = CGPoint(x: 0, y: 420)
    let node = try read(scroll)
    XCTAssertEqual(node.scroll, CGPoint(x: 0, y: 420))
    let text = try XCTUnwrap(node.children.first { $0.type == .text })
    XCTAssertEqual(text.frame.origin, CGPoint(x: 10, y: 500))
  }

  func testABlockedViewIsAPlaceholderAndNothingInItIsRead() throws {
    let card = UIView(frame: CGRect(x: 0, y: 0, width: 200, height: 100))
    card.accessibilityIdentifier = "card"
    let label = UILabel(frame: CGRect(x: 0, y: 0, width: 100, height: 20))
    label.text = "4111 1111 1111 1111"
    card.addSubview(label)
    let node = try read(card, with: reader { $0.blockSelector = ["card"] })
    XCTAssertEqual(
      node.json,
      [
        "id": 2, "type": "placeholder", "x": 0, "y": 0, "width": 200, "height": 100,
        "label": "blocked",
      ])
  }

  func testAMaskSelectorMasksTheTextsInside() throws {
    let box = UIView(frame: CGRect(x: 0, y: 0, width: 200, height: 100))
    box.accessibilityIdentifier = "private-notes"
    let label = UILabel(frame: CGRect(x: 0, y: 0, width: 100, height: 20))
    label.text = "Dear diary"
    box.addSubview(label)
    var options = RecordOptions()
    options.maskTextSelector = [.regex(try NSRegularExpression(pattern: "^private-"))]
    let node = try read(
      box, with: TreeReader(options: options, ids: IDStore(), pictures: Pictures()))
    Privacy(options: options).apply(to: node)
    XCTAssertEqual(texts(in: node), ["**** *****"])
  }

  func testAViewThatDrawsNothingIsNoWireframeWhateverItHolds() throws {
    let screen = UIView(frame: CGRect(x: 0, y: 0, width: 300, height: 400))
    screen.backgroundColor = .white
    let wrapper = UIView(frame: CGRect(x: 10, y: 20, width: 280, height: 300))
    screen.addSubview(wrapper)
    let inner = UIView(frame: CGRect(x: 5, y: 5, width: 200, height: 200))
    wrapper.addSubview(inner)
    let first = UILabel(frame: CGRect(x: 1, y: 2, width: 100, height: 20))
    first.text = "First"
    inner.addSubview(first)

    // One view inside: it is recorded in the view around the ones that draw nothing, where it is on the screen.
    let reader = self.reader()
    let one = try read(screen, with: reader)
    XCTAssertEqual(one.children.map(\.text), ["First"])
    XCTAssertEqual(one.children[0].frame, CGRect(x: 16, y: 27, width: 100, height: 20))

    // Two views inside, as while one screen takes the place of another: the first keeps its parent and its place.
    let second = UILabel(frame: CGRect(x: 1, y: 30, width: 100, height: 20))
    second.text = "Second"
    inner.addSubview(second)
    let two = try read(screen, with: reader)
    XCTAssertEqual(two.children.map(\.text), ["First", "Second"])
    XCTAssertEqual(two.children[0].id, one.children[0].id)
    XCTAssertEqual(two.children[0].frame, one.children[0].frame)
    XCTAssertEqual(two.children[1].frame, CGRect(x: 16, y: 55, width: 100, height: 20))
    let changes = Differ.diff(old: one, new: two)
    XCTAssertTrue(changes.removes.isEmpty)
    XCTAssertEqual(changes.adds.count, 1)

    // A view that draws something, or that the developer named, is a wireframe.
    wrapper.accessibilityIdentifier = "panel"
    inner.backgroundColor = .red
    let named = try read(screen, with: reader)
    XCTAssertEqual(named.children.map(\.identifier), ["panel"])
    XCTAssertEqual(named.children[0].children.count, 1)
    XCTAssertEqual(named.children[0].children[0].children.map(\.text), ["First", "Second"])

    // A view that draws nothing and holds nothing is left out.
    XCTAssertTrue(
      try read(
        {
          let empty = UIView(frame: CGRect(x: 0, y: 0, width: 50, height: 50))
          empty.backgroundColor = .white
          empty.addSubview(UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 10)))
          return empty
        }()
      ).children.isEmpty)
  }

  func testAHiddenViewIsNotRead() throws {
    let view = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
    view.backgroundColor = .red
    view.isHidden = true
    XCTAssertNil(try reader().view(view, at: .zero, context: .init()))
    view.isHidden = false
    view.alpha = 0
    XCTAssertNil(try reader().view(view, at: .zero, context: .init()))
  }

  func testAViewKeepsItsIdAndANewViewGetsANewOne() throws {
    let reader = reader()
    let first = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
    let second = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
    let id = try read(first, with: reader).id
    XCTAssertEqual(try read(first, with: reader).id, id)
    XCTAssertNotEqual(try read(second, with: reader).id, id)
  }

  func testASmallSymbolIsRecordedWithItsPixelsAndALargeOneIsNot() throws {
    let symbol = try XCTUnwrap(UIImage(systemName: "star.fill"))
    let small = UIImageView(frame: CGRect(x: 0, y: 0, width: 20, height: 20))
    small.image = symbol
    small.tintColor = .red
    XCTAssertEqual(try read(small).src?.hasPrefix("data:image/png;base64,"), true)

    let large = UIImageView(frame: CGRect(x: 0, y: 0, width: 60, height: 60))
    large.image = symbol
    let node = try read(large)
    XCTAssertEqual(node.type, .image)
    XCTAssertNil(node.src)

    // An icon of a tab bar, which UIKit draws 25 to 33 points wide, is inside the limit of 36 points.
    let tab = UIImageView(frame: CGRect(x: 0, y: 0, width: 33, height: 31))
    tab.image = symbol
    XCTAssertEqual(RecordOptions().inlineIconSize, 36)
    XCTAssertEqual(try read(tab).src?.hasPrefix("data:image/png;base64,"), true)
    XCTAssertNil(try read(tab, with: reader { $0.inlineIconSize = 24 }).src)
    let over = UIImageView(frame: CGRect(x: 0, y: 0, width: 37, height: 31))
    over.image = symbol
    XCTAssertNil(try read(over).src)

    // With the option set to 0 no picture is recorded with its pixels.
    XCTAssertNil(try read(small, with: reader { $0.inlineIconSize = 0 }).src)

    // A picture whose address is longer than the limit is left out.
    let length = try XCTUnwrap(try read(small).src).utf8.count
    XCTAssertNotNil(try read(small, with: reader { $0.maxInlineIconLength = length }).src)
    XCTAssertNil(try read(small, with: reader { $0.maxInlineIconLength = length - 1 }).src)
  }

  func testAPictureInFullColorIsNeverRecordedWithItsPixels() throws {
    let renderer = UIGraphicsImageRenderer(size: CGSize(width: 16, height: 16))
    let photo = renderer.image { context in
      UIColor.orange.setFill()
      context.fill(CGRect(x: 0, y: 0, width: 16, height: 16))
    }
    let view = UIImageView(frame: CGRect(x: 0, y: 0, width: 16, height: 16))
    view.image = photo
    let node = try read(view)
    XCTAssertEqual(node.type, .image)
    XCTAssertNil(node.src)
    XCTAssertNil(node.vector)
  }

  func testASwiftUIScreen() throws {
    let host = UIHostingController(
      rootView: VStack(spacing: 8) {
        Text("Hello SwiftUI").font(.system(size: 20, weight: .bold)).foregroundStyle(
          Color(red: 1, green: 0, blue: 0))
        RoundedRectangle(cornerRadius: 10).fill(Color(red: 0, green: 0, blue: 1)).frame(
          width: 120, height: 40)
        Image(systemName: "star.fill").font(.system(size: 16))
        Text("someone@example.com").privacySensitive()
      })
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
    window.rootViewController = host
    window.isHidden = false
    window.layoutIfNeeded()
    // SwiftUI draws on the next turn of the run loop.
    var root: Node?
    for _ in 0..<40 {
      RunLoop.main.run(until: Date().addingTimeInterval(0.05))
      root = try reader().view(window, at: .zero, context: .init(), collapse: false)
      if let root, texts(in: root).contains("Hello SwiftUI") { break }
    }
    let read = try XCTUnwrap(root)
    try XCTSkipUnless(
      texts(in: read).contains("Hello SwiftUI"),
      "SwiftUI draws nothing in a test with no app around it")

    let title = try XCTUnwrap(all(in: read).first { $0.text == "Hello SwiftUI" })
    XCTAssertEqual(title.style.color, "#ff0000")
    XCTAssertEqual(title.style.fontSize, 20)
    XCTAssertEqual(title.style.fontWeight, 700)

    let box = try XCTUnwrap(all(in: read).first { $0.style.backgroundColor == "#0000ff" })
    XCTAssertEqual(box.frame.size, CGSize(width: 120, height: 40))
    XCTAssertEqual(box.style.borderRadius, [10])

    let sensitive = try XCTUnwrap(all(in: read).first { $0.text == "someone@example.com" })
    XCTAssertEqual(sensitive.maskDecision, true)

    XCTAssertTrue(all(in: read).contains { $0.type == .image })
    XCTAssertEqual(Set(all(in: read).map(\.id)).count, all(in: read).count)
  }

  private func all(in node: Node) -> [Node] {
    [node] + node.children.flatMap(all)
  }

  private func texts(in node: Node) -> [String] {
    all(in: node).compactMap(\.text)
  }
}
