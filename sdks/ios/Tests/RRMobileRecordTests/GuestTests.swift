import UIKit
import WebKit
import XCTest

@_spi(Guest) @_spi(Face) @testable import RRMobileRecord

/// The entry for a guest (feature spec 012): the host's copy of what a guest shows, what the pipeline
/// emits for it, and the view of a guest among UIKit views.
@MainActor
final class GuestTests: XCTestCase {
  private final class Listener: GuestListener {
    var recordings: [[String: Any]?] = []
    var wanted = 0
    func recordingChanged(_ options: [String: Any]?) { recordings.append(options) }
    func treeWanted() { wanted += 1 }
  }

  private static let base = 1_000_000_000
  private var base: Int { GuestTests.base }
  /// The ID of the wireframe of the view that shows Flutter, in `root`.
  private let flutterView = 3

  private var events: [Event] = []
  private var wanted: [Guest] = []
  private let listener = Listener()

  private func guest() -> Guest { Guest(idBase: base, listener: listener) }

  private func pipeline() -> Pipeline {
    events = []
    wanted = []
    let pipeline = Pipeline(options: RecordOptions()) { [unowned self] event, _ in
      events.append(event)
    }
    pipeline.onTreeWanted = { [unowned self] in wanted.append($0) }
    return pipeline
  }

  private func meta(_ toolkit: String = "uikit") -> JSONValue {
    ["href": "home", "rrmobile": ["platform": "ios", "toolkit": .string(toolkit)]]
  }

  /// A reading with a window that holds the view that shows Flutter, and `extra` beside it.
  private func root(_ guest: Guest?, extra: Node? = nil, natives: [NativeNode]? = nil) -> Node {
    let flutter = box(flutterView, guest == nil ? .placeholder : .view, width: 400, height: 800)
    if let guest { flutter.guestKey = guest } else { flutter.label = "flutter" }
    flutter.natives = natives
    return box(
      1, .root, width: 400, height: 800,
      [box(2, .view, width: 400, height: 800, [flutter] + (extra.map { [$0] } ?? []))])
  }

  private func node(
    _ id: Int, _ type: String, _ props: [String: JSONValue] = [:], _ children: [JSONValue] = []
  ) -> JSONValue {
    var out = props
    out["id"] = .number(Double(id))
    out["type"] = .string(type)
    if !children.isEmpty { out["children"] = .array(children) }
    return .object(out)
  }

  private func screen() -> JSONValue {
    node(
      base + 1, "view", ["x": 0, "y": 0, "width": 400, "height": 800],
      [
        node(base + 2, "text", ["text": "Hello", "style": ["color": "#000000", "fontSize": 14]]),
        node(
          base + 3, "view", ["scrollY": 0],
          [node(base + 4, "input", ["value": "", "inputType": "text"])]),
        node(base + 5, "slider", ["value": 0.5]),
        node(base + 6, "switch", ["checked": false]),
      ])
  }

  private func mutation(
    removes: [JSONValue] = [], adds: [JSONValue] = [], texts: [JSONValue] = [],
    attributes: [JSONValue] = []
  ) -> JSONValue {
    [
      "source": 0, "removes": .array(removes), "adds": .array(adds), "texts": .array(texts),
      "attributes": .array(attributes),
    ]
  }

  /// The wireframe of the view that shows Flutter, in a full snapshot.
  private func shown(_ event: Event) throws -> JSONValue {
    let window = try XCTUnwrap(event.data["node"]?["children"]?.items?.first)
    return try XCTUnwrap(window["children"]?.items?.first)
  }

  // MARK: The copy (rules 17 and 18)

  func testTheCopyIsTheSubtreeItWasGiven() {
    let tree = GuestTree()
    XCTAssertTrue(tree.isEmpty)
    XCTAssertNil(tree.json)
    tree.replace(screen())
    XCTAssertEqual(tree.json, screen())
    XCTAssertEqual(tree.rootId, base + 1)
    tree.replace(nil)
    XCTAssertTrue(tree.isEmpty)
  }

  func testAUIChangeIsAppliedInAReadersOrder() throws {
    let tree = GuestTree()
    tree.replace(screen())
    tree.apply(
      mutation(
        removes: [["parentId": .number(Double(base + 1)), "id": .number(Double(base + 5))]],
        adds: [
          // Before the switch, and then before the one just added.
          [
            "parentId": .number(Double(base + 1)), "nextId": .number(Double(base + 6)),
            "node": node(base + 7, "text", ["text": "B"]),
          ],
          [
            "parentId": .number(Double(base + 1)), "nextId": .number(Double(base + 7)),
            "node": node(base + 8, "text", ["text": "A"]),
          ],
          [
            "parentId": .number(Double(base + 1)), "nextId": .null,
            "node": node(base + 9, "text", ["text": "Last"]),
          ],
        ],
        texts: [["id": .number(Double(base + 2)), "value": "Changed"]],
        attributes: [
          [
            "id": .number(Double(base + 2)),
            "attributes": [
              "style": ["color": .null, "fontSize": 16, "italic": true], "masked": true,
            ],
          ],
          ["id": .number(Double(base + 3)), "attributes": ["scrollY": .null, "disabled": true]],
        ]
      ))
    XCTAssertFalse(tree.broken)
    let children = try XCTUnwrap(tree.json?["children"]?.items)
    XCTAssertEqual(
      children.map { $0["id"]?.integer },
      [base + 2, base + 3, base + 8, base + 7, base + 6, base + 9])
    XCTAssertEqual(children[0]["text"], "Changed")
    // Style is merged one key at a time, and null takes a key away.
    XCTAssertEqual(children[0]["style"], ["fontSize": 16, "italic": true])
    XCTAssertEqual(children[0]["masked"], true)
    XCTAssertNil(children[1]["scrollY"])
    XCTAssertEqual(children[1]["disabled"], true)
  }

  func testAWireframeAddedAgainWithItsIDIsThereOnce() throws {
    let tree = GuestTree()
    tree.replace(screen())
    tree.apply(
      mutation(
        removes: [["parentId": .number(Double(base + 3)), "id": .number(Double(base + 4))]],
        adds: [
          [
            "parentId": .number(Double(base + 1)), "nextId": .null,
            "node": node(base + 4, "input", ["value": "moved", "inputType": "text"]),
          ]
        ]
      ))
    let children = try XCTUnwrap(tree.json?["children"]?.items)
    XCTAssertNil(children[1]["children"])
    XCTAssertEqual(children.last?["value"], "moved")
  }

