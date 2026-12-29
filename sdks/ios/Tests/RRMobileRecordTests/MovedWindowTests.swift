import UIKit
import XCTest

@testable import RRMobileRecord

/// An app that makes room for the keyboard by moving its window, and other windows that are not at the
/// corner of the screen (specs/platforms/ios.md#window-size).
@MainActor
final class MovedWindowTests: XCTestCase {
  private var windows: [UIWindow] = []

  override func tearDown() async throws {
    await MainActor.run {
      for window in windows { window.isHidden = true }
      windows = []
    }
  }

  /// A window with a label 40 points high at `top`.
  private func window(_ frame: CGRect, label: String, at top: CGFloat) -> UIWindow {
    let window = UIWindow(frame: frame)
    let text = UILabel(frame: CGRect(x: 20, y: top, width: 100, height: 40))
    text.text = label
    window.addSubview(text)
    window.isHidden = false
    windows.append(window)
    return window
  }

  /// The app's window, as large as the screen.
  private func app() -> UIWindow { window(UIScreen.main.bounds, label: "Field", at: 700) }

  /// Where the box of the text `text` ends up in the recording, with the moves of all it is in.
  private func top(of text: String, in node: Node, from y: CGFloat = 0) -> CGFloat? {
    let y = y + node.frame.minY
    if node.text == text { return y }
    for child in node.children {
      if let found = top(of: text, in: child, from: y) { return found }
    }
    return nil
  }

  private func read(_ key: UIWindow) throws -> Node {
    try TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures()).read(
      key: key, windows: windows)
  }

  private var keyboard: CGRect {
    let screen = UIScreen.main.bounds
    return CGRect(x: 0, y: screen.height - 336, width: screen.width, height: 336)
  }

  /// Moves the app's window up in one way, and checks all that is measured from it.
  private func check(_ way: String, _ move: (UIWindow) -> Void) throws {
    for window in windows { window.isHidden = true }
    windows = []
    let app = app()
    let still = try XCTUnwrap(top(of: "Field", in: read(app)), way)
    let banner = window(CGRect(x: 0, y: 50, width: 200, height: 60), label: "Banner", at: 0)
    let bannerBefore = try XCTUnwrap(top(of: "Banner", in: read(app)), way)
    move(app)
    let root = try read(app)
    XCTAssertEqual(root.frame, UIScreen.main.bounds, way)
    XCTAssertEqual(try XCTUnwrap(top(of: "Field", in: root)), still - 250, accuracy: 0.5, way)
    XCTAssertEqual(try XCTUnwrap(top(of: "Banner", in: root)), bannerBefore, accuracy: 0.5, way)
    XCTAssertEqual(WindowPlace.height(coveredBy: keyboard, of: app), 336, accuracy: 0.5, way)

    // A finger on the label's corner, given in the window as UIKit gives it.
    let area = WindowPlace.area(of: app)
    let field = WindowPlace.point(CGPoint(x: 20, y: 700), of: app)
    XCTAssertEqual(field.x - area.x, 20, accuracy: 0.5, way)
    XCTAssertEqual(field.y - area.y, 450, accuracy: 0.5, way)
    let onBanner = WindowPlace.point(CGPoint(x: 20, y: 0), of: banner)
    XCTAssertEqual(onBanner.y - area.y, 50, accuracy: 0.5, way)
  }

  func testAWindowMovedByItsFrame() throws {
    try check("frame") { $0.frame.origin.y -= 250 }
  }

  func testAWindowMovedByItsTransform() throws {
    try check("transform") { $0.transform = CGAffineTransform(translationX: 0, y: -250) }
  }

  func testAWindowMovedByItsBounds() throws {
    try check("bounds") { $0.bounds.origin.y += 250 }
  }

  /// A window that slides in with a transform is moved once.
  func testAnotherWindowMovedByItsTransform() throws {
    let app = app()
    let banner = window(CGRect(x: 0, y: 50, width: 200, height: 60), label: "Banner", at: 0)
    let before = try XCTUnwrap(top(of: "Banner", in: read(app)))
    banner.transform = CGAffineTransform(translationX: 0, y: 100)
    XCTAssertEqual(
      try XCTUnwrap(top(of: "Banner", in: read(app))), before + 100, accuracy: 0.5)
    XCTAssertEqual(WindowPlace.point(.zero, of: banner).y, 150, accuracy: 0.5)
  }

  /// A finger in a window that is made smaller is where the window shows it.
  func testAPointInAScaledWindow() {
    let app = app()
    app.transform = CGAffineTransform(scaleX: 0.5, y: 0.5)
    let screen = UIScreen.main.bounds
    let corner = WindowPlace.point(.zero, of: app)
    XCTAssertEqual(corner.x, screen.width / 4, accuracy: 0.5)
    XCTAssertEqual(corner.y, screen.height / 4, accuracy: 0.5)
    let middle = WindowPlace.point(CGPoint(x: screen.midX, y: screen.midY), of: app)
    XCTAssertEqual(middle.x, screen.midX, accuracy: 0.5)
    XCTAssertEqual(middle.y, screen.midY, accuracy: 0.5)
  }

  /// A key window that takes a part of the screen is the area of the recording, wherever it is.
  func testAKeyWindowSmallerThanTheScreen() throws {
    let small = window(CGRect(x: 30, y: 400, width: 200, height: 300), label: "Small", at: 10)
    let alone = try XCTUnwrap(top(of: "Small", in: read(small)))
    XCTAssertLessThan(alone, 60)
    XCTAssertEqual(WindowPlace.area(of: small), CGPoint(x: 30, y: 400))
    let screen = UIScreen.main.bounds
    XCTAssertEqual(
      WindowPlace.height(coveredBy: keyboard, of: small),
      max(0, 700 - (screen.height - 336)), accuracy: 0.5)
  }
}
