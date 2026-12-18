import XCTest
@testable import RRMobileRecorder

/// Reads a UI change the way specs/format/events.md#ui-change tells a reader to, on plain JSON.
enum Reader {
    typealias Wireframe = [String: Any]

    static func tree(_ node: Node) -> Wireframe {
        // swiftlint:disable:next force_try force_cast
        try! JSONSerialization.jsonObject(with: Data(node.json.json().utf8)) as! Wireframe
    }

    static func object(_ value: JSONValue) -> Any {
        // swiftlint:disable:next force_try
        try! JSONSerialization.jsonObject(with: Data(value.json().utf8), options: [.fragmentsAllowed])
    }

    /// Applies removes, adds, texts and attributes, in that order, then the input and scroll events.
    static func apply(_ changes: Changes, to old: Wireframe) throws -> Wireframe {
        var root = old
        for remove in changes.removes {
            let remove = object(remove) as? [String: Any] ?? [:]
            let id = try XCTUnwrap(remove["id"] as? Int)
            let parent = try XCTUnwrap(remove["parentId"] as? Int)
            var found = false
            root = edit(root, id: parent) { wireframe in
                var children = wireframe["children"] as? [Wireframe] ?? []
                found = children.contains { $0["id"] as? Int == id }
                children.removeAll { $0["id"] as? Int == id }
                wireframe["children"] = children.isEmpty ? nil : children
            }
            XCTAssertTrue(found, "remove of \(id): not a child of \(parent)")
        }
        for add in changes.adds {
            let add = object(add) as? [String: Any] ?? [:]
            let parent = try XCTUnwrap(add["parentId"] as? Int)
            let node = try XCTUnwrap(add["node"] as? Wireframe)
            var placed = false
            root = edit(root, id: parent) { wireframe in
                var children = wireframe["children"] as? [Wireframe] ?? []
                if let next = add["nextId"] as? Int {
                    guard let at = children.firstIndex(where: { $0["id"] as? Int == next }) else { return }
                    children.insert(node, at: at)
                } else {
                    children.append(node)
                }
                wireframe["children"] = children
                placed = true
            }
            XCTAssertTrue(placed, "add of \(node["id"] ?? "?"): parent \(parent) or its next sibling is not there")
        }
        for text in changes.texts {
            let text = object(text) as? [String: Any] ?? [:]
            root = edit(root, id: try XCTUnwrap(text["id"] as? Int)) { $0["text"] = text["value"] }
        }
        for change in changes.attributes {
            let change = object(change) as? [String: Any] ?? [:]
            let attributes = try XCTUnwrap(change["attributes"] as? [String: Any])
            root = edit(root, id: try XCTUnwrap(change["id"] as? Int)) { wireframe in
                for (key, value) in attributes {
                    if key == "style", let style = value as? [String: Any] {
                        var merged = wireframe["style"] as? [String: Any] ?? [:]
                        for (name, part) in style { merged[name] = part is NSNull ? nil : part }
                        wireframe["style"] = merged.isEmpty ? nil : merged
                    } else {
                        wireframe[key] = value is NSNull ? nil : value
                    }
                }
            }
        }
        for input in changes.inputs {
            root = edit(root, id: input.id) { wireframe in
                if input.isSlider {
                    wireframe["value"] = Double(input.text)
                } else if input.isText {
                    wireframe["value"] = input.text
                } else {
                    wireframe["checked"] = input.isChecked
                }
            }
        }
        for scroll in changes.scrolls {
            root = edit(root, id: scroll.id) { wireframe in
                wireframe["scrollX"] = scroll.x
                wireframe["scrollY"] = scroll.y
            }
        }
        return root
    }

    private static func edit(_ wireframe: Wireframe, id: Int, _ change: (inout Wireframe) -> Void) -> Wireframe {
        var wireframe = wireframe
        if wireframe["id"] as? Int == id {
            change(&wireframe)
        } else if let children = wireframe["children"] as? [Wireframe] {
            wireframe["children"] = children.map { edit($0, id: id, change) }
        }
        return wireframe
    }
}

func box(_ id: Int, _ type: NodeType = .view, x: CGFloat = 0, y: CGFloat = 0, width: CGFloat = 100, height: CGFloat = 20, _ children: [Node] = []) -> Node {
    let node = Node(id: id, type: type, frame: CGRect(x: x, y: y, width: width, height: height))
    node.children = children
    return node
}

func box(_ id: Int, _ children: [Node]) -> Node {
    box(id, .view, children)
}