  func testScrollsAndInputsChangeTheCopy() throws {
    let tree = GuestTree()
    tree.replace(screen())
    tree.apply(["source": 3, "id": .number(Double(base + 3)), "x": 0, "y": 120.5])
    tree.apply(["source": 5, "id": .number(Double(base + 4)), "text": "typed", "isChecked": false])
    tree.apply(["source": 5, "id": .number(Double(base + 5)), "text": "0.75", "isChecked": false])
    tree.apply(["source": 5, "id": .number(Double(base + 6)), "text": "", "isChecked": true])
    // A touch changes no wireframe.
    tree.apply(["source": 2, "type": 7, "id": .number(Double(base + 2)), "x": 1, "y": 2])
    let children = try XCTUnwrap(tree.json?["children"]?.items)
    XCTAssertEqual(children[1]["scrollY"], 120.5)
    XCTAssertNil(children[1]["scrollX"])
    XCTAssertEqual(children[1]["children"]?.items?.first?["value"], "typed")
    XCTAssertEqual(children[2]["value"], 0.75)
    XCTAssertEqual(children[3]["checked"], true)
  }

  func testAChangeToAWireframeTheCopyDoesNotHaveBreaksIt() {
    let tree = GuestTree()
    tree.replace(screen())
    tree.apply(mutation(texts: [["id": .number(Double(base + 99)), "value": "?"]]))
    XCTAssertTrue(tree.broken)
    XCTAssertNil(tree.json)
    tree.replace(screen())
    XCTAssertFalse(tree.broken)
    XCTAssertEqual(tree.json, screen())
  }

  // MARK: The pipeline (rules 16 to 19, and 49)

  func testTheFirstSnapshotHoldsTheSubtreeAGuestHandedOverBeforeIt() throws {
    let pipeline = pipeline()
    let guest = guest()
    pipeline.guestTree(guest, screen(), toolkit: "material", timestamp: 10)
    // Nothing is emitted for a guest before the recording has begun.
    XCTAssertTrue(events.isEmpty)
    pipeline.snapshot(root(guest), meta: meta(), timestamp: 20, isCheckout: false, guestsOnly: true)
    XCTAssertEqual(events.map(\.type), [4, 2])
    // The screen's only native content is the Flutter view: the toolkit is the guest's alone.
    XCTAssertEqual(events[0].data["rrmobile"]?["toolkit"], "material")
    let view = try shown(events[1])
    XCTAssertEqual(view["type"], "view")
    XCTAssertEqual(view["children"], [screen()])
  }

  func testASubtreeThatArrivesLaterIsAddedUnderTheGuestsView() throws {
    let pipeline = pipeline()
    let guest = guest()
    pipeline.snapshot(root(guest), meta: meta(), timestamp: 20, isCheckout: false)
    XCTAssertNil(try shown(events[1])["children"])
    pipeline.guestTree(guest, screen(), toolkit: "cupertino", timestamp: 30)
    XCTAssertEqual(events.count, 3)
    XCTAssertEqual(events[2].data["removes"], [])
    XCTAssertEqual(
      events[2].data["adds"],
      [["parentId": .number(Double(flutterView)), "nextId": .null, "node": screen()]])
    // A second whole subtree replaces the first (rule 19).
    pipeline.guestTree(guest, node(base + 20, "view"), toolkit: "cupertino", timestamp: 40)
    XCTAssertEqual(
      events[3].data["removes"],
      [["parentId": .number(Double(flutterView)), "id": .number(Double(base + 1))]])
    XCTAssertEqual(
      events[3].data["adds"],
      [
        [
          "parentId": .number(Double(flutterView)), "nextId": .null,
          "node": node(base + 20, "view"),
        ]
      ])
  }

  func testWhatAGuestHandsOverIsEmittedAsItIsAndACheckoutHoldsIt() throws {
    let pipeline = pipeline()
    let guest = guest()
    pipeline.guestTree(guest, screen(), toolkit: "material", timestamp: 10)
    pipeline.snapshot(root(guest), meta: meta(), timestamp: 20, isCheckout: false, guestsOnly: true)
    let change = mutation(texts: [["id": .number(Double(base + 2)), "value": "Changed"]])
    pipeline.guestChange(guest, change, timestamp: 30)
    let scroll: JSONValue = ["source": 3, "id": .number(Double(base + 3)), "x": 0, "y": 64]
    pipeline.guestChange(guest, scroll, timestamp: 40)
    XCTAssertEqual(events.map(\.type), [4, 2, 3, 3])
    XCTAssertEqual(events[2].data, change)
    XCTAssertEqual(events[2].timestamp, 30)
    XCTAssertEqual(events[3].data, scroll)
    // A native reading that changed nothing says nothing about the guest's wireframes.
    pipeline.update(root(guest), timestamp: 50, guestsOnly: true)
    XCTAssertEqual(events.count, 4)
    // A full snapshot is written from the copy: nobody asks the guest (rule 18).
    pipeline.snapshot(root(guest), meta: meta(), timestamp: 60, isCheckout: true, guestsOnly: true)
    let inside = try XCTUnwrap(try shown(events[5])["children"]?.items?.first?["children"]?.items)
    XCTAssertEqual(inside[0]["text"], "Changed")
    XCTAssertEqual(inside[1]["scrollY"], 64)
    XCTAssertTrue(wanted.isEmpty)
  }

  func testAGuestThatJoinsLaterReplacesThePlaceholder() throws {
    let pipeline = pipeline()
    let guest = guest()
    pipeline.snapshot(root(nil), meta: meta(), timestamp: 20, isCheckout: false)
    XCTAssertEqual(try shown(events[1])["label"], "flutter")
    // The subtree comes first, and the reading that sees the guest's view after it.
    pipeline.guestTree(guest, screen(), toolkit: "material", timestamp: 30)
    XCTAssertEqual(events.count, 2)
    pipeline.update(root(guest), timestamp: 40, guestsOnly: true)
    XCTAssertEqual(events.count, 3)
    XCTAssertEqual(events[2].data["removes"], [["parentId": 2, "id": 3]])
    let view = try XCTUnwrap(events[2].data["adds"]?.items?.first?["node"])
    XCTAssertEqual(view["type"], "view")
    XCTAssertEqual(view["children"], [screen()])
  }

  func testAnotherGuestInTheSameViewPutsItsWireframesThere() throws {
    let pipeline = pipeline()
    let first = guest()
    pipeline.guestTree(first, screen(), toolkit: "material", timestamp: 10)
    pipeline.snapshot(root(first), meta: meta(), timestamp: 20, isCheckout: false, guestsOnly: true)
    // Dart started anew: the guest it had left, and a new one draws in the same view. Its subtree
    // is there before the host reads again.
    pipeline.guestLeft(first, timestamp: 30)
    let second = Guest(idBase: 2 * base, listener: listener)
    pipeline.guestTree(second, node(2 * base + 1, "view"), toolkit: "material", timestamp: 35)
    XCTAssertEqual(events.count, 3)
    pipeline.update(root(second), timestamp: 40, guestsOnly: true)
    XCTAssertEqual(events.count, 4)
    let view = try XCTUnwrap(events[3].data["adds"]?.items?.first?["node"])
    XCTAssertEqual(view["id"], 3)
    XCTAssertEqual(view["children"], [node(2 * base + 1, "view")])
  }

