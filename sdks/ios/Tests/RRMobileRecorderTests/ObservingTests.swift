import SwiftUI
import UIKit
import XCTest
@testable import RRMobileRecorder

private final class Model: ObservableObject {
    @Published var title = "First"
    @Published var on = false
}

private struct Screen: View {
    @ObservedObject var model: Model

    var body: some View {
        VStack {
            Text(model.title)
            Toggle("Switch", isOn: $model.on)
        }
    }
}

/// Watches real SwiftUI in a window the way a recording does: looks, reads when the look changed, and compares.
@MainActor
final class ObservingTests: XCTestCase {
    private var window: UIWindow?

    override func tearDown() async throws {
        await MainActor.run {
            window?.isHidden = true
            window = nil
        }
    }

    private func show(_ view: some View) -> UIWindow {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = UIHostingController(rootView: view)
        window.isHidden = false
        window.layoutIfNeeded()
        self.window = window
        return window
    }

    private func wait(_ seconds: TimeInterval) {
        RunLoop.main.run(until: Date().addingTimeInterval(seconds))
    }

    private func all(in node: Node) -> [Node] {
        [node] + node.children.flatMap { all(in: $0) }
    }

    /// Waits until the screen shows `text`, then until two looks in a row give the same.
    private func settle(_ window: UIWindow, reader: TreeReader, until text: String) throws -> (signature: Int, tree: Node) {
        var tree: Node?
        for _ in 0..<60 {
            wait(0.05)
            tree = try reader.read(key: window, windows: [window])
            if let tree, all(in: tree).contains(where: { $0.text == text }) { break }
        }
        var signature = Look.signature(of: [window], key: window)
        for _ in 0..<40 {
            wait(0.1)
            let next = Look.signature(of: [window], key: window)
            if next == signature { break }
            signature = next
        }
        return (signature, try reader.read(key: window, windows: [window]))
    }

    func testALookStandsStillOnAStillScreenAndMovesWithAChange() throws {
        let model = Model()
        let window = show(Screen(model: model))
        let reader = TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
        let before = try settle(window, reader: reader, until: "First")
        XCTAssertTrue(all(in: before.tree).contains { $0.text == "First" })

        // Nothing changes: every look gives the same, so nothing is read.
        for _ in 0..<5 {
            wait(0.1)
            XCTAssertEqual(Look.signature(of: [window], key: window), before.signature)
        }

        model.title = "Second"
        var changed = false
        for _ in 0..<40 where !changed {
            wait(0.05)
            changed = Look.signature(of: [window], key: window) != before.signature
        }
        XCTAssertTrue(changed, "a new text did not change the look")
        let after = try settle(window, reader: reader, until: "Second")
        let changes = Differ.diff(old: before.tree, new: after.tree)
        XCTAssertEqual(changes.texts.map { $0.json() }.filter { $0.contains("Second") }.count, 1)
        XCTAssertTrue(changes.removes.isEmpty, "a text that changed kept its wireframe")
        XCTAssertTrue(changes.adds.isEmpty)

        // A UIKit control that changed is found too, and is an input change.
        model.on = true
        changed = false
        for _ in 0..<40 where !changed {
            wait(0.05)
            changed = Look.signature(of: [window], key: window) != after.signature
        }
        XCTAssertTrue(changed, "a switch that was turned on did not change the look")
        let last = try settle(window, reader: reader, until: "Second")
        let inputs = Differ.diff(old: after.tree, new: last.tree).inputs
        XCTAssertEqual(inputs.filter { $0.isChecked && !$0.isText && !$0.isSlider }.count, 1)
    }

    func testTheTimeAHostingViewLastDrewIsFound() throws {
        let window = show(Text("Drawn"))
        let reader = TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
        _ = try settle(window, reader: reader, until: "Drawn")
        let host = try XCTUnwrap(window.rootViewController?.view)
        XCTAssertTrue(TreeReader.isHostingView(host))
        let found = Look.drawTimePaths.contains { path in
            if case .value(let seconds) = Reflect.path(host, path) { return seconds is Double }
            return false
        }
        XCTAssertTrue(found, "this release keeps the time a hosting view last drew somewhere else")
        XCTAssertEqual(Look.drawTime(of: host), Look.drawTime(of: host))
    }

    func testALazyGridThatScrolledHoldsEachItemOnceAtItsPlace() throws {
        let window = show(ScrollView {
            VStack(spacing: 0) {
                Text("Above the grid").frame(height: 100)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 0), GridItem(.flexible())], spacing: 0) {
                    ForEach(0..<200, id: \.self) { item in
                        VStack(spacing: 0) {
                            RoundedRectangle(cornerRadius: 8).fill(Color(red: 0.9, green: 0.9, blue: 0.9)).frame(height: 150)
                            Text("Item \(item)").frame(height: 30)
                            Button("Buy") {}.frame(height: 20)
                        }
                    }
                }
            }
        })
        let reader = TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
        var previous = try settle(window, reader: reader, until: "Item 0").tree

        func find(_ view: UIView) -> UIScrollView? {
            (view as? UIScrollView) ?? view.subviews.lazy.compactMap(find).first
        }
        let scroll = try XCTUnwrap(find(window))

        /// Where each item's name is in the scrolling view's content.
        func items(in tree: Node) -> [(item: Int, y: CGFloat)] {
            var found: [(Int, CGFloat)] = []
            func visit(_ node: Node, _ y: CGFloat, _ inContent: Bool) {
                let here = inContent ? y + node.frame.minY : 0
                if let text = node.text, text.hasPrefix("Item "), let item = Int(text.dropFirst(5)) { found.append((item, here)) }
                for child in node.children { visit(child, here, inContent || node.scroll != nil) }
            }
            visit(tree, 0, false)
            return found
        }

        // Down and up again in steps, as a finger would, so that items go out at both ends and are kept
        // to be used again.
        let steps = Array(1...30) + Array((5...29).reversed()) + Array(6...20)
        for (count, step) in steps.enumerated() {
            scroll.setContentOffset(CGPoint(x: 0, y: CGFloat(step) * 130 - scroll.adjustedContentInset.top), animated: false)
            wait(0.03)
            let tree = try reader.read(key: window, windows: [window])
            let found = items(in: tree)
            XCTAssertFalse(found.isEmpty)
            XCTAssertEqual(Set(found.map(\.item)).count, found.count, "an item is there twice at step \(count)")
            // Every item is at its own place: two to a row, each row 200 points below the one before it.
            let offsets = Set(found.map { ($0.y - CGFloat($0.item / 2) * 200).rounded() })
            XCTAssertEqual(offsets.count, 1, "items away from their places at step \(count): \(found.sorted { $0.item < $1.item })")
            // What the differ makes of it is a tree a reader can build.
            let changes = Differ.diff(old: previous, new: tree)
            let built = try Reader.apply(changes, to: Reader.tree(previous))
            XCTAssertEqual(built as NSDictionary, Reader.tree(tree) as NSDictionary)
            previous = tree
        }
    }
}
