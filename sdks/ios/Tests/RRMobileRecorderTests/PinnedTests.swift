import SwiftUI
import UIKit
import XCTest
@testable import RRMobileRecorder

/// What keeps its place on the screen while a view scrolls, such as a pinned section header, is
/// recorded over the scrolling view and not in its content (specs/platforms/ios.md#scrolling, rule 3).
@MainActor
final class PinnedTests: XCTestCase {
    private var windows: [UIWindow] = []

    override func tearDown() {
        windows.forEach { $0.isHidden = true }
        windows = []
        super.tearDown()
    }

    private func wait(_ seconds: TimeInterval) {
        RunLoop.main.run(until: Date().addingTimeInterval(seconds))
    }

    private func all(in node: Node) -> [Node] {
        [node] + node.children.flatMap { all(in: $0) }
    }

    private func parent(of id: Int, in tree: Node) -> Node? {
        all(in: tree).first { $0.children.contains { $0.id == id } }
    }

    // MARK: UIKit

    /// A scrolling view with rows, and a header that the test keeps at the top as a pinned header is kept.
    private struct Screen {
        let window: UIWindow
        let scroll: UIScrollView
        let header: UIView
        let row: UIView
    }

    private func screen() -> Screen {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let controller = UIViewController()
        controller.view.backgroundColor = .white
        let scroll = UIScrollView(frame: CGRect(x: 0, y: 100, width: 390, height: 600))
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.contentSize = CGSize(width: 390, height: 4000)
        let row = UIView(frame: CGRect(x: 0, y: 300, width: 390, height: 44))
        row.backgroundColor = .blue
        let header = UIView(frame: CGRect(x: 0, y: 0, width: 390, height: 30))
        header.backgroundColor = .red
        scroll.addSubview(row)
        scroll.addSubview(header)
        controller.view.addSubview(scroll)
        window.rootViewController = controller
        window.isHidden = false
        window.layoutIfNeeded()
        windows.append(window)
        return Screen(window: window, scroll: scroll, header: header, row: row)
    }

    /// Scrolls, and moves the header in the content by as much, so that it stays where it is on the screen.
    private func scroll(_ screen: Screen, to y: CGFloat, pinned: Bool = true) {
        screen.scroll.contentOffset.y = y
        if pinned { screen.header.frame.origin.y = y }
        screen.window.layoutIfNeeded()
    }

    func testAHeaderThatKeepsItsPlaceWhileTheViewScrollsIsRecordedOverIt() throws {
        let screen = screen()
        let reader = TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
        func read() throws -> Node { try reader.read(key: screen.window, windows: [screen.window]) }
        func node(_ color: String, in tree: Node) throws -> Node { try XCTUnwrap(all(in: tree).first { $0.style.backgroundColor == color }) }

        // Before the view has scrolled nothing says what stays: everything is in the content.
        let first = try read()
        let scrolling = try XCTUnwrap(all(in: first).first { $0.scroll != nil })
        XCTAssertEqual(parent(of: try node("#ff0000", in: first).id, in: first)?.id, scrolling.id)
        let around = try XCTUnwrap(parent(of: scrolling.id, in: first)).id

        // One reading later the header is known: it moved in the content by as much as the view scrolled.
        scroll(screen, to: 50)
        let second = try read()
        let header = try node("#ff0000", in: second)
        let held = try XCTUnwrap(parent(of: header.id, in: second))
        XCTAssertEqual(held.id, around, "the header is in the view around the scrolling view")
        XCTAssertEqual(parent(of: scrolling.id, in: second)?.id, around, "the scrolling view kept its parent")
        let order = held.children.map(\.id)
        XCTAssertLessThan(try XCTUnwrap(order.firstIndex(of: scrolling.id)), try XCTUnwrap(order.firstIndex(of: header.id)), "it lies over the scrolling view")
        // It is where it is on the screen: at the top of the scrolling view's box.
        let box = try XCTUnwrap(all(in: second).first { $0.id == scrolling.id })
        XCTAssertEqual(header.frame.origin, box.frame.origin)
        // A row stays in the content, where it was.
        let row = try node("#0000ff", in: second)
        XCTAssertEqual(parent(of: row.id, in: second)?.id, scrolling.id)
        XCTAssertEqual(row.frame.minY, 300)

        // The change: the header is taken out of the content and added over it. Nothing else moved.
        let moved = Differ.diff(old: first, new: second)
        XCTAssertEqual(moved.removes.count, 1)
        XCTAssertEqual(moved.adds.count, 1)
        XCTAssertEqual(moved.scrolls.count, 1)

        // From here on scrolling is a scroll event and nothing more.
        scroll(screen, to: 180)
        let third = try read()
        let later = Differ.diff(old: second, new: third)
        XCTAssertFalse(later.hasMutation, "a pinned header does not change while the view scrolls")
        XCTAssertEqual(later.scrolls.count, 1)

        // A reading with no scrolling between leaves it where it is.
        let same = try read()
        XCTAssertFalse(Differ.diff(old: third, new: same).hasMutation)

        // The next header pushes it away: it keeps its place in the content, and scrolls with it again.
        scroll(screen, to: 200, pinned: false)
        let pushed = try read()
        XCTAssertEqual(parent(of: header.id, in: pushed)?.id, scrolling.id)
        XCTAssertEqual(try node("#ff0000", in: pushed).frame.minY, 180)
    }

