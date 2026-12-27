import ObjectiveC
import SwiftUI
import UIKit
import XCTest

@testable import RRMobileRecord

/// Which classes are the app's own and which are Apple's, for classes that no file on disk holds: a
/// language such as Kotlin, and key-value observing, make them while the app runs.
final class ClassOwnerTests: XCTestCase {
  private final class Drawn: UIView {
    @objc dynamic var level = 0
    override func draw(_ rect: CGRect) {
      UIColor.red.setFill()
      UIRectFill(rect)
    }
  }

  /// A subclass of `UIView` made here and now, whose `draw(_:)` is code of the app's.
  private static let made: UIView.Type = {
    let made: AnyClass = objc_allocateClassPair(UIView.self, "RRMadeWhileRunning", 0)!
    let draw = class_getInstanceMethod(Drawn.self, #selector(UIView.draw(_:)))!
    class_addMethod(
      made, #selector(UIView.draw(_:)), method_getImplementation(draw), method_getTypeEncoding(draw)
    )
    objc_registerClassPair(made)
    return made as! UIView.Type
  }()

  private func read(_ view: UIView) throws -> Node {
    let reader = TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
    return try XCTUnwrap(reader.view(view, at: .zero, context: .init(), collapse: false))
  }

  func testAViewOfAClassMadeWhileTheAppRunsDrawsItself() throws {
    let view = Self.made.init(frame: CGRect(x: 0, y: 0, width: 40, height: 20))
    view.backgroundColor = .white
    let label = UILabel(frame: CGRect(x: 0, y: 0, width: 40, height: 20))
    label.text = "In front"
    view.addSubview(label)
    let node = try read(view)
    XCTAssertEqual(node.type, .view)
    XCTAssertEqual(node.style.backgroundColor, "#ffffff")
    XCTAssertEqual(node.children.map(\.type), [.placeholder, .text])
    XCTAssertEqual(node.children.first?.label, "drawing")
    XCTAssertEqual(node.children.first?.frame, view.bounds)
  }

  func testTheLayersOfAViewOfAClassMadeWhileTheAppRunsAreRead() throws {
    let view = Self.made.init(frame: CGRect(x: 0, y: 0, width: 40, height: 20))
    let layer = CAGradientLayer()
    layer.frame = view.bounds
    layer.colors = [UIColor.red.cgColor, UIColor.blue.cgColor]
    view.layer.addSublayer(layer)
    XCTAssertTrue(try read(view).children.contains { $0.style.backgroundGradient != nil })
  }

  func testAnObservedViewIsWhatItWas() throws {
    let label = UILabel()
    let drawn = Drawn(frame: CGRect(x: 0, y: 0, width: 40, height: 20))
    let watching = [
      label.observe(\.text) { _, _ in }, drawn.observe(\.level) { _, _ in },
    ]
    defer { for one in watching { one.invalidate() } }
    let classes = try [label, drawn].map { try XCTUnwrap(object_getClass($0)) }
    XCTAssertTrue(classes.allSatisfy { NSStringFromClass($0).contains("NSKVONotifying_") })
    XCTAssertEqual(classes.map(Layers.isApples), [true, false])
    XCTAssertEqual(try read(drawn).children.first?.label, "drawing")
  }

  func testClassesOfTheSystemStayApples() {
    let hosting = UIHostingController(rootView: Text("Hello")).view!
    for view in [hosting, UISlider(), UITextView(), UIView()] {
      XCTAssertTrue(Layers.isApples(type(of: view)), "\(type(of: view))")
    }
    XCTAssertFalse(Layers.isApples(Drawn.self))
  }
}