  func testTheToolkitNamesTheHostsFirstWhenNativeViewsShowSomething() {
    let pipeline = pipeline()
    let guest = guest()
    pipeline.guestTree(guest, screen(), toolkit: "material", timestamp: 10)
    pipeline.snapshot(
      root(guest, extra: label(9, "Native")), meta: meta(), timestamp: 20, isCheckout: false,
      guestsOnly: false)
    XCTAssertEqual(events[0].data["rrmobile"]?["toolkit"], "uikit+material")
  }

  func testAGuestThatLeavesTakesItsWireframesWithIt() throws {
    let pipeline = pipeline()
    let guest = guest()
    pipeline.guestTree(guest, screen(), toolkit: "material", timestamp: 10)
    pipeline.snapshot(root(guest), meta: meta(), timestamp: 20, isCheckout: false, guestsOnly: true)
    pipeline.guestLeft(guest, timestamp: 30)
    XCTAssertEqual(
      events[2].data["removes"],
      [["parentId": .number(Double(flutterView)), "id": .number(Double(base + 1))]])
    // What it hands over afterwards is dropped.
    pipeline.guestChange(
      guest, mutation(texts: [["id": .number(Double(base + 2)), "value": "Late"]]), timestamp: 40)
    XCTAssertEqual(events.count, 3)
    // The next reading has the placeholder in the view's place.
    pipeline.update(root(nil), timestamp: 50)
    XCTAssertEqual(events[3].data["removes"], [["parentId": 2, "id": 3]])
    XCTAssertEqual(events[3].data["adds"]?.items?.first?["node"]?["type"], "placeholder")
  }

  func testAChangeTheCopyCannotTakeAsksTheGuestForItsSubtreeAgain() {
    let pipeline = pipeline()
    let guest = guest()
    pipeline.guestTree(guest, screen(), toolkit: "material", timestamp: 10)
    pipeline.snapshot(root(guest), meta: meta(), timestamp: 20, isCheckout: false, guestsOnly: true)
    pipeline.guestChange(
      guest, mutation(texts: [["id": .number(Double(base + 99)), "value": "?"]]), timestamp: 30)
    XCTAssertEqual(wanted.count, 1)
    XCTAssertTrue(wanted.first === guest)
    // What was emitted for the guest is taken out, and the change itself is not emitted.
    XCTAssertEqual(events.count, 3)
    XCTAssertEqual(
      events[2].data["removes"],
      [["parentId": .number(Double(flutterView)), "id": .number(Double(base + 1))]])
    pipeline.guestTree(guest, screen(), toolkit: "material", timestamp: 40)
    XCTAssertEqual(events[3].data["removes"], [])
    XCTAssertEqual(events[3].data["adds"]?.items?.count, 1)
  }

  // MARK: The view of a guest among UIKit views (rules 10, 20 and 23)

  private func reader() -> TreeReader {
    TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
  }

  private func read(_ view: UIView) throws -> Node {
    try XCTUnwrap(reader().view(view, at: view.frame.origin, context: .init(), collapse: false))
  }

  private func all(_ node: Node) -> [Node] { [node] + node.children.flatMap(all) }

  /// A screen with a text and, in a wrapper, the view a guest draws into.
  private func stage() -> (screen: UIView, wrap: UIView, stage: UIView) {
    let screen = UIView(frame: CGRect(x: 0, y: 0, width: 300, height: 400))
    let title = UILabel(frame: CGRect(x: 0, y: 0, width: 200, height: 24))
    title.text = "Native title"
    screen.addSubview(title)
    let wrap = UIView(frame: CGRect(x: 20, y: 40, width: 200, height: 200))
    let stage = UIView(frame: CGRect(x: 10, y: 30, width: 120, height: 80))
    stage.accessibilityIdentifier = "stage"
    wrap.addSubview(stage)
    screen.addSubview(wrap)
    return (screen, wrap, stage)
  }

  private func joined(_ view: UIView) -> Guest {
    let guest = GuestHost.join(listener)
    guest.setView(view)
    addTeardownBlock { @MainActor in guest.leave() }
    return guest
  }

  func testTheViewOfAGuestIsAViewThatIsNotReadInside() throws {
    let views = stage()
    let inner = UILabel(frame: CGRect(x: 0, y: 0, width: 100, height: 20))
    inner.text = "Never read"
    views.stage.addSubview(inner)
    let guest = joined(views.stage)
    let root = try read(views.screen)
    let node = try XCTUnwrap(all(root).first { $0.guestKey != nil })
    XCTAssertTrue(node.guestKey === guest)
    XCTAssertEqual(node.type, .view)
    XCTAssertEqual(node.frame.size, CGSize(width: 120, height: 80))
    XCTAssertTrue(node.children.isEmpty)
    XCTAssertFalse(all(root).contains { $0.text == "Never read" })
    // A text beside it makes the reading more than the guest's.
    XCTAssertFalse(Recorder.showsOnlyGuests(root))
    XCTAssertTrue(Recorder.showsOnlyGuests(try read(views.wrap)))
    XCTAssertFalse(Recorder.showsOnlyGuests(try read(UIView(frame: views.wrap.frame))))
    // A touch on it is the guest's to hand over.
    XCTAssertTrue(Guests.shared.owns(inner))
    XCTAssertFalse(Guests.shared.owns(views.wrap))
  }

  func testAMaskAroundAGuestsViewHidesWhatTheGuestShows() throws {
    let views = stage()
    views.wrap.rrMask()
    _ = joined(views.stage)
    let root = try read(views.screen)
    XCTAssertNil(all(root).first { $0.guestKey != nil })
    let node = try XCTUnwrap(all(root).first { $0.label == "flutter" })
    XCTAssertEqual(node.type, .placeholder)
    // The host records the touches on a view it shows as a placeholder.
    XCTAssertFalse(Guests.shared.owns(views.stage))
    // An unmask marker on the view itself takes the mask away again.
    views.stage.rrUnmask()
    XCTAssertNotNil(all(try read(views.screen)).first { $0.guestKey != nil })
  }

