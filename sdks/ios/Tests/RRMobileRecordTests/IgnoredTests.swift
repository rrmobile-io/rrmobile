import SwiftUI
import UIKit
import XCTest

@testable import RRMobileRecord

/// Ignored inputs (specs/api/privacy.md#ignore, rule 5): once recorded, only their place, their size and
/// their focus change. Each input is shown twice, once ignored and once not. The one with no marker
/// shows that the change would be recorded, so the ignored one is quiet for the right reason.
@MainActor
final class IgnoredTests: XCTestCase {
  private let reader = TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
  private var windows: [UIWindow] = []
  private var events: [Event] = []

  override func tearDown() {
    for window in windows { window.isHidden = true }
    windows = []
    super.tearDown()
  }

  private func pipeline() -> Pipeline {
    var options = RecordOptions()
    options.maskAllInputs = false
    events = []
    return Pipeline(options: options) { [unowned self] event, _ in events.append(event) }
  }

  private func show(_ controller: UIViewController) -> UIWindow {
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
    window.rootViewController = controller
    window.isHidden = false
    windows.append(window)
    settle(window)
    return window
  }

  private func settle(_ window: UIWindow) {
    window.layoutIfNeeded()
    RunLoop.main.run(until: Date().addingTimeInterval(0.4))
  }

  private func read(_ window: UIWindow) throws -> Node {
    try XCTUnwrap(reader.view(window, at: .zero, context: .init(), collapse: false))
  }

  private func all(_ node: Node) -> [Node] { [node] + node.children.flatMap(all) }

  private func ids(_ node: Node) -> Set<Int> { Set(all(node).map(\.id)) }

  /// The wireframes that the events since `mark` change something of. A place and a size count too:
  /// nothing here moves a whole input.
  private func touched(since mark: Int) -> Set<Int> {
    var found: Set<Int> = []
    func add(_ value: JSONValue?) {
      if case .number(let id)? = value { found.insert(Int(id)) }
    }
    func inside(_ node: JSONValue?) {
      add(node?["id"])
      for child in node?["children"]?.items ?? [] { inside(child) }
    }
    for event in events.dropFirst(mark) where event.type == Pipeline.incremental {
      switch event.data["source"] {
      case .number(0)?:
        for remove in event.data["removes"]?.items ?? [] {
          add(remove["id"])
          add(remove["parentId"])
        }
        for added in event.data["adds"]?.items ?? [] {
          add(added["parentId"])
          inside(added["node"])
        }
        for text in event.data["texts"]?.items ?? [] { add(text["id"]) }
        for change in event.data["attributes"]?.items ?? [] { add(change["id"]) }
      case .number(5)?: add(event.data["id"])
      default: break
      }
    }
    return found
  }

  private func check(
    _ window: UIWindow, ignored: (Node) throws -> [Node], free: (Node) throws -> [Node],
    change: () -> Void, file: StaticString = #filePath, line: UInt = #line
  ) throws {
    let pipeline = pipeline()
    let before = try read(window)
    pipeline.snapshot(before, meta: .null, timestamp: 0, isCheckout: false)
    let quiet = try ignored(before).map(ids)
    let loud = try free(before).map(ids)
    XCTAssertFalse(quiet.isEmpty, "nothing is ignored", file: file, line: line)
    let mark = events.count
    change()
    settle(window)
    pipeline.update(try read(window), timestamp: 1000)
    pipeline.tick(timestamp: 5000)
    let touched = touched(since: mark)
    for (place, input) in quiet.enumerated() {
      XCTAssertEqual(
        touched.intersection(input), [], "input \(place) is ignored", file: file, line: line)
    }
    for (place, input) in loud.enumerated() {
      XCTAssertFalse(
        touched.isDisjoint(with: input), "input \(place) with no marker records the change",
        file: file, line: line)
    }
    // The next full snapshot holds every input as it is now.
    let last = try read(window)
    pipeline.snapshot(last, meta: .null, timestamp: 9000, isCheckout: true)
    XCTAssertEqual(events.last?.data["node"], last.json, file: file, line: line)
  }

  private func named(_ name: String, in root: Node) throws -> Node {
    // The box around a text field's input hands its identifier to the input.
    try XCTUnwrap(
      all(root).first { $0.identifier == name && $0.ownInput == nil }.map { input in
        all(root).first { $0.ownInput === input } ?? input
      }, "no \(name)")
  }

  func testNothingOfAnIgnoredUIKitInputChanges() throws {
    let screen = UIViewController()
    var pairs: [[UIView]] = []
    for make in [
      { UISlider() }, { UISwitch() },
      {
        let field = UITextField()
        field.placeholder = "City"
        // The button that clears the field comes with the first letter.
        field.clearButtonMode = .always
        return field
      },
      {
        let field = UITextField()
        field.borderStyle = .roundedRect
        field.placeholder = "Street"
        return field
      },
      { UITextView() }, { UISearchTextField() },
    ] as [() -> UIView] {
      let pair = [make(), make()]
      for (place, view) in pair.enumerated() {
        view.accessibilityIdentifier = "\(place == 0 ? "ignored" : "free")\(pairs.count)"
        view.frame = CGRect(
          x: 20, y: 80 + 100 * pairs.count + 45 * place, width: view is UISwitch ? 60 : 300,
          height: 36)
        screen.view.addSubview(view)
      }
      pair[0].rrIgnore()
      pairs.append(pair)
    }
    let named = { (name: String) in
      { (root: Node) in try (0..<pairs.count).map { try self.named("\(name)\($0)", in: root) } }
    }
    try check(show(screen), ignored: named("ignored"), free: named("free")) {
      for view in pairs.joined() {
        switch view {
        case let slider as UISlider: slider.value = 0.9
        case let toggle as UISwitch: toggle.setOn(true, animated: false)
        case let field as UITextField: field.text = "Bergen"
        case let text as UITextView: text.text = "Bergen"
        default: XCTFail("no change for \(view)")
        }
      }
    }
  }

