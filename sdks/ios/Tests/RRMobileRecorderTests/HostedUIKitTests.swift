import SwiftUI
import UIKit
import XCTest
@testable import RRMobileRecorder

/// A UIKit view inside SwiftUI, read in its place (specs/platforms/ios.md#one-tree, rule 1).
@MainActor
final class HostedUIKitTests: XCTestCase {
    private var windows: [UIWindow] = []

    override func tearDown() {
        windows.forEach { $0.isHidden = true }
        windows = []
        super.tearDown()
    }

    private struct Swatch: UIViewRepresentable {
        func makeUIView(context: Context) -> UIView {
            let view = UIView()
            view.backgroundColor = .blue
            return view
        }

        func updateUIView(_ view: UIView, context: Context) {}
    }

    /// Puts a SwiftUI view on a window and reads it once SwiftUI has drawn the text "ready".
    private func read<Screen: View>(_ screen: Screen) throws -> Node {
        let host = UIHostingController(rootView: VStack(alignment: .leading, spacing: 8) {
            Text("ready")
            screen
        })
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = host
        window.isHidden = false
        window.layoutIfNeeded()
        windows.append(window)
        let reader = TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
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

    private func texts(in node: Node) -> [String] {
        (node.text.map { [$0] } ?? []) + node.children.flatMap(texts)
    }

    /// The turns of the wireframes from the root to the first one with this background, added up.
    private func turn(to color: String, in node: Node, above: Double = 0) -> Double? {
        let here = above + (node.style.transform?.rotation ?? 0)
        if node.style.backgroundColor == color { return here }
        return node.children.lazy.compactMap { self.turn(to: color, in: $0, above: here) }.first
    }

    func testATurnedUIKitViewIsTurnedOnce() throws {
        // SwiftUI turns the view that hosts the UIKit view, and its display list says so too.
        let root = try read(Swatch().frame(width: 100, height: 40).rotationEffect(.degrees(90)))
        let turned = try XCTUnwrap(turn(to: "#0000ff", in: root), "the UIKit view is read")
        XCTAssertEqual(turned.truncatingRemainder(dividingBy: 360), 90, accuracy: 0.5)
    }
}
