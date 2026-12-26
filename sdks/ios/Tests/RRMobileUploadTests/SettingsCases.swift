import Foundation
import RRMobileUpload
import XCTest

/// Runs the cases of specs/conformance/options-from-data.md for one `call`, `record` or `upload`. Each
/// one is read as a map and as text. `describe` writes options with the names and values of the file.
func runSettingsCases<Options>(
  _ call: String,
  own: (@escaping @Sendable (any Error) -> Void) -> Options,
  fromMap: ([String: Any], Options) -> Options,
  fromText: (String, Options) -> Options,
  describe: (Options) -> [String: Any]
) throws {
  let root = (0..<5).reduce(URL(fileURLWithPath: #filePath)) { url, _ in
    url.deletingLastPathComponent()
  }
  let page = try String(
    contentsOf: root.appendingPathComponent("specs/conformance/options-from-data.md"),
    encoding: .utf8)
  let json = try XCTUnwrap(
    page.components(separatedBy: "```json").last?.components(separatedBy: "\n```").first)
  let file = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any])
  let cases = try XCTUnwrap(file["cases"] as? [[String: Any]]).filter {
    $0["call"] as? String == call
  }
  XCTAssertFalse(cases.isEmpty)
  for one in cases {
    let name = try XCTUnwrap(one["name"] as? String)
    let reports = Reports()
    let base = fromMap(one["base"] as? [String: Any] ?? [:], own { reports.add($0) })
    XCTAssertEqual(reports.take(), [], "\(name): the base")

    let settings = one["settings"] as? [String: Any]
    let text = try settings.map {
      String(decoding: try JSONSerialization.data(withJSONObject: $0), as: UTF8.self)
    }
    let expected = over(describe(base), try XCTUnwrap(one["options"] as? [String: Any]))
    for asText in settings == nil ? [true] : [false, true] {
      let options =
        asText
        ? fromText(try XCTUnwrap(text ?? one["text"] as? String), base)
        : fromMap(settings ?? [:], base)
      XCTAssertEqual(describe(options) as NSDictionary, expected as NSDictionary, name)
      let told = reports.take()
      XCTAssertEqual(
        told.map(nameIn).sorted(), try XCTUnwrap(one["reports"] as? [String]).sorted(), name)
      XCTAssertFalse(told.contains { $0.contains("secret") }, "\(name): a value is quoted")
    }
  }
}

/// What the error handler was told.
private final class Reports: @unchecked Sendable {
  private var texts: [String] = []
  func add(_ error: any Error) { texts.append(String(describing: error)) }
  func take() -> [String] {
    defer { texts = [] }
    return texts
  }
}

/// A report says "The setting <name>", or "The settings" when none of them can be read.
private func nameIn(_ report: String) -> String {
  guard let range = report.range(of: "The setting ") else { return "settings" }
  return String(report[range.upperBound...].prefix { $0 != " " })
}

/// `change` over `base`: the maps `sampling` and `record` key by key, and every other value whole.
private func over(_ base: [String: Any], _ change: [String: Any]) -> [String: Any] {
  base.merging(change) { old, new in
    guard let old = old as? [String: Any], let new = new as? [String: Any],
      old["scroll"] != nil || old["includePii"] != nil
    else { return new }
    return over(old, new)
  }
}
