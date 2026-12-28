import Foundation
@_spi(Face) import RRMobileRecord

/// The Objective-C face of the uploader, as `RRMobileRecordFace` is the recorder's
/// (specs/platforms/ios.md#for-the-kotlin-multiplatform-sdk; feature spec 014, rules 12 to 14). It is
/// not part of the API for apps and changes without notice.
@_spi(Face)
@objc(RRMobileUploadFace)
public protocol UploaderFace: NSObjectProtocol {
  /// The number of this face. It grows when a call changes in a way an older caller cannot use.
  var face: Int { get }

  /// `RRMobileUpload.version`.
  var version: String { get }

  /// `RRMobileUpload.start`. `options` holds the uploader's options that are data, by their names,
  /// with the recorder's under `record`. `emit` receives each event as a dictionary with `type`,
  /// `data` and `timestamp`, and `error` what the record option `errorHandler` would, as text.
  /// `process` is the caller's event processor, as the recorder's face takes it: it changes what
  /// is sent.
  func start(
    _ options: [String: Any], process: (([String: Any]) -> [String: Any]?)?,
    emit: (([String: Any], Bool, NSNumber?) -> Void)?, error: ((String) -> Void)?
  )

  func stop(_ resetRecordingId: Bool)

  func recordingId() -> String

  func addCustomEvent(_ tag: String, payload: Any?)

  /// `type` is `caption` or `timelineMarker`.
  func addAnnotation(_ type: String, text: String?)

  func addMeta(_ payload: [String: Any])

  func addPageviewMeta(_ payload: [String: Any])
}

/// The one class of the face in this module. A caller finds it by its Objective-C name, makes one with
/// `new` and uses it as a `RRMobileUploadFace`: it then links no symbol of this SDK's.
@_spi(Face)
@objc(RRMobileUploadFaceImpl)
public final class UploaderFaceImpl: NSObject, UploaderFace {
  public static let number = 1

  public override init() { super.init() }

  public var face: Int { UploaderFaceImpl.number }

  public var version: String { RRMobileUpload.version }

  public func start(
    _ options: [String: Any], process: (([String: Any]) -> [String: Any]?)?,
    emit: (([String: Any], Bool, NSNumber?) -> Void)?, error: ((String) -> Void)?
  ) {
    guard Thread.isMainThread else {
      error?(RRMobileUploadError.notOnMainThread.description)
      return
    }
    var options = UploaderFaceImpl.options(options, emit: emit, error: error)
    if let process { options.record.plugins.append(FaceValues.processor(process)) }
    MainActor.assumeIsolated { RRMobileUpload.start(options) }
  }

  public func stop(_ resetRecordingId: Bool) {
    RRMobileUpload.stop(resetRecordingId: resetRecordingId)
  }

  public func recordingId() -> String {
    RRMobileUpload.getRecordingId()
  }

  public func addCustomEvent(_ tag: String, payload: Any?) {
    RRMobileUpload.addCustomEvent(tag, payload: FaceValues.json(payload))
  }

  public func addAnnotation(_ type: String, text: String?) {
    guard let annotation = FaceValues.annotation(type, text: text) else { return }
    RRMobileUpload.addAnnotation(annotation)
  }

  public func addMeta(_ payload: [String: Any]) {
    RRMobileUpload.addMeta(UploaderFaceImpl.meta(payload))
  }

  public func addPageviewMeta(_ payload: [String: Any]) {
    RRMobileUpload.addPageviewMeta(UploaderFaceImpl.meta(payload))
  }

  /// The uploader's options. One the dictionary does not hold, or holds with a value of another kind,
  /// keeps its default.
  public static func options(
    _ map: [String: Any], emit: (([String: Any], Bool, NSNumber?) -> Void)?,
    error: ((String) -> Void)?
  ) -> UploadOptions {
    var options = UploadOptions(
      serverUrl: map["serverUrl"] as? String ?? "",
      publicApiKey: map["publicApiKey"] as? String ?? "",
      record: FaceValues.recordOptions(map["record"] as? [String: Any] ?? [:], error: error)
    )
    if let meta = map["meta"] as? [String: Any] { options.meta = self.meta(meta) }
    if let value = FaceValues.int(map["sessionTimeout"]) { options.sessionTimeout = value }
    if let value = FaceValues.int(map["maxQueueBytes"]) { options.maxQueueBytes = value }
    if let value = FaceValues.int(map["sendInterval"]) { options.sendInterval = value }
    if let value = FaceValues.int(map["maxRetryInterval"]) { options.maxRetryInterval = value }
    if let value = FaceValues.int(map["requestTimeout"]) { options.requestTimeout = value }
    if let value = FaceValues.int(map["maxRequestBytes"]) { options.maxRequestBytes = value }
    if let value = FaceValues.int(map["maxSocketMessageBytes"]) {
      options.maxSocketMessageBytes = value
    }
    if let value = map["compressRequests"] as? Bool { options.compressRequests = value }
    switch map["allowedRedirects"] as? String {
    case "sameHost": options.allowedRedirects = .sameHost
    case "none": options.allowedRedirects = .none
    default: options.allowedRedirects = .any
    }
    if let emit {
      let emit = FaceBlock(emit)
      options.emit = { event, isCheckout, sequenceId in
        emit.block(FaceValues.event(event), isCheckout, sequenceId.map { NSNumber(value: $0) })
      }
    }
    return options
  }

  /// Metadata holds strings, numbers and booleans. Any other value is left out.
  static func meta(_ map: [String: Any]) -> [String: MetaValue] {
    map.compactMapValues { value in
      switch FaceValues.json(value) {
      case .string(let text): return .string(text)
      case .number(let number): return .number(number)
      case .bool(let flag): return .bool(flag)
      default: return nil
      }
    }
  }
}
