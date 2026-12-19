import SwiftUI
import UIKit
import XCTest
@testable import RRMobileRecorder

/// The markers and the identifier on SwiftUI views (specs/platforms/ios.md#markers).
@MainActor
final class MarkerTests: XCTestCase {
    private var windows: [UIWindow] = []

    override func tearDown() {
        windows.forEach { $0.isHidden = true }
        windows = []
        super.tearDown()
    }

    /// Puts a SwiftUI view on a window and reads it once SwiftUI has drawn the text "ready".
    private func read<Screen: View>(_ screen: Screen, _ change: (inout RecordOptions) -> Void = { _ in }) throws -> Node {
        let host = UIHostingController(rootView: VStack(alignment: .leading, spacing: 8) {
            Text("ready")
            screen
        })
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = host
        window.isHidden = false
        window.layoutIfNeeded()
        windows.append(window)
        var options = RecordOptions()
        change(&options)
        let reader = TreeReader(options: options, ids: IDStore(), pictures: Pictures())
        var root: Node?
        for _ in 0..<40 {
            RunLoop.main.run(until: Date().addingTimeInterval(0.05))
            root = try reader.view(window, at: .zero, context: .init(), collapse: false)
            if let root, texts(in: root).contains("ready") { break }
        }
        let read = try XCTUnwrap(root)
        try XCTSkipUnless(texts(in: read).contains("ready"), "SwiftUI draws nothing in a test with no app around it")
        return read
    }

    private func all(in node: Node) -> [Node] {
        [node] + node.children.flatMap(all)
    }

    private func texts(in node: Node) -> [String] {
        all(in: node).compactMap(\.text)
    }

    private func text(_ text: String, in root: Node) throws -> Node {
        try XCTUnwrap(all(in: root).first { $0.text == text }, "no text \(text)")
    }

    /// Where a wireframe is in the window.
    private func place(of target: Node, in node: Node, from origin: CGPoint = .zero) -> CGRect? {
        let here = CGPoint(x: origin.x + node.frame.minX, y: origin.y + node.frame.minY)
        if node === target { return CGRect(origin: here, size: node.frame.size) }
        for child in node.children {
            if let found = place(of: target, in: child, from: here) { return found }
        }
        return nil
    }

    func testABlockedViewIsAPlaceholderAndNothingInItIsRead() throws {
        let root = try read(VStack(alignment: .leading, spacing: 8) {
            Text("Before")
            VStack(alignment: .leading) {
                Text("Secret plan")
                Text("More of it")
            }
            .padding(8)
            .background(Color(red: 1, green: 1, blue: 0))
            .rrBlock()
            Text("After")
        })
        XCTAssertEqual(texts(in: root), ["ready", "Before", "After"])
        XCTAssertFalse(all(in: root).contains { $0.style.backgroundColor == "#ffff00" })
        let blocked = all(in: root).filter { $0.type == .placeholder }
        XCTAssertEqual(blocked.count, 1)
        XCTAssertEqual(blocked.first?.label, "blocked")
        XCTAssertTrue(blocked.first?.children.isEmpty ?? false)

        // The placeholder has the box of the blocked view: between the texts around it.
        let box = try XCTUnwrap(place(of: blocked[0], in: root))
        let before = try XCTUnwrap(place(of: text("Before", in: root), in: root))
        let after = try XCTUnwrap(place(of: text("After", in: root), in: root))
        XCTAssertGreaterThan(box.height, 40)
        XCTAssertGreaterThanOrEqual(box.minY, before.maxY)
        XCTAssertLessThanOrEqual(box.maxY, after.minY)
    }

    func testAMarkerDrawsNothingAndMovesNothing() throws {
        let plain = try read(VStack(alignment: .leading, spacing: 8) {
            Text("One")
            Text("Two")
        })
        let marked = try read(VStack(alignment: .leading, spacing: 8) {
            Text("One").rrMask()
            Text("Two").rrUnmask().rrIgnore()
        })
        for name in ["One", "Two"] {
            XCTAssertEqual(place(of: try text(name, in: marked), in: marked), place(of: try text(name, in: plain), in: plain), name)
        }
        XCTAssertEqual(all(in: marked).count, all(in: plain).count)
    }