  func testAnIgnoreAroundAGuestsViewHidesItToo() throws {
    let views = stage()
    views.stage.rrIgnore()
    _ = joined(views.stage)
    let root = try read(views.screen)
    XCTAssertNil(all(root).first { $0.guestKey != nil })
    XCTAssertNotNil(all(root).first { $0.label == "flutter" })
  }

  func testABlockOnAGuestsViewIsABlock() throws {
    let views = stage()
    views.stage.rrBlock()
    _ = joined(views.stage)
    let root = try read(views.screen)
    XCTAssertNil(all(root).first { $0.guestKey != nil })
    XCTAssertNil(all(root).first { $0.label == "flutter" })
    XCTAssertNotNil(all(root).first { $0.label == "blocked" })
  }

  func testAFlutterViewNoGuestJoinedIsAPlaceholder() throws {
    // A class with the name Flutter gives the view it draws into.
    let name = "FlutterView"
    let made: AnyClass = try XCTUnwrap(
      NSClassFromString(name)
        ?? {
          guard let pair = objc_allocateClassPair(UIView.self, name, 0) else { return nil }
          objc_registerClassPair(pair)
          return pair
        }())
    let kind = try XCTUnwrap(made as? UIView.Type)
    let view = kind.init(frame: CGRect(x: 0, y: 0, width: 100, height: 50))
    let label = UILabel(frame: view.bounds)
    label.text = "Never read"
    view.addSubview(label)
    let node = try read(view)
    XCTAssertEqual(node.type, .placeholder)
    XCTAssertEqual(node.label, "flutter")
    XCTAssertTrue(node.children.isEmpty)
    XCTAssertNil(Guests.shared.toolkit(of: UIView()))
  }

  /// A view of a class with `name`, as a guest's toolkit gives the view it draws into.
  private func view(ofClassNamed name: String, frame: CGRect) throws -> UIView {
    let made: AnyClass = try XCTUnwrap(
      NSClassFromString(name)
        ?? {
          guard let pair = objc_allocateClassPair(UIView.self, name, 0) else { return nil }
          objc_registerClassPair(pair)
          return pair
        }())
    return try XCTUnwrap(made as? UIView.Type).init(frame: frame)
  }

  // MARK: A guest with traits of its own (specs/platforms/ios.md, A guest, rules 20 to 22)

  func testAComposeViewNoGuestJoinedIsAPlaceholder() throws {
    // The class Compose Multiplatform gives the view that holds a Compose screen.
    let view = try view(
      ofClassNamed: "CMPContainerView", frame: CGRect(x: 0, y: 0, width: 100, height: 50))
    let label = UILabel(frame: view.bounds)
    label.text = "Never read"
    view.addSubview(label)
    let node = try read(view)
    XCTAssertEqual(node.type, .placeholder)
    XCTAssertEqual(node.label, "compose")
    XCTAssertTrue(node.children.isEmpty)
    // With a guest it is the guest's view.
    let guest = GuestHost.join(
      listener, traits: GuestTraits(label: "compose", hostRecordsTouches: true))
    guest.setView(view)
    defer { guest.leave() }
    XCTAssertTrue(try read(view).guestKey === guest)
  }

  func testAGuestNamesItsPlaceholderAndCanLeaveItsTouchesToTheHost() throws {
    let views = stage()
    let inner = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
    views.stage.addSubview(inner)
    let guest = GuestHost.join(
      listener, traits: GuestTraits(label: "compose", hostRecordsTouches: true))
    guest.setView(views.stage)
    defer { guest.leave() }
    XCTAssertNotNil(all(try read(views.screen)).first { $0.guestKey === guest })
    // The host records a touch on the view of this guest itself.
    XCTAssertFalse(Guests.shared.owns(inner))
    XCTAssertFalse(Guests.shared.owns(views.stage))
    // Hidden by a mask of the host's, the view is a placeholder with the guest's label.
    views.wrap.rrMask()
    let hidden = try read(views.screen)
    XCTAssertNil(all(hidden).first { $0.guestKey != nil })
    XCTAssertEqual(all(hidden).first { $0.type == .placeholder }?.label, "compose")
    // The defaults are Flutter's.
    XCTAssertEqual(GuestTraits().label, "flutter")
    XCTAssertFalse(GuestTraits().hostRecordsTouches)
  }

  func testTheHostFindsTheWireframeUnderATouchInItsCopyOfAGuestsSubtree() throws {
    let pipeline = pipeline()
    let guest = guest()
    // A screen of the guest's: a button, and a list that is scrolled by 100 and cuts off its rows.
    pipeline.guestTree(
      guest,
      node(
        base + 1, "view", ["x": 0, "y": 0, "width": 400, "height": 800],
        [
          node(base + 2, "button", ["x": 20, "y": 30, "width": 100, "height": 40]),
          node(
            base + 3, "view", ["x": 0, "y": 200, "width": 400, "height": 300, "scrollY": 100],
            [
              node(base + 4, "text", ["x": 0, "y": 0, "width": 400, "height": 150]),
              node(base + 5, "text", ["x": 0, "y": 150, "width": 400, "height": 150]),
              node(base + 6, "text", ["x": 0, "y": 600, "width": 400, "height": 150]),
            ]),
        ]), toolkit: "compose", timestamp: 10)
    // The view of the guest starts at 0, 100 of the window.
    let view = box(flutterView, .view, y: 100, width: 400, height: 800)
    view.guestKey = guest
    let over = box(9, .view, x: 300, y: 100, width: 100, height: 50)
    pipeline.snapshot(
      box(
        1, .root, width: 400, height: 900, [box(2, .view, width: 400, height: 900, [view, over])]),
      meta: meta(), timestamp: 20, isCheckout: false)
    func touched(_ x: CGFloat, _ y: CGFloat) -> JSONValue? {
      pipeline.touch(.touchStart, at: CGPoint(x: x, y: y), pointerType: 2, finger: 0, timestamp: 30)
      return events.last?.data["id"]
    }
    XCTAssertEqual(touched(30, 140), .number(Double(base + 2)), "the button")
    XCTAssertEqual(
      touched(10, 110), .number(Double(base + 1)), "the guest's screen where it holds nothing")
    XCTAssertEqual(touched(10, 310), .number(Double(base + 4)), "the first row, scrolled by 100")
    XCTAssertEqual(touched(10, 360), .number(Double(base + 5)), "the second row")
    XCTAssertEqual(touched(10, 590), .number(Double(base + 3)), "the list, below its second row")
    XCTAssertEqual(
      touched(10, 850), .number(Double(base + 1)), "below the list, where it cuts its third row off"
    )
    XCTAssertEqual(touched(350, 120), 9, "a native view over the guest's")
    XCTAssertEqual(touched(10, 50), 2, "outside the guest's view")
    // The touch is in the recording once, with its place in the window.
    XCTAssertEqual(events.last?.data["x"], 10)
    XCTAssertEqual(events.last?.data["y"], 50)
  }

