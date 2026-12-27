import UIKit
import XCTest

@testable import RRMobileRecord

// Stand-ins for react-native-svg's views, with its class names and the members the SDK reads: the
// tests have no library, and neither has the SDK.

@objc(RNSVGLength)
final class SvgLengthStandIn: NSObject {
  @objc var value: CGFloat
  @objc var unit: Int
  init(_ value: CGFloat, unit: Int = 1) {
    self.value = value
    self.unit = unit
  }
}

@objc(RNSVGBrush)
class SvgBrushStandIn: NSObject { @objc var brushRef: String? }

@objc(RNSVGSolidColorBrush)
final class SvgColorStandIn: SvgBrushStandIn {
  @objc var color: UIColor
  init(_ color: UIColor) { self.color = color }
}

@objc(RNSVGPainterBrush)
final class SvgPainterBrushStandIn: SvgBrushStandIn {
  init(_ name: String) {
    super.init()
    brushRef = name
  }
}

@objc(RNSVGPainter)
final class SvgPainterStandIn: NSObject {
  @objc var colors: [NSNumber]?
  init(_ colors: [NSNumber]?) { self.colors = colors }
}

@objc(RNSVGNode)
class SvgNodeStandIn: UIView {
  @objc var display: String?
  @objc var opacity: CGFloat = 1
  @objc(mask) var maskName: String?
  @objc var clipPath: String?
  @objc var clipRule = 1
  @objc var matrix = CGAffineTransform.identity
  @objc var path: CGPath?
  @objc(getClipPath) var clipOutline: CGPath?
}

@objc(RNSVGRenderable)
class SvgRenderableStandIn: SvgNodeStandIn {
  @objc var propList: [String] = []
  @objc var color: UIColor?
  @objc var filter: String?
  @objc var fill: SvgBrushStandIn? = SvgColorStandIn(.black)
  @objc var fillOpacity: CGFloat = 1
  @objc var fillRule = 1
  @objc var stroke: SvgBrushStandIn?
  @objc var strokeOpacity: CGFloat = 1
  @objc var strokeWidth: SvgLengthStandIn?
  @objc var strokeLinecap = 0
  @objc var strokeLinejoin = 0
  @objc var strokeDasharray: [SvgLengthStandIn]?
  @objc var strokeDashoffset: CGFloat = 0
  @objc var vectorEffect = 0

  func filled(_ color: UIColor?) -> Self {
    fill = color.map { SvgColorStandIn($0) }
    propList.append("fill")
    return self
  }

  func stroked(_ color: UIColor, width: CGFloat? = nil) -> Self {
    stroke = SvgColorStandIn(color)
    propList.append("stroke")
    if let width {
      strokeWidth = SvgLengthStandIn(width)
      propList.append("strokeWidth")
    }
    return self
  }

  func moved(x: CGFloat, y: CGFloat) -> Self {
    matrix = CGAffineTransform(translationX: x, y: y)
    return self
  }
}

@objc(RNSVGRect)
final class SvgRectStandIn: SvgRenderableStandIn {
  convenience init(_ rect: CGRect) {
    self.init(frame: .zero)
    path = CGPath(rect: rect, transform: nil)
  }
}

/// A shape of a release that lost a member the SDK reads.
@objc(RNSVGPath)
final class SvgOldPathStandIn: SvgNodeStandIn {}

@objc(RNSVGGroup)
class SvgGroupStandIn: SvgRenderableStandIn {
  convenience init(_ inside: [UIView]) {
    self.init(frame: .zero)
    inside.forEach(addSubview)
    path = CGPath(rect: CGRect(x: 0, y: 0, width: 1, height: 1), transform: nil)
  }
}

@objc(RNSVGText)
final class SvgTextStandIn: SvgGroupStandIn {}
@objc(RNSVGClipPath)
final class SvgClipStandIn: SvgGroupStandIn {}
@objc(RNSVGDefs)
final class SvgDefsStandIn: SvgNodeStandIn {}

@objc(RNSVGSymbol)
final class SvgSymbolStandIn: SvgGroupStandIn {
  @objc var align: String? = "xMidYMid"
  @objc var meetOrSlice = 0
  @objc var minX: CGFloat = 0
  @objc var minY: CGFloat = 0
  @objc var vbWidth: CGFloat = 10
  @objc var vbHeight: CGFloat = 10
}

