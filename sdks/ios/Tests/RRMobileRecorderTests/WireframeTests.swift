import XCTest
@testable import RRMobileRecorder

final class WireframeTests: XCTestCase {
    func testTheRootHasNoPosition() {
        let root = Node(id: 1, type: .root, frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        XCTAssertEqual(root.json, ["id": 1, "type": "root", "width": 390, "height": 844])
    }

    func testAStyleLeavesOutWhatIsTheDefault() {
        var style = Style()
        style.color = "#000000"
        style.fontSize = 14
        style.fontWeight = 400
        style.fontFamily = "sans-serif"
        style.textAlign = "left"
        style.opacity = 1
        XCTAssertNil(style.json())

        style.fontSize = 17
        style.fontWeight = 700
        style.backgroundColor = "#ff000080"
        style.borderRadius = [8]
        style.clip = true
        XCTAssertEqual(style.json(), ["fontSize": 17, "fontWeight": 700, "backgroundColor": "#ff000080", "borderRadius": 8, "clip": true])
    }

    func testASpanNamesWhatItChanges() {
        var style = Style()
        style.color = "#000000"
        style.fontWeight = 400
        XCTAssertEqual(Span(start: 2, end: 5, style: style, link: true).json, [
            "start": 2, "end": 5, "style": ["color": "#000000", "fontWeight": 400], "link": true,
        ])
    }

    func testControls() {
        let frame = CGRect(x: 10, y: 20, width: 51, height: 31)
        let toggle = Node(id: 2, type: .switchControl, frame: frame)
        toggle.checked = true
        XCTAssertEqual(toggle.json, ["id": 2, "type": "switch", "x": 10, "y": 20, "width": 51, "height": 31, "checked": true])

        let slider = Node(id: 3, type: .slider, frame: frame)
        slider.number = 0.25
        slider.minimum = 0
        slider.maximum = 1
        XCTAssertEqual(slider.json, ["id": 3, "type": "slider", "x": 10, "y": 20, "width": 51, "height": 31, "value": 0.25, "min": 0, "max": 1])

        let spinner = Node(id: 4, type: .progress, frame: frame)
        spinner.shape = "circular"
        XCTAssertEqual(spinner.json, ["id": 4, "type": "progress", "x": 10, "y": 20, "width": 51, "height": 31, "shape": "circular"])
    }

    func testAScrollingViewAndAShadow() {
        let node = Node(id: 5, type: .view, frame: CGRect(x: 0, y: 0, width: 100, height: 200))
        node.scroll = CGPoint(x: 0, y: 120.44)
        node.style.shadow = Shadow(color: "#00000033", offsetX: 0, offsetY: 2, blur: 8)
        node.style.transform = Transform(rotation: 45, originX: 0, originY: 0)
        XCTAssertEqual(node.json, [
            "id": 5, "type": "view", "x": 0, "y": 0, "width": 100, "height": 200, "scrollX": 0, "scrollY": 120.4,
            "style": [
                "shadow": ["color": "#00000033", "offsetY": 2, "blur": 8],
                "transform": ["rotation": 45, "originX": 0, "originY": 0],
            ],
        ])
    }

    func testAGradient() {
        let gradient = Gradient(linear: true, stops: [GradientStop(offset: 0, color: "#ff0000"), GradientStop(offset: 1, color: "#0000ff")], from: CGPoint(x: 0, y: 0), to: CGPoint(x: 1, y: 1))
        XCTAssertEqual(gradient.json, [
            "type": "linear", "from": [0, 0], "to": [1, 1],
            "stops": [["offset": 0, "color": "#ff0000"], ["offset": 1, "color": "#0000ff"]],
        ])
    }

    func testAnEmptyViewIsLeftOutAndAViewOfOneChildGivesWay() {
        let empty = Node(id: 2, type: .view, frame: CGRect(x: 5, y: 5, width: 10, height: 10))
        XCTAssertNil(TreeReader.simplify(empty))

        let outer = Node(id: 3, type: .view, frame: CGRect(x: 5, y: 7, width: 50, height: 50))
        let inner = Node(id: 4, type: .text, frame: CGRect(x: 1, y: 2, width: 20, height: 10))
        outer.children = [inner]
        let kept = TreeReader.simplify(outer)
        XCTAssertTrue(kept === inner)
        XCTAssertEqual(inner.frame.origin, CGPoint(x: 6, y: 9))

        let styled = Node(id: 5, type: .view, frame: CGRect(x: 0, y: 0, width: 10, height: 10))
        styled.style.backgroundColor = "#ffffff"
        XCTAssertTrue(TreeReader.simplify(styled) === styled)
    }

    func testATransformIsSplitAroundThePointThatStays() {
        // A scale of 2 around the middle of a 100 by 50 box, as SwiftUI writes it from the top left corner.
        let affine = CGAffineTransform(a: 2, b: 0, c: 0, d: 2, tx: -50, ty: -25)
        let (transform, move) = Geometry.split(affine, size: CGSize(width: 100, height: 50))
        XCTAssertEqual(transform.scaleX, 2, accuracy: 0.001)
        XCTAssertEqual(transform.scaleY, 2, accuracy: 0.001)
        XCTAssertEqual(transform.originX, 0.5, accuracy: 0.001)
        XCTAssertEqual(transform.originY, 0.5, accuracy: 0.001)
        XCTAssertEqual(move, .zero)

        let (none, moved) = Geometry.split(CGAffineTransform(translationX: 4, y: -3), size: CGSize(width: 10, height: 10))
        XCTAssertTrue(none.isIdentity)
        XCTAssertEqual(moved, CGPoint(x: 4, y: -3))

        let turned = Geometry.transform(of: CGAffineTransform(rotationAngle: .pi / 2))
        XCTAssertEqual(turned.rotation, 90, accuracy: 0.001)
        XCTAssertEqual(turned.scaleY, 1, accuracy: 0.001)
    }
}