  // MARK: The entry on the Objective-C face (specs/platforms/ios.md#for-the-kotlin-multiplatform-sdk)

  func testAGuestJoinsThroughTheFace() throws {
    let face = RecorderFaceImpl()
    var recordings: [[String: Any]?] = []
    var wanted = 0
    let joined = face.join(
      ["label": "compose", "hostRecordsTouches": true], recordingChanged: { recordings.append($0) },
      treeWanted: { wanted += 1 })
    defer { joined.leave() }
    let object = try XCTUnwrap(joined as? NSObject)
    XCTAssertTrue(object.conforms(to: try XCTUnwrap(objc_getProtocol("RRMobileGuestFace"))))
    for name in [
      "idBase", "recording", "setView:", "tree:toolkit:", "change:", "setNativeViews:",
      "plugin:payload:", "leave",
    ] {
      XCTAssertTrue(object.responds(to: NSSelectorFromString(name)), name)
    }
    XCTAssertEqual(joined.idBase % GuestTests.base, 0)
    XCTAssertGreaterThan(joined.idBase, 0)
    XCTAssertNil(joined.recording)
    // Its view is the view of a guest with the traits it joined with.
    let views = stage()
    joined.setView(views.stage)
    let node = try XCTUnwrap(all(try read(views.screen)).first { $0.guestKey != nil })
    XCTAssertEqual(node.guestKey?.traits.label, "compose")
    XCTAssertEqual(node.guestKey?.idBase, joined.idBase)
    XCTAssertFalse(Guests.shared.owns(views.stage))
    // A native view it names is read from the guest's markers.
    let native = UILabel(frame: CGRect(x: 0, y: 0, width: 80, height: 20))
    native.text = "Card number"
    views.stage.addSubview(native)
    // A view with no window is not read: the list alone is checked.
    joined.setNativeViews([
      [
        "id": NSNumber(value: joined.idBase + 7), "view": native, "mask": NSNumber(value: true),
        "ignore": NSNumber(value: false),
      ],
      ["id": NSNumber(value: joined.idBase + 8), "view": native],
      ["id": NSNumber(value: joined.idBase + 9)],
    ])
    let natives = try XCTUnwrap(node.guestKey?.natives)
    XCTAssertEqual(natives.map(\.id), [joined.idBase + 7, joined.idBase + 8])
    XCTAssertEqual(natives.map(\.mask), [true, nil])
    XCTAssertEqual(natives.map(\.ignore), [false, false])
    XCTAssertTrue(natives.allSatisfy { $0.view === native && $0.web == nil })
    // What it hands over while no recording runs is dropped, and nothing fails.
    joined.tree(["id": NSNumber(value: joined.idBase + 1), "type": "view"], toolkit: "compose")
    joined.change(["source": 0, "removes": [], "adds": [], "texts": [], "attributes": []])
    joined.plugin("app/plugin@1", payload: ["n": 1])
    joined.setView(nil)
    XCTAssertNil(all(try read(views.screen)).first { $0.guestKey != nil })
    XCTAssertTrue(recordings.isEmpty)
    XCTAssertEqual(wanted, 0)
  }

  func testTheOptionsAGuestIsHandedThroughTheFaceHaveTextAsKeys() throws {
    var options = RecordOptions()
    options.sampling.touchInteractions = [.focus: false]
    options.maskInputOptions = [.email: false]
    let crossed = FaceValues.objects(Recorder.guestOptions(options))
    let sampling = try XCTUnwrap(crossed["sampling"] as? [String: Any])
    XCTAssertEqual(sampling["touchInteractions"] as? [String: Bool], ["5": false])
    XCTAssertTrue(sampling["touchMove"] is NSNumber)
    XCTAssertEqual(crossed["maskInputOptions"] as? [String: Bool], ["email": false])
    XCTAssertEqual(crossed["maskAllInputs"] as? Bool, true)
  }

  func testAPatternIsHandedToAGuestWithWhatItWasMadeWith() throws {
    var options = RecordOptions()
    options.maskTextPatterns = [
      try NSRegularExpression(
        pattern: "iban", options: [.caseInsensitive, .dotMatchesLineSeparators]),
      try NSRegularExpression(pattern: "[0-9]{4}"),
    ]
    options.blockSelector = [
      .exact("ad"),
      .regex(try NSRegularExpression(pattern: "^promo-", options: .anchorsMatchLines)),
    ]
    let handed = Recorder.guestOptions(options)
    XCTAssertEqual(handed["maskTextPatterns"] as? [String], ["iban", "[0-9]{4}"])
    XCTAssertEqual(handed["maskTextPatternFlags"] as? [String], ["is", ""])
    let selectors = try XCTUnwrap(handed["blockSelector"] as? [Any])
    XCTAssertEqual(selectors[0] as? String, "ad")
    XCTAssertEqual(selectors[1] as? [String: String], ["pattern": "^promo-", "flags": "m"])
  }

  func testARecordingStartedThroughTheFaceForAGuestNamesItsPlatform() {
    var ran = false
    RecorderFaceImpl().starting("kmp", appVersion: "2.0", appBuild: nil) {
      ran = true
      XCTAssertEqual(Guests.shared.next?.platform, "kmp")
      XCTAssertEqual(Guests.shared.next?.appVersion, "2.0")
      XCTAssertNil(Guests.shared.next?.appBuild)
    }
    XCTAssertTrue(ran)
    XCTAssertNil(Guests.shared.next)
  }

  // MARK: Touches, options and the meta event

  func testTheGuestsTouchesAreMeasuredFromTheRootWireframe() {
    let origin = CGPoint(x: 20, y: 100.5)
    let touch: JSONValue = [
      "source": 2, "type": 7, "id": .number(Double(base + 2)), "x": 10, "y": 15.2, "pointerType": 2,
      "pointerId": 0,
    ]
    XCTAssertEqual(Recorder.place(touch, at: origin)["x"], 30)
    XCTAssertEqual(Recorder.place(touch, at: origin)["y"], 115.7)
    // A focus has no place.
    let focus: JSONValue = ["source": 2, "type": 5, "id": .number(Double(base + 4))]
    XCTAssertEqual(Recorder.place(focus, at: origin), focus)
    let moves: JSONValue = [
      "source": 6,
      "positions": [["x": 1, "y": 2, "id": .number(Double(base + 2)), "timeOffset": -20]],
    ]
    XCTAssertEqual(Recorder.place(moves, at: origin)["positions"]?.items?.first?["x"], 21)
    XCTAssertEqual(Recorder.place(moves, at: origin)["positions"]?.items?.first?["timeOffset"], -20)
    // A scroll's x and y are how far the content moved, and stay.
    let scroll: JSONValue = ["source": 3, "id": .number(Double(base + 3)), "x": 0, "y": 64]
    XCTAssertEqual(Recorder.place(scroll, at: origin), scroll)
    XCTAssertEqual(Recorder.place(touch, at: .zero), touch)
  }

