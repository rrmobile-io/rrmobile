import Foundation
@_spi(Face) import RRMobileRecord

/// The uploader's options that settings hold, over the app's own (specs/api/uploader.md, "Options from
/// data"). A new option that is data gets its line here.
enum UploadSettings {
  /// What only the app sets, on any platform: where recordings go, code, and what says which app it is.
  private static let appOnly: Set<String> = [
    "serverUrl", "publicApiKey", "emit", "domain", "visitor",
  ]
  private static let redirects: [String: AllowedRedirects] = [
    "any": .any, "sameHost": .sameHost, "none": .none,
  ]

  static func apply(text: String, to base: UploadOptions) -> UploadOptions {
    SettingsReader.apply(text: text, to: base, errorHandler: base.record.errorHandler) {
      apply($0, over: base)
    }
  }

  static func apply(_ settings: [String: Any], to base: UploadOptions) -> UploadOptions {
    SettingsReader.apply(settings, to: base, errorHandler: base.record.errorHandler) {
      apply($0, over: base)
    }
  }

  private static func apply(_ settings: SettingsReader, over base: UploadOptions) -> UploadOptions {
    var options = base
    if let meta = settings.inner("meta") { options.meta.merge(metadata(meta)) { $1 } }
    options.sessionTimeout = settings.int("sessionTimeout") ?? options.sessionTimeout
    options.maxQueueBytes = settings.int("maxQueueBytes") ?? options.maxQueueBytes
    options.sendInterval = settings.int("sendInterval") ?? options.sendInterval
    options.maxRetryInterval = settings.int("maxRetryInterval") ?? options.maxRetryInterval
    options.requestTimeout = settings.int("requestTimeout") ?? options.requestTimeout
    options.maxRequestBytes = settings.int("maxRequestBytes") ?? options.maxRequestBytes
    options.maxSocketMessageBytes =
      settings.int("maxSocketMessageBytes") ?? options.maxSocketMessageBytes
    options.compressRequests = settings.bool("compressRequests") ?? options.compressRequests
    options.allowedRedirects =
      settings.word("allowedRedirects", redirects) ?? options.allowedRedirects
    if let inner = settings.inner("record") {
      options.record = RecordSettings.apply(inner, to: base.record)
    }
    settings.reportOthers(appOnly: appOnly)
    return options
  }

  private static func metadata(_ settings: SettingsReader) -> [String: MetaValue] {
    settings.every("a text, a number, true or false") { value in
      if case .number(let number) = FaceValues.json(value), !number.isFinite { return nil }
      return UploaderFaceImpl.meta(["": value])[""]
    }
  }
}
