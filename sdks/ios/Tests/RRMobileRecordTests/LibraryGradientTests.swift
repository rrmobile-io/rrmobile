import UIKit
import XCTest

@testable import RRMobileRecord

/// react-native-linear-gradient's layer, with the properties the SDK reads.
@objc(BVLinearGradientLayer)
final class BVGradientLayerStandIn: CALayer {
  @objc var colors: [UIColor]?
  @objc var locations: [NSNumber]?
  @objc var startPoint = CGPoint(x: 0.5, y: 0)
  @objc var endPoint = CGPoint(x: 0.5, y: 1)
  @objc var useAngle = false
  @objc var angleCenter = CGPoint(x: 0.5, y: 0.5)
  @objc var angle: CGFloat = 45

  override func draw(in context: CGContext) {}
}

final class BVGradientStandIn: UIView {
  override class var layerClass: AnyClass { BVGradientLayerStandIn.self }
  var gradient: BVGradientLayerStandIn { layer as! BVGradientLayerStandIn }
}

/// Expo's layer, `ExpoLinearGradient.LinearGradientLayer`, whose properties are Swift's own.
@objc(_TtC18ExpoLinearGradient19LinearGradientLayer)
final class ExpoGradientLayerStandIn: CALayer {
  var colors: [UIColor] = []
  var startPoint = CGPoint(x: 0.5, y: 0)
  var endPoint = CGPoint(x: 0.5, y: 1)
  var locations: [CGFloat] = []

  override func draw(in context: CGContext) {}
}

final class ExpoGradientStandIn: UIView {
  override class var layerClass: AnyClass { ExpoGradientLayerStandIn.self }
}

/// The gradients of the two libraries React Native apps fade with (feature spec 010, rules 32 and 33).
@MainActor
final class LibraryGradientTests: XCTestCase {
  private let frame = CGRect(x: 0, y: 0, width: 200, height: 100)
  private let clear = UIColor(white: 0, alpha: 0)
  private let dark = UIColor(white: 0, alpha: 0.8)

  private func read(_ view: UIView) throws -> Node {
    let reader = TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
    return try XCTUnwrap(reader.view(view, at: .zero, context: .init(), collapse: false))
  }

  func testTheGradientOfReactNativeLinearGradientIsTheViewsBackground() throws {
    let view = BVGradientStandIn(frame: frame)
    view.gradient.colors = [clear, dark]
    view.gradient.locations = [0.25, 1]
    view.gradient.startPoint = .zero
    let gradient = try XCTUnwrap(try read(view).style.backgroundGradient)
    XCTAssertTrue(gradient.linear)
    XCTAssertEqual(gradient.stops.map(\.offset), [0.25, 1])
    XCTAssertEqual(gradient.from, .zero)
    XCTAssertEqual(gradient.to, CGPoint(x: 0.5, y: 1))
    XCTAssertTrue(try read(view).children.isEmpty, "there is no placeholder over it")

    // 90 degrees runs from left to right.
    view.gradient.useAngle = true
    view.gradient.angle = 90
    let turned = try XCTUnwrap(try read(view).style.backgroundGradient)
    XCTAssertEqual(turned.from.x, 0, accuracy: 0.001)
    XCTAssertEqual(turned.from.y, 0.5, accuracy: 0.001)
    XCTAssertEqual(turned.to.x, 1, accuracy: 0.001)
  }

  func testTheGradientOfExpoIsTheViewsBackground() throws {
    let view = ExpoGradientStandIn(frame: frame)
    let layer = view.layer as! ExpoGradientLayerStandIn
    layer.colors = [clear, dark, .black]
    let gradient = try XCTUnwrap(try read(view).style.backgroundGradient)
    XCTAssertEqual(gradient.stops.map(\.offset), [0, 0.5, 1])
    XCTAssertEqual(gradient.to, CGPoint(x: 0.5, y: 1))
  }

  func testAGradientWithNoColorsStaysADrawing() throws {
    let node = try read(BVGradientStandIn(frame: frame))
    XCTAssertNil(node.style.backgroundGradient)
    XCTAssertTrue((node.children + [node]).contains { $0.label == "drawing" })
  }
}
