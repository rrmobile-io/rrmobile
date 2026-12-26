import XCTest

@testable import RRMobileRecord

/// `RecordOptions.from` (specs/api/options.md, "Options from data").
final class OptionsFromDataTests: XCTestCase {
  func testEveryCaseOfTheSharedList() throws {
    try runSettingsCases(
      "record",
      own: { report in RecordOptions(errorHandler: report) },
      fromMap: { RecordOptions.from($0, base: $1) },
      fromText: { RecordOptions.from($0, base: $1) },
      describe: describe)
  }

  func testWithoutABaseTheDefaultsAreChanged() {
    XCTAssertTrue(RecordOptions.from(#"{"includePii": true}"#).includePii)
    XCTAssertEqual(RecordOptions.from([:]).inlineIconSize, 36)
  }

  func testTheCodeOfTheBaseStays() {
    let base = RecordOptions(maskTextFn: { _, _ in "x" }, emitQueue: .main)
    let options = RecordOptions.from(#"{"includePii": true}"#, base: base)
    XCTAssertNotNil(options.maskTextFn)
    XCTAssertEqual(options.emitQueue, .main)
    XCTAssertFalse(base.includePii)
  }

  func testTextThatIsNestedWithoutEndIsNotUsed() {
    let text = #"{"includePii": true, "a":"# + String(repeating: "[", count: 200_000)
    XCTAssertFalse(RecordOptions.from(text).includePii)
  }

  private func describe(_ options: RecordOptions) -> [String: Any] {
    [
      "checkoutEveryNth": options.checkoutEveryNth ?? NSNull(),
      "checkoutEveryNms": options.checkoutEveryNms ?? NSNull(),
      "maskAllInputs": options.maskAllInputs,
      "maskInputOptions": Dictionary(
        uniqueKeysWithValues: options.maskInputOptions.map { ($0.rawValue, $1) }),
      "maskTextKeywords": options.maskTextKeywords,
      "maskTextPatterns": options.maskTextPatterns.map(written),
      "blockSelector": options.blockSelector.map(written),
      "ignoreSelector": options.ignoreSelector.map(written),
      "maskTextSelector": options.maskTextSelector.map(written),
      "includePii": options.includePii,
      "inlineIconSize": options.inlineIconSize,
      "maxInlineIconLength": options.maxInlineIconLength,
      "maxDrawingLength": options.maxDrawingLength,
      "sampling": describe(options.sampling),
    ]
  }

  private func describe(_ sampling: Sampling) -> [String: Any] {
    let single = Dictionary(
      uniqueKeysWithValues: sampling.touchInteractions.map { ($0.rawValue, $1) })
    let some = sampling.touchInteraction && !single.isEmpty
    return [
      "touchMove": sampling.touchMove ?? false,
      "touchMoveCallback": sampling.touchMoveCallback,
      "touchInteraction": some ? single : sampling.touchInteraction,
      "scroll": sampling.scroll,
      "input": sampling.input == .last ? "last" : "all",
      "mutation": sampling.mutation,
    ]
  }

  private func written(_ matcher: IdentifierMatcher) -> Any {
    switch matcher {
    case .exact(let identifier): return identifier
    case .regex(let expression): return written(expression)
    }
  }

  /// A pattern as the file writes it.
  private func written(_ expression: NSRegularExpression) -> Any {
    let flags: [(NSRegularExpression.Options, String)] = [
      (.caseInsensitive, "i"), (.anchorsMatchLines, "m"), (.dotMatchesLineSeparators, "s"),
    ]
    return [
      "pattern": expression.pattern,
      "flags": flags.filter { expression.options.contains($0.0) }.map(\.1).joined(),
    ]
  }
}