  func testTheOptionsThatAreDataAreHandedToAGuest() throws {
    var options = RecordOptions()
    options.maskInputOptions = [.email: false]
    options.blockSelector = ["card", .regex(try NSRegularExpression(pattern: "^secret"))]
    options.sampling.touchMove = nil
    options.sampling.touchInteractions = [.focus: false]
    options.sampling.input = .last
    let data = Recorder.guestOptions(options)
    XCTAssertEqual(data["maskAllInputs"] as? Bool, true)
    XCTAssertEqual(data["maskInputOptions"] as? [String: Bool], ["email": false])
    XCTAssertEqual(data["maskTextKeywords"] as? [String], RecordOptions.builtInKeywords)
    XCTAssertEqual(
      (data["maskTextPatterns"] as? [String])?.count, RecordOptions.builtInPatterns.count)
    let block = try XCTUnwrap(data["blockSelector"] as? [Any])
    XCTAssertEqual(block[0] as? String, "card")
    XCTAssertEqual(block[1] as? [String: String], ["pattern": "^secret", "flags": ""])
    XCTAssertEqual(data["inlineIconSize"] as? Int, 36)
    XCTAssertEqual(data["maxInlineIconLength"] as? Int, 10_000)
    XCTAssertEqual(data["maxDrawingLength"] as? Int, 10_000)
    let sampling = try XCTUnwrap(data["sampling"] as? [String: Any])
    XCTAssertTrue(sampling["touchMove"] is NSNull)
    XCTAssertEqual(sampling["touchInteractions"] as? [Int: Bool], [5: false])
    XCTAssertEqual(sampling["input"] as? String, "last")
    XCTAssertEqual(sampling["mutation"] as? Int, 100)
    // No function is among them.
    XCTAssertNil(data["maskTextFn"])
    XCTAssertNil(data["errorHandler"])
  }

  func testARecordingAGuestsCodeStartedNamesItsPlatform() {
    let started = Guests.Description(platform: "flutter", appVersion: "3.2.1", appBuild: nil)
    let meta = Meta.data(
      screenName: "home", size: CGSize(width: 100, height: 200), window: nil, includePii: false,
      toolkit: "uikit", startedBy: started)
    XCTAssertEqual(meta["rrmobile"]?["platform"], "flutter")
    XCTAssertEqual(meta["rrmobile"]?["os"], "ios")
    XCTAssertEqual(meta["rrmobile"]?["appVersion"], "3.2.1")
    let native = Meta.data(
      screenName: "home", size: CGSize(width: 100, height: 200), window: nil, includePii: false)
    XCTAssertEqual(native["rrmobile"]?["platform"], "ios")
    XCTAssertNil(native["rrmobile"]?["os"])
  }

  func testAGuestGetsARangeOfIDsOfItsOwn() {
    let first = GuestHost.join(listener)
    let second = GuestHost.join(listener)
    XCTAssertEqual(first.idBase % GuestTests.base, 0)
    XCTAssertEqual(second.idBase, first.idBase + GuestTests.base)
    XCTAssertNil(first.recording)
    first.leave()
    second.leave()
    // What a guest hands over while no recording runs, or after it left, is dropped.
    first.tree(screen(), toolkit: "material")
    first.change(mutation())
  }

  // MARK: Native views inside what a guest shows (rules 31 to 36)

  /// A screen of the guest's with a wireframe for a native view, which is empty: the host fills it.
  private func screenWithNative() -> JSONValue {
    node(
      base + 1, "view", ["x": 0, "y": 0, "width": 400, "height": 800],
      [
        node(base + 2, "text", ["text": "Above"]),
        node(base + 3, "view", ["x": 0, "y": 100, "width": 400, "height": 200]),
        node(base + 4, "text", ["text": "Over the native view"]),
      ])
  }

  /// A native view as the host read it: a view with one text.
  private func native(_ text: String, id: Int = 10, scrollY: CGFloat? = nil) -> NativeNode {
    let view = box(id, .view, width: 400, height: 200, [label(id + 1, text)])
    if let scrollY { view.scroll = CGPoint(x: 0, y: scrollY) }
    return NativeNode(anchor: base + 3, node: view)
  }

  private func adds(_ event: Event) -> [JSONValue] { event.data["adds"]?.items ?? [] }

  private func children(_ value: JSONValue?) -> [JSONValue] { value?["children"]?.items ?? [] }

  func testANativeViewThatShowsSomethingIsTheHostsToolkit() {
    let guest = guest()
    // Only the guest's view: the guest's toolkit alone (rule 49).
    XCTAssertTrue(Recorder.showsOnlyGuests(root(guest)))
    // A native view inside it with a text: the host's toolkit comes first.
    XCTAssertFalse(Recorder.showsOnlyGuests(root(guest, natives: [native("Native")])))
    // One that shows nothing changes nothing.
    let empty = NativeNode(anchor: base + 3, node: box(10, .view, width: 400, height: 200))
    XCTAssertTrue(Recorder.showsOnlyGuests(root(guest, natives: [empty])))
  }

  func testANativeViewIsInsideTheGuestsWireframeInASnapshot() throws {
    let pipeline = pipeline()
    let guest = guest()
    pipeline.guestTree(guest, screenWithNative(), toolkit: "material", timestamp: 10)
    pipeline.snapshot(
      root(guest, natives: [native("Native")]), meta: meta(), timestamp: 20, isCheckout: false)
    XCTAssertEqual(events.map(\.type), [4, 2])
    let screen = try XCTUnwrap(children(try shown(events[1])).first)
    // Between the guest's own wireframes, where the guest put it (rule 34).
    XCTAssertEqual(children(screen).map { $0["id"]?.integer }, [base + 2, base + 3, base + 4])
    let inside = children(children(screen)[1])
    XCTAssertEqual(inside.map { $0["id"]?.integer }, [10])
    XCTAssertEqual(children(inside[0]).first?["text"], "Native")
    // The same reading again says nothing.
    pipeline.update(root(guest, natives: [native("Native")]), timestamp: 30)
    XCTAssertEqual(events.count, 2)
  }