func label(_ id: Int, _ text: String, y: CGFloat = 0) -> Node {
    let node = box(id, .text, y: y)
    node.text = text
    return node
}

final class DifferTests: XCTestCase {
    private func check(_ old: Node, _ new: Node, file: StaticString = #filePath, line: UInt = #line) throws -> Changes {
        let changes = Differ.diff(old: old, new: new)
        let result = try Reader.apply(changes, to: Reader.tree(old))
        if result as NSDictionary != Reader.tree(new) as NSDictionary {
            XCTFail("old \(old.json.json())\nnew \(new.json.json())\nchange \(changes.mutation.json())\nscrolls \(changes.scrolls)", file: file, line: line)
        }
        return changes
    }

    func testTwoEqualTreesGiveNoChange() throws {
        let changes = try check(box(1, .root, [label(2, "a"), box(3, [label(4, "b")])]), box(1, .root, [label(2, "a"), box(3, [label(4, "b")])]))
        XCTAssertFalse(changes.hasMutation)
        XCTAssertTrue(changes.inputs.isEmpty && changes.scrolls.isEmpty && changes.focused.isEmpty && changes.blurred.isEmpty)
        XCTAssertEqual(changes.ids, [1, 2, 3, 4])
        XCTAssertEqual(changes.mutation.json(), #"{"adds":[],"attributes":[],"removes":[],"source":0,"texts":[]}"#)
    }

    func testAWireframeThatCameIsAddedWithEverythingInsideIt() throws {
        let changes = try check(box(1, .root, [label(2, "a")]), box(1, .root, [label(2, "a"), box(3, [label(4, "b"), label(5, "c")])]))
        XCTAssertEqual(changes.adds.count, 1)
        XCTAssertEqual(changes.removes.count, 0)
        let add = try XCTUnwrap(Reader.object(changes.adds[0]) as? [String: Any])
        XCTAssertEqual(add["parentId"] as? Int, 1)
        XCTAssertTrue(add["nextId"] is NSNull)
        XCTAssertEqual(((add["node"] as? [String: Any])?["children"] as? [Any])?.count, 2)
    }

    func testAnAddNamesTheSiblingDrawnDirectlyAboveIt() throws {
        let changes = try check(box(1, .root, [label(2, "a"), label(5, "d")]), box(1, .root, [label(2, "a"), label(3, "b"), label(4, "c"), label(5, "d")]))
        let adds = changes.adds.compactMap { Reader.object($0) as? [String: Any] }
        // The later sibling comes first, so the one before it can name it.
        XCTAssertEqual(adds.map { ($0["node"] as? [String: Any])?["id"] as? Int }, [4, 3])
        XCTAssertEqual(adds.map { $0["nextId"] as? Int }, [5, 4])
    }

    func testAWireframeThatLeftIsRemovedOnceWithItsParent() throws {
        let changes = try check(box(1, .root, [box(2, [label(3, "a"), label(4, "b")]), label(5, "c")]), box(1, .root, [label(5, "c")]))
        XCTAssertEqual(changes.removes.map { $0.json() }, [#"{"id":2,"parentId":1}"#])
        XCTAssertTrue(changes.adds.isEmpty)
    }

    func testAMoveToAnotherParentIsARemoveAndAnAddWithTheSameID() throws {
        let changes = try check(box(1, .root, [box(2, [label(4, "a")]), box(3)]), box(1, .root, [box(2), box(3, [label(4, "a")])]))
        XCTAssertEqual(changes.removes.map { $0.json() }, [#"{"id":4,"parentId":2}"#])
        XCTAssertEqual(changes.adds.count, 1)
    }

    func testANewTypeIsARemoveAndAnAdd() throws {
        let changes = try check(box(1, .root, [box(2, .view)]), box(1, .root, [box(2, .placeholder)]))
        XCTAssertEqual(changes.removes.count, 1)
        XCTAssertEqual(changes.adds.count, 1)
        XCTAssertTrue(changes.attributes.isEmpty)
    }

    func testOneRowThatMovedIsTheOnlyOneAddedAgain() throws {
        let old = box(1, .root, (2...7).map { label($0, "row \($0)") })
        let new = box(1, .root, [3, 4, 5, 6, 2, 7].map { label($0, "row \($0)") })
        let changes = try check(old, new)
        XCTAssertEqual(changes.removes.map { $0.json() }, [#"{"id":2,"parentId":1}"#])
        XCTAssertEqual(changes.adds.count, 1)
    }

    func testANewTextGoesIntoTextsAndItsLayoutIntoAttributes() throws {
        let old = label(2, "one line")
        let new = label(2, "two lines, the second one here")
        new.lineBreaks = [11]
        new.frame.size.height = 40
        let changes = try check(box(1, .root, [old]), box(1, .root, [new]))
        XCTAssertEqual(changes.texts.map { $0.json() }, [#"{"id":2,"value":"two lines, the second one here"}"#])
        XCTAssertEqual(changes.attributes.map { $0.json() }, [#"{"attributes":{"height":40,"lineBreaks":[11]},"id":2}"#])
    }

    func testAPropertyThatWentAwayIsSetToNull() throws {
        let old = label(2, "two lines")
        old.lineBreaks = [4]
        old.identifier = "title"
        let changes = try check(box(1, .root, [old]), box(1, .root, [label(2, "two lines")]))
        XCTAssertEqual(changes.attributes.map { $0.json() }, [#"{"attributes":{"identifier":null,"lineBreaks":null},"id":2}"#])
        XCTAssertTrue(changes.texts.isEmpty)
    }

    func testATextThatGoesBackToOneLineGetsAnEmptyListOfLineBreaks() throws {
        let old = label(2, "two lines")
        old.lineBreaks = [4]
        let new = label(2, "two lines")
        new.lineBreaks = []
        let changes = try check(box(1, .root, [old]), box(1, .root, [new]))
        XCTAssertEqual(changes.attributes.map { $0.json() }, [#"{"attributes":{"lineBreaks":[]},"id":2}"#])
    }

    func testStyleIsSentOneKeyAtATime() throws {
        let old = box(2)
        old.style.backgroundColor = "#ffffff"
        old.style.opacity = 0.5
        old.style.borderWidth = 4
        let new = box(2)
        new.style.backgroundColor = "#000000"
        new.style.borderWidth = 4
        let changes = try check(box(1, .root, [old]), box(1, .root, [new]))
        XCTAssertEqual(changes.attributes.map { $0.json() }, [##"{"attributes":{"style":{"backgroundColor":"#000000","opacity":null}},"id":2}"##])
    }

    func testAStyleThatWentAwayWhollyClearsEachKey() throws {
        let old = box(2)
        old.style.backgroundColor = "#ffffff"
        let changes = try check(box(1, .root, [old]), box(1, .root, [box(2)]))
        XCTAssertEqual(changes.attributes.map { $0.json() }, [#"{"attributes":{"style":{"backgroundColor":null}},"id":2}"#])
    }

    func testAnInputValueIsAnInputChangeNotAUIChange() throws {
        let old = box(2, .input)
        old.value = "a"
        let new = box(2, .input)
        new.value = "ab"
        let changes = try check(box(1, .root, [old]), box(1, .root, [new]))
        XCTAssertFalse(changes.hasMutation)
        XCTAssertEqual(changes.inputs, [InputChange(id: 2, text: "ab", isChecked: false, isText: true, isSlider: false)])
    }

    func testASwitchAndASliderAreInputChanges() throws {
        let oldSwitch = box(2, .switchControl)
        oldSwitch.checked = false
        let newSwitch = box(2, .switchControl)
        newSwitch.checked = true
        let oldSlider = box(3, .slider)
        oldSlider.number = 0.25
        let newSlider = box(3, .slider)
        newSlider.number = 0.5
        let changes = try check(box(1, .root, [oldSwitch, oldSlider]), box(1, .root, [newSwitch, newSlider]))
        XCTAssertFalse(changes.hasMutation)
        XCTAssertEqual(Set(changes.inputs.map(\.id)), [2, 3])
        XCTAssertEqual(changes.inputs.first { $0.id == 2 }, InputChange(id: 2, text: "", isChecked: true, isText: false, isSlider: false))
        XCTAssertEqual(changes.inputs.first { $0.id == 3 }, InputChange(id: 3, text: "0.5", isChecked: false, isText: false, isSlider: true))
    }

    func testAScrollPositionIsAScrollChange() throws {
        let old = box(2)
        old.scroll = CGPoint(x: 0, y: 10)
        let new = box(2)
        new.scroll = CGPoint(x: 0, y: 250.26)
        let changes = try check(box(1, .root, [old]), box(1, .root, [new]))
        XCTAssertFalse(changes.hasMutation)
        XCTAssertEqual(changes.scrolls, [ScrollChange(id: 2, x: 0, y: 250.3)])
    }

    func testFocusThatMovedIsABlurAndAFocus() {
        let first = box(2, .input)
        first.focused = true
        let second = box(3, .input)
        second.focused = true
        let changes = Differ.diff(old: box(1, .root, [first, box(3, .input)]), new: box(1, .root, [box(2, .input), second]))
        XCTAssertEqual(changes.blurred, [2])
        XCTAssertEqual(changes.focused, [3])
        XCTAssertFalse(changes.hasMutation)
    }

    /// Many made-up trees, each changed at random: what the differ says always turns the old tree into the new one.
    func testAnyChangeIsReadBackAsTheNewTree() throws {
        var generator = SystemRandomNumberGenerator()
        for _ in 0..<300 {
            var nextID = 2
            var pool: [Int] = []
            func grow(_ depth: Int, from ids: inout [Int], using generator: inout SystemRandomNumberGenerator) -> [Node] {
                guard depth < 4 else { return [] }
                return (0..<Int.random(in: 0...3, using: &generator)).map { _ in
                    // An ID from the old tree, when there is one left, so that wireframes stay, move and change.
                    let id: Int
                    if !ids.isEmpty, Bool.random(using: &generator) {
                        id = ids.remove(at: Int.random(in: 0..<ids.count, using: &generator))
                    } else {
                        id = nextID
                        nextID += 1
                    }
                    let node = box(id, Bool.random(using: &generator) ? .view : .text, x: CGFloat(Int.random(in: 0...3, using: &generator)))
                    if node.type == .text { node.text = ["a", "b", "c"].randomElement(using: &generator) }
                    if Int.random(in: 0...3, using: &generator) == 0 { node.style.opacity = [0.25, 0.5].randomElement(using: &generator) }
                    if Int.random(in: 0...5, using: &generator) == 0 { node.scroll = CGPoint(x: 0, y: Int.random(in: 0...2, using: &generator)) }
                    if node.type == .view { node.children = grow(depth + 1, from: &ids, using: &generator) }
                    return node
                }
            }
            var none: [Int] = []
            let old = box(1, .root, grow(0, from: &none, using: &generator))
            func collect(_ node: Node) { pool.append(node.id); node.children.forEach(collect) }
            old.children.forEach(collect)
            let new = box(1, .root, grow(0, from: &pool, using: &generator))
            _ = try check(old, new)
        }
    }
}

final class HitTestTests: XCTestCase {
    func testTheTopmostWireframeUnderThePointIsFound() {
        let root = box(1, .root, width: 200, height: 400, [
            box(2, x: 0, y: 0, width: 200, height: 400, [box(3, x: 10, y: 10, width: 50, height: 50)]),
            box(4, x: 20, y: 20, width: 20, height: 20),
        ])
        XCTAssertEqual(HitTest.id(at: CGPoint(x: 25, y: 25), in: root), 4)
        XCTAssertEqual(HitTest.id(at: CGPoint(x: 15, y: 15), in: root), 3)
        XCTAssertEqual(HitTest.id(at: CGPoint(x: 150, y: 300), in: root), 2)
    }

    func testAPointOnNothingIsTheRoot() {
        let root = box(1, .root, width: 200, height: 400, [box(2, x: 10, y: 10, width: 20, height: 20)])
        XCTAssertEqual(HitTest.id(at: CGPoint(x: 100, y: 100), in: root), 1)
        XCTAssertEqual(HitTest.id(at: CGPoint(x: 900, y: 900), in: root), 1)
    }

    func testAScrolledViewIsLookedUpInItsContent() {
        let scroller = box(2, x: 0, y: 100, width: 200, height: 200, [
            box(3, x: 0, y: 0, width: 200, height: 100),
            box(4, x: 0, y: 500, width: 200, height: 100),
        ])
        scroller.scroll = CGPoint(x: 0, y: 450)
        let root = box(1, .root, width: 200, height: 400, [scroller])
        XCTAssertEqual(HitTest.id(at: CGPoint(x: 50, y: 160), in: root), 4)
        // The row that scrolled out is above the scrolling view, where it cannot be touched.
        XCTAssertEqual(HitTest.id(at: CGPoint(x: 50, y: 20), in: root), 1)
    }

    func testAChildOutsideAViewThatDoesNotClipCanBeTouched() {
        let parent = box(2, x: 0, y: 0, width: 50, height: 50, [box(3, x: 60, y: 0, width: 20, height: 20)])
        let root = box(1, .root, width: 200, height: 400, [parent])
        XCTAssertEqual(HitTest.id(at: CGPoint(x: 65, y: 5), in: root), 3)
        parent.style.clip = true
        XCTAssertEqual(HitTest.id(at: CGPoint(x: 65, y: 5), in: root), 1)
    }
}