    func testMaskAndUnmaskReachEverythingInsideAndTheNearestOneDecides() throws {
        let root = try read(VStack(alignment: .leading, spacing: 8) {
            Text("Plain")
            Text("Masked alone").rrMask()
            VStack(alignment: .leading) {
                Text("Masked inside")
                Text("Shown inside").rrUnmask()
            }
            .rrMask()
            VStack(alignment: .leading) {
                Text("Shown by the box")
                Text("Hidden in the box").rrMask()
            }
            .opacity(0.9)
            .rrUnmask()
            Text("Plain again")
        })
        XCTAssertNil(try text("Plain", in: root).maskDecision)
        XCTAssertEqual(try text("Masked alone", in: root).maskDecision, true)
        XCTAssertEqual(try text("Masked inside", in: root).maskDecision, true)
        XCTAssertEqual(try text("Shown inside", in: root).maskDecision, false)
        XCTAssertEqual(try text("Shown by the box", in: root).maskDecision, false)
        XCTAssertEqual(try text("Hidden in the box", in: root).maskDecision, true)
        XCTAssertNil(try text("Plain again", in: root).maskDecision)

        Privacy(options: RecordOptions()).apply(to: root)
        XCTAssertTrue(texts(in: root).contains("Shown inside"))
        XCTAssertFalse(texts(in: root).contains("Masked inside"))
        XCTAssertFalse(texts(in: root).contains("Hidden in the box"))
    }

    func testAnUnmaskMarkerOnTheViewItselfWinsOverASelectorAndOverSwiftUIsMark() throws {
        let root = try read(VStack(alignment: .leading, spacing: 8) {
            Text("Sensitive and unmasked").privacySensitive().rrUnmask()
            Text("Unmasked then sensitive").rrUnmask().privacySensitive()
            VStack(alignment: .leading) {
                Text("Sensitive inside")
                    .privacySensitive()
                Text("Beside it")
            }
            .rrUnmask()
            Text("Named and unmasked").rrIdentifier("note_one").rrUnmask()
            Text("Named, ignored and unmasked").rrIdentifier("note_two").rrIgnore().rrUnmask()
            VStack(alignment: .leading) {
                Text("Named inside").rrIdentifier("note_three")
                Text("Its neighbor")
            }
            .rrUnmask()
            Text("Named only").rrIdentifier("note_four")
        }) {
            $0.maskTextSelector = [.regex(try! NSRegularExpression(pattern: "^note_"))]
        }
        XCTAssertEqual(try text("Sensitive and unmasked", in: root).maskDecision, false)
        XCTAssertEqual(try text("Unmasked then sensitive", in: root).maskDecision, false)
        // The nearest one decides for a view inside.
        XCTAssertEqual(try text("Sensitive inside", in: root).maskDecision, true)
        XCTAssertEqual(try text("Beside it", in: root).maskDecision, false)
        XCTAssertEqual(try text("Named and unmasked", in: root).maskDecision, false)
        XCTAssertEqual(try text("Named, ignored and unmasked", in: root).maskDecision, false)
        XCTAssertEqual(try text("Named inside", in: root).maskDecision, true)
        XCTAssertEqual(try text("Its neighbor", in: root).maskDecision, false)
        XCTAssertEqual(try text("Named only", in: root).maskDecision, true)
    }

    func testAnIdentifierIsOnTheOneWireframeOrOnAViewAroundSeveral() throws {
        let root = try read(VStack(alignment: .leading, spacing: 8) {
            Text("71 4402").rrIdentifier("account_number")
            VStack(alignment: .leading) {
                Text("First line")
                Text("Second line")
            }
            .rrIdentifier("summary_panel")
        })
        XCTAssertEqual(try text("71 4402", in: root).identifier, "account_number")

        let panel = try XCTUnwrap(all(in: root).first { $0.identifier == "summary_panel" })
        XCTAssertEqual(panel.type, .view)
        XCTAssertEqual(panel.children.compactMap(\.text), ["First line", "Second line"])
        // The lines are where they would be without the view around them.
        let first = try XCTUnwrap(place(of: panel.children[0], in: root))
        let box = try XCTUnwrap(place(of: panel, in: root))
        XCTAssertEqual(first.minY, box.minY, accuracy: 0.5)
        XCTAssertTrue(box.contains(first.insetBy(dx: 0.5, dy: 0.5)))

        // A keyword is matched against the words of the identifier.
        Privacy(options: RecordOptions()).apply(to: root)
        XCTAssertEqual(all(in: root).first { $0.identifier == "account_number" }?.masked, true)
        XCTAssertTrue(texts(in: root).contains("First line"))
    }