@objc(RNSVGUse)
final class SvgUseStandIn: SvgRenderableStandIn {
  @objc var href: String?
  @objc var x = SvgLengthStandIn(0)
  @objc var y = SvgLengthStandIn(0)
  @objc var usewidth = SvgLengthStandIn(0)
  @objc var useheight = SvgLengthStandIn(0)
}

@objc(RNSVGSvgView)
final class SvgViewStandIn: UIView {
  @objc var color: UIColor?
  @objc var align: String?
  @objc var vbWidth: CGFloat = 0
  @objc var vbHeight: CGFloat = 0
  @objc var viewBoxTransform = CGAffineTransform.identity
  @objc var bbWidth: SvgLengthStandIn?
  @objc var bbHeight: SvgLengthStandIn?
  var painters: [String: NSObject] = [:]
  var clips: [String: NSObject] = [:]
  var templates: [String: NSObject] = [:]
  var masks: [String: NSObject] = [:]
  @objc func getDefinedPainter(_ name: String) -> NSObject? { painters[name] }
  @objc func getDefinedClipPath(_ name: String) -> NSObject? { clips[name] }
  @objc func getDefinedTemplate(_ name: String) -> NSObject? { templates[name] }
  @objc func getDefinedMask(_ name: String) -> NSObject? { masks[name] }
  @objc func getDefinedFilter(_ name: String) -> NSObject? { nil }
  /// The library draws here. The SDK never asks it to.
  override func draw(_ rect: CGRect) { XCTFail("the library's drawing code ran") }
}

