import Foundation
import RRMobileRecord

/// A value of a recording's metadata: a string, a number or a boolean (specs/api/uploader.md#addmeta-and-addpageviewmeta).
public enum MetaValue: Sendable, Equatable, ExpressibleByStringLiteral, ExpressibleByIntegerLiteral,
  ExpressibleByFloatLiteral, ExpressibleByBooleanLiteral
{
  case string(String)
  case number(Double)
  case bool(Bool)

  public init(stringLiteral value: String) { self = .string(value) }
  public init(integerLiteral value: Int) { self = .number(Double(value)) }
  public init(floatLiteral value: Double) { self = .number(value) }
  public init(booleanLiteral value: Bool) { self = .bool(value) }

  var json: JSONValue {
    switch self {
    case .string(let value): return .string(value)
    case .number(let value): return .number(value)
    case .bool(let value): return .bool(value)
    }
  }
}

/// Which redirects the uploader follows when the backend answers with one (specs/api/uploader.md#redirects-and-cookies).
public enum AllowedRedirects: Sendable, Equatable {
  /// Every redirect is followed.
  case any
  /// A redirect is followed only to the same scheme, host and port. Any other fails the send.
  case sameHost
  /// No redirect is followed: each fails the send.
  case none
}

/// The options of `RRMobileUpload.start` (specs/api/uploader.md#options).
///
/// `includePii` and `errorHandler` are the recorder's options: set them in `record`. `includePii` also
/// decides what the uploader puts in the recording's metadata, and `errorHandler` also receives the
/// uploader's errors.
public struct UploadOptions: @unchecked Sendable {
  /// Where events are sent, for example `https://host/recordings/{recordingId}/events/ws`.
  /// `{recordingId}` is replaced by the recording ID.
  public var serverUrl: String
  /// The backend's public, write-only key. Sent with every request.
  public var publicApiKey: String
  /// Added to the recording's metadata when the recording starts.
  public var meta: [String: MetaValue]
  /// Milliseconds in the background after which the app's return starts a new recording.
  public var sessionTimeout: Int
  /// The most the queue of unsent events may hold, in bytes of JSON.
  public var maxQueueBytes: Int
  /// Milliseconds an event waits in the queue before the queue is sent. Used only while events go by POST.
  public var sendInterval: Int
  /// The longest wait after requests that failed, in milliseconds. The wait doubles after each one, up to this.
  public var maxRetryInterval: Int
  /// A request with no answer after this many milliseconds has failed.
  public var requestTimeout: Int
  /// The most one request carries, in bytes of JSON. An event that is larger travels alone.
  public var maxRequestBytes: Int
  /// An event of more bytes than this is sent by POST, also while the WebSocket is open.
  public var maxSocketMessageBytes: Int
  /// Compresses the requests sent by POST with gzip. Turn it on when your backend reads them.
  public var compressRequests: Bool
  /// Which redirects are followed.
  public var allowedRedirects: AllowedRedirects
  /// The recorder's options.
  public var record: RecordOptions
  /// Also receives every event of the recorder, after the uploader has numbered it. `sequenceId` is the
  /// event's place in the recording; a `recording-meta` event has none.
  public var emit: (@Sendable (_ event: Event, _ isCheckout: Bool, _ sequenceId: Int64?) -> Void)?

  public init(
    serverUrl: String,
    publicApiKey: String,
    meta: [String: MetaValue] = [:],
    sessionTimeout: Int = 30 * 60 * 1000,
    maxQueueBytes: Int = 10_000_000,
    sendInterval: Int = 5_000,
    maxRetryInterval: Int = 60_000,
    requestTimeout: Int = 30_000,
    maxRequestBytes: Int = 65_000,
    maxSocketMessageBytes: Int = 1_000_000,
    compressRequests: Bool = false,
    allowedRedirects: AllowedRedirects = .any,
    record: RecordOptions = RecordOptions(),
    emit: (@Sendable (_ event: Event, _ isCheckout: Bool, _ sequenceId: Int64?) -> Void)? = nil
  ) {
    self.serverUrl = serverUrl
    self.publicApiKey = publicApiKey
    self.meta = meta
    self.sessionTimeout = sessionTimeout
    self.maxQueueBytes = maxQueueBytes
    self.sendInterval = sendInterval
    self.maxRetryInterval = maxRetryInterval
    self.requestTimeout = requestTimeout
    self.maxRequestBytes = maxRequestBytes
    self.maxSocketMessageBytes = maxSocketMessageBytes
    self.compressRequests = compressRequests
    self.allowedRedirects = allowedRedirects
    self.record = record
    self.emit = emit
  }

  /// `base` with the options that `settings` hold, which an app can load from somewhere and so change
  /// without a release: the text of a JSON object, with the names and values of specs/api/uploader.md, and
  /// the record options under `record`. What the settings do not hold stays as it is in `base`.
  /// `serverUrl`, `publicApiKey` and options that are code are set in `base` only. A setting that cannot be
  /// used is left out and reported to the `errorHandler` of the record options.
  ///
  /// Do not share patterns with your apps on other platforms, in `maskTextPatterns` or in a selector. Each
  /// platform reads them with an engine of its own, so one that works there can fail here, or match
  /// something else. Write the patterns in these settings for iOS, and test them there.
  public static func from(_ settings: String, base: UploadOptions) -> UploadOptions {
    UploadSettings.apply(text: settings, to: base)
  }

  /// `base` with the options that `settings` hold, as a dictionary. Patterns are for one platform here too.
  public static func from(_ settings: [String: Any], base: UploadOptions) -> UploadOptions {
    UploadSettings.apply(settings, to: base)
  }
}

/// What the uploader reports to the record option `errorHandler`.
public enum RRMobileUploadError: Error, Sendable, Equatable, CustomStringConvertible {
  /// `start` was called on a thread that is not the main thread. Nothing was started.
  case notOnMainThread
  /// An option had a value it cannot have, or one that does not fit the backend. A number is replaced by
  /// the option's default, and `compressRequests` is turned off until the next `start`. With any other
  /// option nothing was started.
  case invalidOption(String)
  /// The queue of unsent events is full. Events are dropped until it has been sent.
  case queueFull(maxQueueBytes: Int)

  public var description: String {
    switch self {
    case .notOnMainThread: return "rrmobile uploader: start must be called on the main thread"
    case .invalidOption(let text): return "rrmobile uploader: invalid option: \(text)"
    case .queueFull(let bytes):
      return
        "rrmobile uploader: the upload queue holds \(bytes) bytes. Events are dropped until it has been sent"
    }
  }
}