    func testSelectorsMatchAnIdentifierOfASwiftUIView() throws {
        let root = try read(VStack(alignment: .leading, spacing: 8) {
            Text("Where you are").frame(width: 200, height: 60).rrIdentifier("map_area")
            VStack(alignment: .leading) {
                Text("A note")
                Text("Another note")
            }
            .rrIdentifier("notes")
            TextField("Search", text: .constant("shoes")).rrIdentifier("search_field")
            TextField("City", text: .constant("Oslo")).rrIdentifier("city_field")
        }) {
            $0.blockSelector = ["map_area"]
            $0.maskTextSelector = [.regex(try! NSRegularExpression(pattern: "^note"))]
            $0.ignoreSelector = ["search_field"]
        }
        XCTAssertFalse(texts(in: root).contains("Where you are"))
        XCTAssertEqual(all(in: root).filter { $0.type == .placeholder && $0.label == "blocked" }.count, 1)
        XCTAssertEqual(try text("A note", in: root).maskDecision, true)
        XCTAssertEqual(try text("Another note", in: root).maskDecision, true)

        let inputs = all(in: root).filter { $0.type == .input }
        XCTAssertEqual(inputs.count, 2)
        XCTAssertEqual(inputs.first { $0.value == "shoes" }?.ignored, true)
        XCTAssertEqual(inputs.first { $0.value == "shoes" }?.identifier, "search_field")
        XCTAssertEqual(inputs.first { $0.value == "Oslo" }?.ignored, false)
    }

    func testIgnoreReachesTheInputsAndControlsInside() throws {
        let root = try read(VStack(alignment: .leading, spacing: 8) {
            VStack {
                TextField("Search", text: .constant("boots"))
                Toggle("Offers", isOn: .constant(true))
            }
            .rrIgnore()
            TextField("City", text: .constant("Bergen"))
        })
        let nodes = all(in: root)
        XCTAssertEqual(nodes.first { $0.value == "boots" }?.ignored, true)
        XCTAssertEqual(nodes.first { $0.type == .switchControl }?.ignored, true)
        XCTAssertEqual(nodes.first { $0.value == "Bergen" }?.ignored, false)
    }

    func testOnlyAnUnmaskMarkerOnAPasswordInputItselfUnmasksIt() throws {
        let root = try read(VStack(alignment: .leading, spacing: 8) {
            SecureField("Password", text: .constant("first-secret")).rrUnmask()
            VStack {
                Text("Second password")
                SecureField("Password", text: .constant("second-secret"))
            }
            .rrUnmask()
            SecureField("Password", text: .constant("third-secret"))
        })
        let inputs = all(in: root).filter { $0.type == .input }
        try XCTSkipUnless(inputs.count == 3 && inputs.allSatisfy(\.isPassword), "this release of iOS does not show a SecureField as a secure text field")
        Privacy(options: RecordOptions()).apply(to: root)
        let values = all(in: root).filter { $0.type == .input }.compactMap(\.value)
        XCTAssertTrue(values.contains("first-secret"))
        XCTAssertFalse(values.contains("second-secret"))
        XCTAssertFalse(values.contains("third-secret"))
        XCTAssertTrue(texts(in: root).contains("Second password"))
    }