    func testAViewThatMovesSomeOtherWayStaysWhatItWas() throws {
        let screen = screen()
        let reader = TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
        func read() throws -> Node { try reader.read(key: screen.window, windows: [screen.window]) }
        let first = try read()
        let scrolling = try XCTUnwrap(all(in: first).first { $0.scroll != nil })

        // Half as far as the view scrolled: it keeps its place neither on the screen nor in the content.
        screen.scroll.contentOffset.y = 80
        screen.header.frame.origin.y = 40
        screen.window.layoutIfNeeded()
        let second = try read()
        let header = try XCTUnwrap(all(in: second).first { $0.style.backgroundColor == "#ff0000" })
        XCTAssertEqual(parent(of: header.id, in: second)?.id, scrolling.id)
        XCTAssertEqual(header.frame.minY, 40)
    }

    func testTheBarThatShowsHowFarAViewHasScrolledLiesOverIt() throws {
        let screen = screen()
        screen.scroll.flashScrollIndicators()
        screen.window.layoutIfNeeded()
        let bars = screen.scroll.subviews.filter { UIKitNames.inherits($0, from: UIKitNames.scrollBar) }
        XCTAssertFalse(bars.isEmpty, "a scrolling view's bar is no longer known by the name of its class")
        bars.forEach { $0.alpha = 1 }

        let reader = TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
        let tree = try reader.read(key: screen.window, windows: [screen.window])
        let scrolling = try XCTUnwrap(all(in: tree).first { $0.scroll != nil })
        let around = try XCTUnwrap(parent(of: scrolling.id, in: tree))
        // Something narrow lies after the scrolling view, in the view around it, and not in its content.
        let narrow = around.children.filter { $0.id != scrolling.id && $0.frame.width < 12 && $0.frame.minX > 300 }
        XCTAssertFalse(narrow.isEmpty)
        XCTAssertFalse(all(in: scrolling).contains { $0.id != scrolling.id && $0.frame.width < 12 && $0.frame.height > 12 })
    }

    // MARK: SwiftUI

    func testAPinnedHeaderOfALazyStack() throws {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = UIHostingController(rootView: ScrollView {
            LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                Section {
                    ForEach(1...60, id: \.self) { row in
                        Text("Row \(row)").frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    }
                } header: {
                    Text("Pinned").frame(maxWidth: .infinity, alignment: .leading).padding(8).background(Color.yellow)
                }
            }
        })
        window.isHidden = false
        window.layoutIfNeeded()
        windows.append(window)
        wait(0.3)

        func find(_ view: UIView) -> UIScrollView? {
            if let scroll = view as? UIScrollView { return scroll }
            return view.subviews.lazy.compactMap(find).first
        }
        let scroll = try XCTUnwrap(find(window))
        let reader = TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
        func read(at y: CGFloat) throws -> Node {
            scroll.contentOffset.y = y - scroll.adjustedContentInset.top
            window.layoutIfNeeded()
            wait(0.2)
            return try reader.read(key: window, windows: [window])
        }
        /// The wireframes between the scrolling view and the header's text, from the outside in.
        func insideScrolling(_ tree: Node) throws -> Bool {
            let scrolling = try XCTUnwrap(all(in: tree).first { $0.scroll != nil })
            return all(in: scrolling).contains { $0.text == "Pinned" }
        }

        let first = try read(at: 0)
        XCTAssertTrue(try insideScrolling(first))
        _ = try read(at: 120)
        let second = try read(at: 260)
        // The scrolling view has the parent it had before anything was pinned.
        let list = try XCTUnwrap(all(in: first).first { $0.scroll != nil })
        XCTAssertEqual(parent(of: list.id, in: first)?.id, parent(of: list.id, in: second)?.id)
        XCTAssertFalse(try insideScrolling(second), "a pinned header is recorded over the scrolling view")
        XCTAssertTrue(all(in: second).contains { $0.text == "Pinned" })

        // Scrolling on changes nothing of the header.
        let third = try read(at: 400)
        let changes = Differ.diff(old: second, new: third)
        let header = try XCTUnwrap(all(in: third).first { $0.text == "Pinned" })
        XCTAssertFalse(changes.attributes.contains { $0.json().contains("\"id\":\(header.id),") })
        XCTAssertFalse(changes.removes.contains { $0.json().contains("\"id\":\(header.id)}") || $0.json().contains("\"id\":\(header.id),") })
        // The scrolling view was not sent again.
        let scrolling = try XCTUnwrap(all(in: third).first { $0.scroll != nil })
        XCTAssertFalse(changes.adds.contains { $0.json().contains("\"scrollY\"") })
        XCTAssertEqual(parent(of: scrolling.id, in: second)?.id, parent(of: scrolling.id, in: third)?.id)
    }
}
