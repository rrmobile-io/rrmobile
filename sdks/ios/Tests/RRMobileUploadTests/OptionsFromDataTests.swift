import RRMobileRecord
import XCTest

@testable import RRMobileUpload

/// `UploadOptions.from` (specs/api/uploader.md, "Options from data"). The record options have tests of
/// their own.
final class OptionsFromDataTests: XCTestCase {
  func testEveryCaseOfTheSharedList() throws {
    try runSettingsCases(
      "upload",
      own: { report in
        UploadOptions(
          serverUrl: "https://own.example", publicApiKey: "own",
          record: RecordOptions(errorHandler: report))
      },
      fromMap: { UploadOptions.from($0, base: $1) },
      fromText: { UploadOptions.from($0, base: $1) },
      describe: describe)
  }

  private func describe(_ options: UploadOptions) -> [String: Any] {
    XCTAssertEqual(options.serverUrl, "https://own.example")
    XCTAssertEqual(options.publicApiKey, "own")
    let redirects: String
    switch options.allowedRedirects {
    case .any: redirects = "any"
    case .sameHost: redirects = "sameHost"
    case .none: redirects = "none"
    }
    return [
      "meta": options.meta.mapValues { value -> Any in
        switch value {
        case .string(let text): return text
        case .number(let number): return number
        case .bool(let flag): return flag
        }
      },
      "sessionTimeout": options.sessionTimeout,
      "maxQueueBytes": options.maxQueueBytes,
      "sendInterval": options.sendInterval,
      "maxRetryInterval": options.maxRetryInterval,
      "requestTimeout": options.requestTimeout,
      "maxRequestBytes": options.maxRequestBytes,
      "maxSocketMessageBytes": options.maxSocketMessageBytes,
      "compressRequests": options.compressRequests,
      "allowedRedirects": redirects,
      "record": [
        "maskAllInputs": options.record.maskAllInputs,
        "includePii": options.record.includePii,
        "blockSelector": options.record.blockSelector.map { matcher -> String in
          if case .exact(let identifier) = matcher { return identifier }
          return ""
        },
        "sampling": ["scroll": options.record.sampling.scroll],
      ] as [String: Any],
    ]
  }
}