    /// A picture in full color, as one loaded from the network is.
    private func photo() -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 40, height: 30)).image { context in
            UIColor.orange.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 40, height: 30))
            UIColor.blue.setFill()
            context.fill(CGRect(x: 10, y: 10, width: 10, height: 10))
        }
    }

    func testAPictureWithTheImageURLMarkerIsRecordedByItsURL() throws {
        let picture = photo()
        let root = try read(VStack(alignment: .leading, spacing: 4) {
            Image(uiImage: picture).rrImageUrl("https://images.example.com/a.png?token=abc")
            Image(uiImage: picture).resizable().frame(width: 80, height: 40).clipped()
                .rrImageUrl(URL(string: "https://images.example.com/b.png"))
            Image(uiImage: picture)
            // No network address: pixels in a URL, a file, nothing.
            Image(uiImage: picture).rrImageUrl("data:image/png;base64,AAAA")
            Image(uiImage: picture).rrImageUrl("file:///tmp/a.png")
            Image(uiImage: picture).rrImageUrl(nil as URL?)
            // Two pictures: the marker does not say which one.
            HStack {
                Image(uiImage: picture)
                Image(uiImage: picture)
            }
            .rrImageUrl("https://images.example.com/two.png")
            // No picture yet, as while one loads.
            Text("Loading").rrImageUrl("https://images.example.com/none.png")
            // An icon is no network picture: an app shows one while a picture loads, or when it failed.
            Image(systemName: "star.fill").font(.system(size: 16)).rrImageUrl("https://images.example.com/star.png")
            VStack {
                Image(systemName: "photo").font(.system(size: 30))
                Circle().trim(from: 0, to: 0.5).fill(Color.red).frame(width: 20, height: 20)
                Image(uiImage: picture)
            }
            .rrImageUrl("https://images.example.com/with-icon.png")
        })
        let images = all(in: root).filter { $0.type == .image }
        XCTAssertEqual(images.filter { !$0.isOneColor && $0.vector == nil }.count, 9)
        XCTAssertEqual(images.filter(\.hasNetworkSrc).compactMap(\.src), [
            "https://images.example.com/a.png?token=abc", "https://images.example.com/b.png", "https://images.example.com/with-icon.png",
        ])
        // Nothing else has an address.
        let addresses = all(in: root).compactMap(\.src).joined(separator: " ")
        for part in ["two.png", "none.png", "star.png"] { XCTAssertFalse(addresses.contains(part), part) }
        XCTAssertTrue(images.filter(\.hasNetworkSrc).allSatisfy { !$0.isOneColor && $0.vector == nil })
        XCTAssertEqual(try text("Loading", in: root).type, .text)

        // The app's function sees every network address, and only those.
        var options = RecordOptions()
        let seen = Seen()
        options.transformImageUrlFn = { url, info in
            seen.add("\(info.kind.rawValue) \(url)")
            if url.contains("b.png") { return nil }
            return String(url.prefix { $0 != "?" })
        }
        Privacy(options: options).apply(to: root)
        XCTAssertEqual(seen.all, [
            "image https://images.example.com/a.png?token=abc", "image https://images.example.com/b.png", "image https://images.example.com/with-icon.png",
        ])
        XCTAssertEqual(all(in: root).filter(\.hasNetworkSrc).compactMap(\.src), ["https://images.example.com/a.png", "https://images.example.com/with-icon.png"])
        let kept = all(in: root).filter { $0.type == .placeholder && $0.label == "image" }
        XCTAssertEqual(kept.count, 1)
        XCTAssertNil(kept.first?.src)
    }

    func testAPictureInAMaskedViewHasNoURL() throws {
        let picture = photo()
        for use in [false, true] {
            let seen = Seen()
            var options = RecordOptions()
            if use { options.transformImageUrlFn = { url, _ in seen.add(url); return url } }
            let copy = try read(VStack(alignment: .leading, spacing: 4) {
                VStack {
                    Image(uiImage: picture).rrImageUrl("https://images.example.com/masked.png")
                    Image(uiImage: picture).rrImageUrl("https://images.example.com/unmasked.png").rrUnmask()
                }
                .rrMask()
                Image(uiImage: picture).rrMask().rrImageUrl("https://images.example.com/masked-inside.png")
                Image(uiImage: picture).rrImageUrl("https://images.example.com/sensitive.png").privacySensitive()
                Image(uiImage: picture).rrImageUrl("https://images.example.com/plain.png")
            })
            Privacy(options: options).apply(to: copy)
            let images = all(in: copy).filter { $0.type == .image }
            XCTAssertEqual(images.count, 5)
            XCTAssertEqual(images.compactMap(\.src), ["https://images.example.com/unmasked.png", "https://images.example.com/plain.png"])
            // The function is not asked about a picture that is masked.
            if use { XCTAssertEqual(seen.all, ["https://images.example.com/unmasked.png", "https://images.example.com/plain.png"]) }
        }
    }

    func testWhatTheURLFunctionReturnsIsANetworkAddressOrNothing() throws {
        let picture = photo()
        for (returned, recorded) in [
            ("https://cdn.example.com/a.png", "https://cdn.example.com/a.png"), ("data:image/png;base64,AAAA", nil),
            ("file:///tmp/a.png", nil), ("", nil), ("a.png", nil),
        ] as [(String, String?)] {
            let root = try read(Image(uiImage: picture).rrImageUrl("https://images.example.com/a.png?token=abc"))
            var options = RecordOptions()
            options.transformImageUrlFn = { _, _ in returned }
            Privacy(options: options).apply(to: root)
            XCTAssertEqual(all(in: root).compactMap(\.src), recorded.map { [$0] } ?? [], returned)
            XCTAssertEqual(all(in: root).filter { $0.type == .placeholder && $0.label == "image" }.count, recorded == nil ? 1 : 0, returned)
            XCTAssertFalse(root.json.json().contains("token"), returned)
        }
    }

    func testOnlyAnHTTPAddressIsANetworkAddress() {
        XCTAssertEqual(TreeReader.networkAddress("https://images.example.com/a.png"), "https://images.example.com/a.png")
        XCTAssertEqual(TreeReader.networkAddress("HTTP://images.example.com/a.png"), "HTTP://images.example.com/a.png")
        for other in ["", "data:image/png;base64,AAAA", "file:///tmp/a.png", "images.example.com/a.png", "https:///a.png", "javascript:alert(1)", "asset://a"] {
            XCTAssertNil(TreeReader.networkAddress(other), other)
        }
    }

    func testChangesToAnIgnoredInputAreNotRecorded() {
        func tree(value: String, on: Bool, level: Double, ignored: Bool) -> Node {
            let root = Node(id: 1, type: .root, frame: CGRect(x: 0, y: 0, width: 100, height: 100))
            let input = Node(id: 2, type: .input, frame: CGRect(x: 0, y: 0, width: 100, height: 20))
            input.value = value
            let toggle = Node(id: 3, type: .switchControl, frame: CGRect(x: 0, y: 30, width: 50, height: 30))
            toggle.checked = on
            let slider = Node(id: 4, type: .slider, frame: CGRect(x: 0, y: 70, width: 100, height: 20))
            slider.number = level
            for node in [input, toggle, slider] {
                node.ignored = ignored
                root.children.append(node)
            }
            return root
        }
        let recorded = Differ.diff(old: tree(value: "a", on: false, level: 0.1, ignored: false), new: tree(value: "ab", on: true, level: 0.5, ignored: false))
        XCTAssertEqual(recorded.inputs.map(\.id).sorted(), [2, 3, 4])

        let ignored = Differ.diff(old: tree(value: "a", on: false, level: 0.1, ignored: true), new: tree(value: "ab", on: true, level: 0.5, ignored: true))
        XCTAssertTrue(ignored.inputs.isEmpty)
        XCTAssertFalse(ignored.hasMutation)
    }

    func testALookChangesWithAMarker() {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        // A window is hidden until it is shown, and nothing in a hidden view is looked at.
        window.isHidden = false
        windows.append(window)
        let marker = MarkerView(frame: CGRect(x: 0, y: 0, width: 50, height: 20))
        window.addSubview(marker)
        let before = Look.signature(of: [window], key: window)
        XCTAssertEqual(Look.signature(of: [window], key: window), before)
        marker.kind = .block
        XCTAssertNotEqual(Look.signature(of: [window], key: window), before)
    }
}

/// What a function of the app's was called with, from any thread.
private final class Seen: @unchecked Sendable {
    private let lock = NSLock()
    private var items: [String] = []

    func add(_ item: String) {
        lock.lock()
        items.append(item)
        lock.unlock()
    }

    var all: [String] {
        lock.lock()
        defer { lock.unlock() }
        return items
    }
}