  func testANativeViewThatIsNamedLaterIsAddedAndWhatChangesInsideItIsAUIChange() throws {
    let pipeline = pipeline()
    let guest = guest()
    pipeline.guestTree(guest, screenWithNative(), toolkit: "material", timestamp: 10)
    pipeline.snapshot(root(guest), meta: meta(), timestamp: 20, isCheckout: false)
    pipeline.update(root(guest, natives: [native("Native")]), timestamp: 30)
    XCTAssertEqual(events.count, 3)
    let added = adds(events[2])
    XCTAssertEqual(added.count, 1)
    XCTAssertEqual(added.first?["parentId"]?.integer, base + 3)
    XCTAssertEqual(added.first?["nextId"], .null)
    XCTAssertEqual(added.first?["node"]?["id"], 10)
    // A text inside it changes: the host's IDs, in the host's own event.
    pipeline.update(root(guest, natives: [native("Changed")]), timestamp: 40)
    XCTAssertEqual(events[3].data["texts"], [["id": 11, "value": "Changed"]])
    // It scrolls.
    pipeline.update(root(guest, natives: [native("Changed", scrollY: 0)]), timestamp: 50)
    pipeline.update(root(guest, natives: [native("Changed", scrollY: 40)]), timestamp: 60)
    let scroll = try XCTUnwrap(events.last).data
    XCTAssertEqual(scroll["source"], 3)
    XCTAssertEqual(scroll["id"], 10)
    // A checkout holds the native view as it is now, from the copy.
    pipeline.snapshot(
      root(guest, natives: [native("Changed", scrollY: 40)]), meta: meta(), timestamp: 70,
      isCheckout: true)
    let screen = try XCTUnwrap(children(try shown(try XCTUnwrap(events.last))).first)
    let view = try XCTUnwrap(children(children(screen)[1]).first)
    XCTAssertEqual(children(view).first?["text"], "Changed")
    XCTAssertEqual(view["scrollY"], 40)
    // No longer named: it is taken out.
    let before = events.count
    pipeline.update(root(guest), timestamp: 80)
    XCTAssertEqual(events.count, before + 1)
    XCTAssertEqual(
      events.last?.data["removes"], [["parentId": .number(Double(base + 3)), "id": 10]])
    XCTAssertTrue(wanted.isEmpty)
  }

  func testAnIgnoredInputInANativeViewStaysAsItWas() throws {
    func slider(_ level: Double, inside: Bool) -> NativeNode {
      let slider = box(
        10, .slider, width: 100, height: 20,
        [Node(id: 11, type: .view, frame: CGRect(x: level * 80, y: 0, width: 20, height: 20))])
      slider.number = level
      slider.ignored = true
      return NativeNode(
        anchor: base + 3, node: inside ? box(12, .view, width: 400, height: 200, [slider]) : slider)
    }
    // The native view itself, as a platform view is, and one inside it.
    for inside in [false, true] {
      let pipeline = pipeline()
      events = []
      let guest = guest()
      pipeline.guestTree(guest, screenWithNative(), toolkit: "material", timestamp: 10)
      pipeline.snapshot(
        root(guest, natives: [slider(0.1, inside: inside)]), meta: meta(), timestamp: 20,
        isCheckout: false)
      pipeline.update(root(guest, natives: [slider(0.9, inside: inside)]), timestamp: 30)
      pipeline.tick(timestamp: 9000)
      XCTAssertEqual(events.map(\.type), [4, 2])
      // The next full snapshot holds it as it is now.
      pipeline.snapshot(
        root(guest, natives: [slider(0.9, inside: inside)]), meta: meta(), timestamp: 9100,
        isCheckout: true)
      XCTAssertTrue(try XCTUnwrap(events.last).data.json().contains(#""x":72"#))
    }
  }

  func testANativeViewFollowsTheWireframeTheGuestTakesOutAndPutsBack() throws {
    let pipeline = pipeline()
    let guest = guest()
    pipeline.guestTree(guest, screenWithNative(), toolkit: "material", timestamp: 10)
    pipeline.snapshot(
      root(guest, natives: [native("Native")]), meta: meta(), timestamp: 20, isCheckout: false)
    // The guest takes the wireframe out: the native view inside it goes with it, and nothing more is said.
    pipeline.guestChange(
      guest,
      mutation(removes: [["parentId": .number(Double(base + 1)), "id": .number(Double(base + 3))]]),
      timestamp: 30)
    XCTAssertEqual(events.count, 3)
    // A reading in between finds the native view still, with no wireframe to put it in.
    pipeline.update(root(guest, natives: [native("Native")]), timestamp: 35)
    XCTAssertEqual(events.count, 3)
    // The guest puts it back, empty: the host adds the native view again.
    let back = mutation(adds: [
      [
        "parentId": .number(Double(base + 1)), "nextId": .number(Double(base + 4)),
        "node": node(base + 3, "view", ["width": 400, "height": 200]),
      ]
    ])
    pipeline.guestChange(guest, back, timestamp: 40)
    XCTAssertEqual(events.count, 5)
    XCTAssertEqual(events[3].data, back)
    let added = adds(events[4])
    XCTAssertEqual(added.count, 1)
    XCTAssertEqual(added.first?["parentId"]?.integer, base + 3)
    XCTAssertEqual(added.first?["node"]?["id"], 10)
    // A change of the guest's that does not touch it says nothing about the native view.
    pipeline.guestChange(
      guest, mutation(texts: [["id": .number(Double(base + 2)), "value": "Still above"]]),
      timestamp: 50)
    XCTAssertEqual(events.count, 6)
    XCTAssertTrue(wanted.isEmpty)
  }

  func testAWholeNewSubtreeOfTheGuestsHoldsItsNativeViews() throws {
    let pipeline = pipeline()
    let guest = guest()
    pipeline.guestTree(guest, screenWithNative(), toolkit: "material", timestamp: 10)
    pipeline.snapshot(
      root(guest, natives: [native("Native")]), meta: meta(), timestamp: 20, isCheckout: false)
    pipeline.guestTree(guest, screenWithNative(), toolkit: "material", timestamp: 30)
    let added = adds(events[2])
    XCTAssertEqual(added.count, 1)
    let screen = added.first?["node"]
    XCTAssertEqual(children(children(children(screen)[1]).first).first?["text"], "Native")
    // And nothing is added a second time by the next reading.
    pipeline.update(root(guest, natives: [native("Native")]), timestamp: 40)
    XCTAssertEqual(events.count, 3)
  }

  func testANativeViewWithNoWireframeOfTheGuestsIsNotRecorded() {
    let pipeline = pipeline()
    let guest = guest()
    pipeline.guestTree(guest, node(base + 20, "view"), toolkit: "material", timestamp: 10)
    pipeline.snapshot(
      root(guest, natives: [native("Native")]), meta: meta(), timestamp: 20, isCheckout: false)
    XCTAssertFalse(events[1].data.json().contains("Native"))
    pipeline.update(root(guest, natives: [native("Other")]), timestamp: 30)
    XCTAssertEqual(events.count, 2)
    XCTAssertTrue(wanted.isEmpty)
  }

  func testTheHostReadsANativeViewTheGuestNamesFromItsMarkers() throws {
    let views = stage()
    let platform = UIView(frame: CGRect(x: 0, y: 10, width: 120, height: 40))
    let text = UILabel(frame: CGRect(x: 4, y: 4, width: 100, height: 20))
    text.text = "Inside the native view"
    platform.addSubview(text)
    views.stage.addSubview(platform)
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 400))
    window.addSubview(views.screen)
    let guest = joined(views.stage)
    guest.setNativeViews([GuestNativeView(id: base + 3, view: platform, mask: true)])
    let root = try read(views.screen)
    let flutter = try XCTUnwrap(all(root).first { $0.guestKey != nil })
    // Not among the children of the guest's view: it goes into the guest's subtree.
    XCTAssertTrue(flutter.children.isEmpty)
    let natives = try XCTUnwrap(flutter.natives)
    XCTAssertEqual(natives.map(\.anchor), [base + 3])
    // At the start of the guest's wireframe, which has its box.
    XCTAssertEqual(natives[0].node.frame, CGRect(x: 0, y: 0, width: 120, height: 40))
    let inside = try XCTUnwrap(all(natives[0].node).first { $0.type == .text })
    // The guest's mask marker holds around it (rule 35).
    XCTAssertEqual(inside.maskDecision, true)
    // A view that is in no window is not read.
    guest.setNativeViews([GuestNativeView(id: base + 3, view: UIView(frame: platform.frame))])
    XCTAssertNil(try XCTUnwrap(all(try read(views.screen)).first { $0.guestKey != nil }).natives)
  }

