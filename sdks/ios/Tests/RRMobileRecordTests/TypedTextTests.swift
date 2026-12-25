import SwiftUI
import UIKit
import XCTest

@testable import RRMobileRecord

/// Nothing in a recording says how wide a typed text is: not the caret, not a selection, and not how
/// far a field has scrolled (specs/platforms/ios.md#inputs, rule 8). Each test types two texts of the
/// same length, one of narrow letters and one of wide ones, and compares what is recorded.
@MainActor
final class TypedTextTests: XCTestCase {
  private static let short = ["iiiiiiii", "mmmmmmmm"]
  private static let long = ["i", "m"].map { String(repeating: $0, count: 120) }

  private var window: UIWindow!

  override func setUp() async throws {
    window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
    window.rootViewController = UIViewController()
    window.makeKeyAndVisible()
  }

  override func tearDown() async throws {
    window.isHidden = true
    window = nil
  }

  private func show(_ view: UIView, height: CGFloat = 34) {
    view.frame = CGRect(x: 20, y: 100, width: 200, height: height)
    window.rootViewController?.view.addSubview(view)
    window.layoutIfNeeded()
  }

  /// UIKit puts the caret and the selection up a moment after the text changes.
  private func settle() async throws {
    try await Task.sleep(nanoseconds: 400_000_000)
  }

  private func read(_ view: UIView) throws -> Node {
    let options = RecordOptions()
    let reader = TreeReader(options: options, ids: IDStore(), pictures: Pictures())
    let node = try XCTUnwrap(
      reader.view(view, at: view.frame.origin, context: .init(), collapse: false))
    Privacy(options: options).apply(to: node)
    return node
  }

  private func all(_ node: Node) -> [Node] {
    [node] + node.children.flatMap(all)
  }

  /// What a recording holds of a view and everything in it, but for the pixels of its pictures.
  private func lines(_ node: Node, depth: Int = 0) -> [String] {
    let own =
      "\(String(repeating: " ", count: depth))\(node.type) \(node.frame) \(node.style) "
      + "\(String(describing: node.contentSize)) \(String(describing: node.scroll)) "
      + "\(node.value ?? "") \(node.text ?? "")"
    return [own] + node.children.flatMap { lines($0, depth: depth + 1) }
  }

  private func record(
    _ text: String, in field: UITextField, selected: Bool = false
  ) async throws -> [String] {
    show(field)
    XCTAssertTrue(field.becomeFirstResponder())
    field.insertText(text)
    if selected { field.selectAll(nil) }
    try await settle()
    let recorded = lines(try read(field))
    field.resignFirstResponder()
    field.removeFromSuperview()
    return recorded
  }

  private func assertSame(
    _ texts: [String], selected: Bool = false, line: UInt = #line, _ field: () -> UITextField
  ) async throws {
    let first = try await record(texts[0], in: field(), selected: selected)
    let second = try await record(texts[1], in: field(), selected: selected)
    XCTAssertEqual(first, second, line: line)
  }

  func testTheCaretIsNotRecorded() async throws {
    try await assertSame(Self.short) { UITextField() }
  }

  func testTheSelectionIsNotRecorded() async throws {
    try await assertSame(Self.short, selected: true) { UITextField() }
    try await assertSame(Self.short, selected: true) { UISearchTextField() }
  }

  func testATextLongerThanItsFieldDoesNotSayHowFarItScrolled() async throws {
    try await assertSame(Self.long) { UITextField() }
  }

  func testAFieldThatIsTypedInIsOneInput() async throws {
    let field = UITextField()
    show(field)
    XCTAssertTrue(field.becomeFirstResponder())
    field.insertText("mmmmmmmm")
    try await settle()
    let node = try read(field)
    XCTAssertEqual(node.type, .input)
    XCTAssertTrue(node.children.isEmpty)
    XCTAssertTrue(node.focused)
  }

  private struct NameField: View {
    @State var name: String
    var body: some View { TextField("Name", text: $name) }
  }

  func testATextFieldOfSwiftUI() async throws {
    var recorded: [[String]] = []
    for text in Self.short {
      // The text is there from the start: with no app around the test, SwiftUI hears of nothing that
      // is typed and takes it back.
      let host = UIHostingController(rootView: NameField(name: text))
      show(host.view)
      try await settle()
      let field = try XCTUnwrap(Self.field(in: host.view))
      XCTAssertTrue(field.becomeFirstResponder())
      try await settle()
      XCTAssertEqual(field.text, text)
      recorded.append(lines(try read(field)))
      field.resignFirstResponder()
      host.view.removeFromSuperview()
    }
    XCTAssertEqual(recorded[0], recorded[1])
  }

  private static func field(in view: UIView) -> UITextField? {
    (view as? UITextField) ?? view.subviews.lazy.compactMap { field(in: $0) }.first
  }

  func testTheSelectionOfATextThatIsOnlyShownIsNotRecorded() async throws {
    let view = UITextView()
    view.isEditable = false
    view.text = "Jane Doe"
    view.rrMask()
    show(view, height: 80)
    let before = lines(try read(view))
    XCTAssertTrue(view.becomeFirstResponder())
    view.selectAll(nil)
    try await settle()
    XCTAssertEqual(lines(try read(view)), before)
  }

  func testTheTokensOfASearchFieldAreRecordedWhileItIsTypedIn() async throws {
    let field = UISearchTextField()
    field.tokens = [UISearchToken(icon: nil, text: "Plant")]
    show(field)
    XCTAssertTrue(field.becomeFirstResponder())
    field.insertText("ii")
    try await settle()
    let node = try read(field)
    let token = try XCTUnwrap(all(node).first { $0.type == .text })
    XCTAssertEqual(token.text, "*****")
    XCTAssertTrue(all(node).allSatisfy { $0.contentSize == nil && $0.scroll == nil })
  }

  func testATokenIsLeftOutOnceItsFieldHasScrolled() async throws {
    try await assertSame(Self.long) {
      let field = UISearchTextField()
      field.tokens = [UISearchToken(icon: nil, text: "Plant")]
      return field
    }
  }
}