/// The shapes of react-native-svg on iOS (feature spec 010, rules 34 to 39).
@MainActor
final class ReactSvgTests: XCTestCase {
  private let square = CGRect(x: 0, y: 0, width: 10, height: 10)
  private var reader = TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())

  private func svg(_ inside: UIView...) -> SvgViewStandIn {
    let view = SvgViewStandIn(frame: CGRect(x: 0, y: 0, width: 20, height: 20))
    view.addSubview(SvgGroupStandIn(inside))
    return view
  }

  private func read(_ view: UIView) throws -> [Node] {
    let node = try XCTUnwrap(reader.view(view, at: .zero, context: .init(), collapse: false))
    return node.children
  }

  /// Every path and group of the one drawing `view` is recorded as.
  private func items(_ view: UIView) throws -> [[String: JSONValue]] {
    let nodes = try read(view)
    XCTAssertEqual(nodes.map(\.type), [.image])
    var out: [[String: JSONValue]] = []
    func walk(_ value: JSONValue?) {
      guard case .array(let list) = value else { return }
      for case .object(let item) in list {
        out.append(item)
        walk(item["children"])
      }
    }
    guard case .object(let vector) = nodes.first?.vector else {
      XCTFail("no vector")
      return []
    }
    walk(vector["children"])
    return out
  }

  private func isDrawingPlaceholder(_ view: UIView) throws -> Bool {
    let nodes = try read(view)
    return nodes.count == 1 && nodes[0].type == .placeholder && nodes[0].label == "drawing"
      && nodes[0].vector == nil
  }

  func testShapesAreOneDrawing() throws {
    let tick = SvgRectStandIn(square).filled(nil).stroked(.white, width: 2)
    tick.strokeLinecap = 1
    tick.strokeLinejoin = 1
    tick.propList += ["strokeLinecap", "strokeLinejoin"]
    let view = svg(SvgRectStandIn(square).filled(.red).moved(x: 5, y: 0), tick)
    view.align = "xMidYMid"
    view.vbWidth = 10
    view.vbHeight = 10
    view.viewBoxTransform = CGAffineTransform(scaleX: 2, y: 2)
    let shapes = try items(view)
    XCTAssertEqual(shapes.count, 2)
    XCTAssertEqual(shapes[0]["d"], "M10 0L30 0L30 20L10 20Z")
    XCTAssertEqual(shapes[0]["fill"], "#ff0000")
    XCTAssertNil(shapes[0]["stroke"])
    XCTAssertNil(shapes[1]["fill"])
    XCTAssertEqual(shapes[1]["stroke"], "#ffffff")
    XCTAssertEqual(shapes[1]["strokeWidth"], 4)
    XCTAssertEqual(shapes[1]["lineCap"], "round")
    XCTAssertEqual(shapes[1]["lineJoin"], "round")
  }

  func testAShapeHasTheColorsOfTheGroupAroundIt() throws {
    let plain = SvgRectStandIn(square).filled(nil)
    let own = SvgRectStandIn(square).filled(nil).stroked(.blue)
    let current = SvgRectStandIn(square)
    current.fill = SvgBrushStandIn()
    current.propList = ["fill"]
    let group = SvgGroupStandIn([plain, own, current]).stroked(.red, width: 3)
    group.opacity = 0.5
    group.color = .green
    let shapes = try items(svg(group))
    XCTAssertEqual(shapes.map { $0["stroke"] }, ["#ff000080", "#0000ff80", "#ff000080"])
    XCTAssertEqual(shapes.map { $0["strokeWidth"] }, [3, 3, 3])
    XCTAssertEqual(shapes[2]["fill"], "#00ff0080")
  }

  func testAGradientHasItsFirstColorAndAPatternNone() throws {
    let shaded = SvgRectStandIn(square)
    shaded.fill = SvgPainterBrushStandIn("sunset")
    shaded.propList = ["fill"]
    let pattern = SvgRectStandIn(square)
    pattern.fill = SvgPainterBrushStandIn("dots")
    pattern.propList = ["fill"]
    let view = svg(shaded, pattern)
    view.painters = [
      "sunset": SvgPainterStandIn([0, 0xFFFF_4B1F, 1, 0xFF7B_3FE4]),
      "dots": SvgPainterStandIn(nil),
    ]
    XCTAssertEqual(try items(view).map { $0["fill"] }, ["#ff4b1f"])
  }

  func testAnOutlineIsStretchedAndCutIntoItsDashes() throws {
    let line = SvgRectStandIn(square).filled(nil).stroked(.red, width: 2)
    line.matrix = CGAffineTransform(scaleX: 4, y: 1)
    let stretched = try items(svg(line))
    XCTAssertEqual(stretched[0]["transform"], [2, 0, 0, 0.5, 0, 0])
    XCTAssertEqual(stretched[1]["strokeWidth"], 4)

    let dashed = SvgRectStandIn(square).filled(nil).stroked(.red)
    dashed.strokeDasharray = [SvgLengthStandIn(5), SvgLengthStandIn(35)]
    dashed.propList.append("strokeDasharray")
    XCTAssertEqual(try items(svg(dashed))[0]["d"], "M0 0L5 0")
    // A dash moved off the path leaves nothing to draw.
    dashed.strokeDasharray = [SvgLengthStandIn(40), SvgLengthStandIn(40)]
    dashed.strokeDashoffset = 40
    dashed.propList.append("strokeDashoffset")
    XCTAssertTrue(try items(svg(dashed)).isEmpty)
  }

  func testAClipCutsAndOneOfLettersIsNotRecorded() throws {
    let cut = SvgRectStandIn(square).filled(.red)
    cut.clipPath = "round"
    cut.clipOutline = CGPath(rect: CGRect(x: 1, y: 1, width: 2, height: 2), transform: nil)
    let view = svg(cut)
    view.clips = ["round": SvgClipStandIn([SvgRectStandIn(square)])]
    let shapes = try items(view)
    XCTAssertEqual(shapes.map { $0["type"] }, ["group", "path"])
    XCTAssertEqual(shapes[0]["clip"], "M1 1L3 1L3 3L1 3Z")

    let again = svg(cut)
    again.clips = ["round": SvgClipStandIn([SvgGroupStandIn([SvgTextStandIn([])])])]
    XCTAssertTrue(try isDrawingPlaceholder(again))
    // A text that is used by its name is a text too.
    let use = SvgUseStandIn()
    use.href = "words"
    let named = svg(cut)
    named.clips = ["round": SvgClipStandIn([use])]
    named.templates = ["words": SvgTextStandIn([])]
    XCTAssertTrue(try isDrawingPlaceholder(named))
  }

  func testLettersAreLeftOut() throws {
    let text = SvgTextStandIn([SvgRectStandIn(square)])
    XCTAssertEqual(try items(svg(SvgRectStandIn(square), text)).count, 1)
  }

  func testAMaskAndABlockedShapeAreAPlaceholder() throws {
    let masked = SvgRectStandIn(square)
    masked.maskName = "fade"
    let view = svg(masked)
    XCTAssertEqual(try items(view).count, 1, "a mask that is not there hides nothing")
    let known = svg(masked)
    known.masks = ["fade": SvgGroupStandIn([])]
    XCTAssertTrue(try isDrawingPlaceholder(known))

    var options = RecordOptions()
    options.blockSelector = ["secret"]
    reader = TreeReader(options: options, ids: IDStore(), pictures: Pictures())
    let secret = SvgRectStandIn(square)
    secret.accessibilityIdentifier = "secret"
    let blocked = svg(SvgRectStandIn(square), SvgGroupStandIn([secret]))
    XCTAssertTrue(try isDrawingPlaceholder(blocked))

    // What is blocked can change while the library draws nothing anew.
    secret.accessibilityIdentifier = "open"
    XCTAssertEqual(try items(blocked).count, 2)
    secret.accessibilityIdentifier = "secret"
    XCTAssertTrue(try isDrawingPlaceholder(blocked))
  }

  func testAUsedShapeIsWhereAndHowItIsUsed() throws {
    let use = SvgUseStandIn().filled(.blue)
    use.href = "dot"
    use.x = SvgLengthStandIn(50, unit: 2)
    let symbol = SvgUseStandIn()
    symbol.href = "icon"
    symbol.usewidth = SvgLengthStandIn(20)
    symbol.useheight = SvgLengthStandIn(20)
    let dot = SvgRectStandIn(square)
    let defs = SvgDefsStandIn()
    defs.addSubview(dot)
    let view = svg(defs, use, symbol)
    view.templates = ["dot": dot, "icon": SvgSymbolStandIn([SvgRectStandIn(square)])]
    let shapes = try items(view)
    XCTAssertEqual(shapes.map { $0["d"] }, ["M10 0L20 0L20 10L10 10Z", "M0 0L20 0L20 20L0 20Z"])
    XCTAssertEqual(shapes.map { $0["fill"] }, ["#0000ff", "#000000"])

    // Two that use each other end as a placeholder.
    let one = SvgUseStandIn()
    one.href = "one"
    let endless = svg(one)
    endless.templates = ["one": one]
    XCTAssertTrue(try isDrawingPlaceholder(endless))
  }

  func testShapesAreReadOnceForEachDrawing() throws {
    let rect = SvgRectStandIn(square).filled(.red)
    let view = svg(rect)
    let group = view.subviews[0] as! SvgGroupStandIn
    for _ in 0..<3 { XCTAssertEqual(try items(view).first?["fill"], "#ff0000") }
    XCTAssertEqual(reader.svgs.readings, 1)

    // A change the library has not drawn yet, then its drawing.
    rect.fill = SvgColorStandIn(.blue)
    let outline = group.path
    group.path = nil
    XCTAssertEqual(try items(view).first?["fill"], "#ff0000")
    group.path = CGPath(rect: try XCTUnwrap(outline).boundingBox, transform: nil)
    XCTAssertEqual(try items(view).first?["fill"], "#0000ff")
    XCTAssertEqual(reader.svgs.readings, 2)

    // A view that was handed out again for another drawing shows nothing of the last one.
    group.removeFromSuperview()
    let other = SvgGroupStandIn([])
    other.path = nil
    view.addSubview(other)
    XCTAssertTrue(try read(view).isEmpty)
  }

  func testAMissingMemberIsAPlaceholderAndALongDrawingAnEmptyImage() throws {
    let old = SvgOldPathStandIn()
    old.path = CGPath(rect: square, transform: nil)
    XCTAssertTrue(try isDrawingPlaceholder(svg(old)))

    var options = RecordOptions()
    options.maxDrawingLength = 30
    reader = TreeReader(options: options, ids: IDStore(), pictures: Pictures())
    let nodes = try read(svg(SvgRectStandIn(square), SvgRectStandIn(square)))
    XCTAssertEqual(nodes.map(\.type), [.image])
    XCTAssertNil(nodes[0].vector)
  }
}