  func testTheWebViewInsideANativeViewHasTheGuestsID() throws {
    let views = stage()
    let holder = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 80))
    let webView = WKWebView(frame: holder.bounds)
    holder.addSubview(webView)
    views.stage.addSubview(holder)
    let guest = joined(views.stage)
    let options = WebViewOptions(allowedOrigins: ["https://shop.example.com"])
    guest.setNativeViews([GuestNativeView(id: base + 7, view: holder, web: options)])
    XCTAssertTrue(WebViewRegistry.shared.isRecorded(webView))
    XCTAssertEqual(Guests.shared.webId(webView), base + 7)
    // The same again changes nothing; a list without it puts its pages aside (rule 43).
    guest.setNativeViews([GuestNativeView(id: base + 7, view: holder, web: options)])
    XCTAssertTrue(WebViewRegistry.shared.isRecorded(webView))
    guest.setNativeViews([])
    XCTAssertFalse(WebViewRegistry.shared.isRecorded(webView))
    XCTAssertNil(Guests.shared.webId(webView))
    let entry = try XCTUnwrap(WebViewRegistry.shared.entry(for: webView))
    // Named again, it is the same recording, so the page it shows needs no new load.
    guest.setNativeViews([GuestNativeView(id: base + 7, view: holder, web: options)])
    XCTAssertTrue(WebViewRegistry.shared.isRecorded(webView))
    XCTAssertTrue(WebViewRegistry.shared.entry(for: webView) === entry)
    XCTAssertEqual(Guests.shared.webId(webView), base + 7)
    // With other options, or with no marker around it, that recording is over.
    let others = WebViewOptions(allowedOrigins: ["https://other.example.com"])
    guest.setNativeViews([GuestNativeView(id: base + 7, view: holder, web: others)])
    XCTAssertFalse(WebViewRegistry.shared.entry(for: webView) === entry)
    guest.setNativeViews([GuestNativeView(id: base + 7, view: holder)])
    XCTAssertNil(WebViewRegistry.shared.entry(for: webView))
    // Also when it was put aside in between.
    guest.setNativeViews([GuestNativeView(id: base + 7, view: holder, web: options)])
    guest.setNativeViews([])
    XCTAssertNotNil(WebViewRegistry.shared.entry(for: webView))
    guest.setNativeViews([GuestNativeView(id: base + 7, view: holder)])
    XCTAssertNil(WebViewRegistry.shared.entry(for: webView))
    // A guest that leaves stops it too.
    guest.setNativeViews([GuestNativeView(id: base + 7, view: holder, web: options)])
    XCTAssertTrue(WebViewRegistry.shared.isRecorded(webView))
    guest.leave()
    XCTAssertFalse(WebViewRegistry.shared.isRecorded(webView))
  }

  func testAWebViewTheGuestPreparesStaysRecordedWhenItIsNamed() throws {
    let views = stage()
    let holder = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 80))
    views.stage.addSubview(holder)
    let guest = joined(views.stage)
    let options = WebViewOptions(allowedOrigins: ["https://shop.example.com"])
    // No web view inside yet: the guest asks again.
    XCTAssertFalse(guest.prepareWebView(in: holder, options: options))
    let webView = WKWebView(frame: holder.bounds)
    holder.addSubview(webView)
    // Recorded before the guest names it, with no wireframe yet: what its page sends waits (rule 52).
    XCTAssertTrue(guest.prepareWebView(in: holder, options: options))
    XCTAssertTrue(WebViewRegistry.shared.isRecorded(webView))
    XCTAssertNil(Guests.shared.webId(webView))
    XCTAssertTrue(Guests.shared.holds(webView))
    // Named with the same options: the same recording of its pages goes on, now with the guest's ID.
    guest.setNativeViews([GuestNativeView(id: base + 7, view: holder, web: options)])
    XCTAssertTrue(WebViewRegistry.shared.isRecorded(webView))
    XCTAssertEqual(Guests.shared.webId(webView), base + 7)
    XCTAssertFalse(Guests.shared.holds(webView))
    XCTAssertTrue(guest.prepareWebView(in: holder, options: options))
    XCTAssertFalse(Guests.shared.holds(webView))
    guest.setNativeViews([])
    XCTAssertFalse(WebViewRegistry.shared.isRecorded(webView))
    // Prepared and then forgotten, or left with: no longer recorded.
    XCTAssertTrue(guest.prepareWebView(in: holder, options: options))
    guest.forgetWebView(in: holder)
    XCTAssertFalse(WebViewRegistry.shared.isRecorded(webView))
    XCTAssertFalse(Guests.shared.holds(webView))
    XCTAssertTrue(guest.prepareWebView(in: holder, options: options))
    guest.leave()
    XCTAssertFalse(WebViewRegistry.shared.isRecorded(webView))
  }
}