  private final class Values: ObservableObject {
    @Published var on = false
    @Published var level = 0.1
    @Published var text = ""
  }

  private struct Form: View {
    @ObservedObject var values: Values
    var body: some View {
      VStack {
        Toggle("Offers", isOn: $values.on)
        Slider(value: $values.level)
        TextField("City", text: $values.text)
      }
    }
  }

  func testNothingOfAnIgnoredSwiftUIInputChanges() throws {
    let values = Values()
    let window = show(
      UIHostingController(
        rootView: VStack {
          Form(values: values).rrIgnore()
          Form(values: values)
        }))
    let inputs = { (ignored: Bool) in
      { (root: Node) -> [Node] in
        self.all(root).filter { node in
          [.input, .slider, .switchControl].contains(node.type) && node.ignored == ignored
        }
      }
    }
    try XCTSkipUnless(
      inputs(true)(try read(window)).count == 3,
      "SwiftUI draws nothing in a test with no app around it")
    try check(window, ignored: inputs(true), free: inputs(false)) {
      values.on = true
      values.level = 0.9
      values.text = "Bergen"
    }
  }

  func testAnIgnoredInputFollowsItsViewAndItsFocusIsRecorded() throws {
    let field = UITextField(frame: CGRect(x: 20, y: 100, width: 200, height: 36))
    field.borderStyle = .roundedRect
    field.rrIgnore()
    let screen = UIViewController()
    screen.view.addSubview(field)
    let window = show(screen)
    let pipeline = pipeline()
    let before = try read(window)
    pipeline.snapshot(before, meta: .null, timestamp: 0, isCheckout: false)
    let box = try XCTUnwrap(all(before).first { $0.ownInput != nil })
    let input = try XCTUnwrap(box.ownInput)
    field.frame.origin.y = 300
    field.text = "Bergen"
    let after = try read(window)
    all(after).first { $0.ownInput != nil }?.ownInput?.focused = true
    pipeline.update(after, timestamp: 1000)
    let sent = events.dropFirst(2)
    XCTAssertEqual(sent.count, 2)
    XCTAssertEqual(
      sent.first?.data["attributes"],
      [["id": .number(Double(box.id)), "attributes": ["y": 300]]])
    XCTAssertEqual(sent.last?.data["source"], 2)
    XCTAssertEqual(sent.last?.data["id"], .number(Double(input.id)))
    // The tree it was compared with is not changed, and the focus is not sent twice.
    XCTAssertFalse(input.focused)
    let again = try read(window)
    all(again).first { $0.ownInput != nil }?.ownInput?.focused = true
    pipeline.update(again, timestamp: 2000)
    XCTAssertEqual(events.count, 4)
  }

  func testAMarkerThatComesOrGoesHoldsFromThenOn() {
    func tree(_ level: Double, ignored: Bool) -> Node {
      let root = Node(id: 1, type: .root, frame: CGRect(x: 0, y: 0, width: 100, height: 100))
      let slider = Node(id: 2, type: .slider, frame: CGRect(x: 0, y: 0, width: 100, height: 20))
      slider.number = level
      slider.ignored = ignored
      slider.children = [
        Node(id: 3, type: .view, frame: CGRect(x: level * 80, y: 0, width: 20, height: 20))
      ]
      root.children = [slider]
      return root
    }
    let pipeline = pipeline()
    pipeline.snapshot(tree(0.1, ignored: false), meta: .null, timestamp: 0, isCheckout: false)
    // With the marker only just there, the value of this reading is not recorded either.
    pipeline.update(tree(0.5, ignored: true), timestamp: 1000)
    pipeline.update(tree(0.7, ignored: true), timestamp: 2000)
    XCTAssertEqual(events.count, 2)
    pipeline.update(tree(0.9, ignored: false), timestamp: 3000)
    pipeline.tick(timestamp: 9000)
    XCTAssertEqual(events.count, 4)
  }

  func testWhatIsNoInputIsNotHeld() {
    func tree(_ text: String) -> Node {
      let root = Node(id: 1, type: .root, frame: CGRect(x: 0, y: 0, width: 100, height: 100))
      let label = Node(id: 2, type: .text, frame: CGRect(x: 0, y: 0, width: 100, height: 20))
      label.text = text
      label.ignored = true
      root.children = [label]
      return root
    }
    let pipeline = pipeline()
    pipeline.snapshot(tree("a"), meta: .null, timestamp: 0, isCheckout: false)
    pipeline.update(tree("b"), timestamp: 1000)
    XCTAssertEqual(touched(since: 2), [2])
  }
}
