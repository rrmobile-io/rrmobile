import Foundation
import os

/// A block of the caller's, which this SDK calls on its own queue.
@_spi(Face)
public final class FaceBlock<Block>: @unchecked Sendable {
  public let block: Block

  public init(_ block: Block) { self.block = block }
}

/// Turns what crosses the face into this SDK's types and back.
@_spi(Face)
public enum FaceValues {
  /// A value of Objective-C's as JSON. A value that JSON has no form for is `null`.
  public static func json(_ value: Any?) -> JSONValue {
    switch value {
    case let text as String:
      return .string(text)
    case let number as NSNumber:
      return isBool(number) ? .bool(number.boolValue) : .number(number.doubleValue)
    case let list as [Any]:
      return .array(list.map { json($0) })
    case let map as [String: Any]:
      return .object(map.mapValues { json($0) })
    default:
      return .null
    }
  }

  /// JSON as a value of Objective-C's. A whole number is an integer, and `null` is `NSNull`.
  public static func object(_ value: JSONValue) -> Any {
    switch value {
    case .string(let text): return text
    case .number(let number):
      if let whole = JSONValue.whole(number) { return NSNumber(value: whole) }
      return NSNumber(value: number)
    case .bool(let flag): return NSNumber(value: flag)
    case .array(let values): return values.map { object($0) }
    case .object(let values): return values.mapValues { object($0) }
    case .null: return NSNull()
    }
  }

  /// The options a guest is handed, with keys that Objective-C's callers can all read: a dictionary
  /// whose keys are numbers gets their text as keys.
  public static func objects(_ map: [String: Any]) -> [String: Any] {
    map.mapValues { value in
      if let inner = value as? [String: Any] { return objects(inner) }
      if let numbered = value as? [Int: Any] {
        return Dictionary(uniqueKeysWithValues: numbered.map { (String($0.key), $0.value) })
          as [String: Any]
      }
      return value
    }
  }

  public static func event(_ event: Event) -> [String: Any] {
    [
      "type": NSNumber(value: event.type), "data": object(event.data),
      "timestamp": NSNumber(value: event.timestamp),
    ]
  }

  /// An event that crossed back as a dictionary, or nil when it is none: it has no whole `type`,
  /// no whole `timestamp`, or no `data` that is a dictionary.
  public static func event(_ map: [String: Any]) -> Event? {
    guard let type = int(map["type"]), let timestamp = map["timestamp"] as? NSNumber,
      !isBool(timestamp),
      let data = map["data"] as? [String: Any]
    else { return nil }
    return Event(type: type, data: json(data), timestamp: timestamp.int64Value)
  }

  /// The caller's event processor as a record plugin (specs/api/plugins.md#event-processor). The
  /// block gets each event as a dictionary and returns the event to deliver, or nil to keep the one
  /// it was given. What it returns that is no event is reported, and the event is kept.
  public static func processor(_ block: @escaping ([String: Any]) -> [String: Any]?) -> RecordPlugin
  {
    let process = FaceBlock(block)
    return RecordPlugin(
      name: processorName,
      eventProcessor: { given in
        guard let changed = process.block(event(given)) else { return given }
        guard let processed = event(changed) else {
          throw RRMobileError.invalidOption(
            "an event processor returned something that is no event")
        }
        return processed
      })
  }

  /// The name of the plugin that holds the caller's event processor. It emits no event of its own.
  public static let processorName = "rrmobile-face"

  public static func annotation(_ type: String, text: String?) -> Annotation? {
    switch type {
    case "caption": return .caption(text)
    case "timelineMarker": return .timelineMarker(text ?? "")
    default: return nil
    }
  }

  public static func webViewOptions(_ map: [String: Any]) -> WebViewOptions {
    WebViewOptions(
      allowedOrigins: map["allowedOrigins"] as? [String] ?? [],
      scriptUrl: map["scriptUrl"] as? String,
      scriptIntegrity: map["scriptIntegrity"] as? String,
      keepDataUrls: bool(map["keepDataUrls"]) ?? false
    )
  }

  /// The record options that are data. An option the dictionary does not hold, or holds with a value of
  /// another kind, keeps its default. A pattern that `NSRegularExpression` does not take cannot say what is
  /// safe to record: in its place stands one that matches everything, and it is reported to `error` and
  /// written to the log (feature spec 014, rule 32). `error` becomes the `errorHandler`.
  public static func recordOptions(_ map: [String: Any], error: ((String) -> Void)?)
    -> RecordOptions
  {
    var options = RecordOptions()
    if let error {
      let report = FaceBlock(error)
      options.errorHandler = { failure in report.block(String(describing: failure)) }
    }
    options.checkoutEveryNth = int(map["checkoutEveryNth"])
    options.checkoutEveryNms = int(map["checkoutEveryNms"])
    if let sampling = map["sampling"] as? [String: Any] {
      options.sampling = self.sampling(sampling)
    }
    if let value = bool(map["maskAllInputs"]) { options.maskAllInputs = value }
    if let kinds = map["maskInputOptions"] as? [String: Any] {
      for (name, value) in kinds {
        if let kind = InputKind(rawValue: name), let masked = bool(value) {
          options.maskInputOptions[kind] = masked
        }
      }
    }
    if let keywords = map["maskTextKeywords"] as? [String] { options.maskTextKeywords = keywords }
    if let patterns = map["maskTextPatterns"] as? [Any] {
      options.maskTextPatterns = patterns.enumerated().compactMap { index, pattern in
        expression(pattern, option: "maskTextPatterns[\(index)]", error: error)
      }
    }
    if let selector = map["blockSelector"] as? [Any] {
      options.blockSelector = matchers(selector, option: "blockSelector", error: error)
    }
    if let selector = map["ignoreSelector"] as? [Any] {
      options.ignoreSelector = matchers(selector, option: "ignoreSelector", error: error)
    }
    if let selector = map["maskTextSelector"] as? [Any] {
      options.maskTextSelector = matchers(selector, option: "maskTextSelector", error: error)
    }
    if let value = bool(map["includePii"]) { options.includePii = value }
    if let value = int(map["inlineIconSize"]) { options.inlineIconSize = value }
    if let value = int(map["maxInlineIconLength"]) { options.maxInlineIconLength = value }
    if let value = int(map["maxDrawingLength"]) { options.maxDrawingLength = value }
    return options
  }

  private static func sampling(_ map: [String: Any]) -> Sampling {
    var sampling = Sampling()
    // `NSNull` records no touch movement. A missing key keeps the default.
    if map["touchMove"] is NSNull {
      sampling.touchMove = nil
    } else if let value = int(map["touchMove"]) {
      sampling.touchMove = value
    }
    if let value = int(map["touchMoveCallback"]) { sampling.touchMoveCallback = value }
    if let value = bool(map["touchInteraction"]) { sampling.touchInteraction = value }
    if let interactions = map["touchInteractions"] as? [String: Any] {
      for (name, value) in interactions {
        if let interaction = TouchInteraction(rawValue: name), let on = bool(value) {
          sampling.touchInteractions[interaction] = on
        }
      }
    }
    if let value = int(map["scroll"]) { sampling.scroll = value }
    if let value = map["input"] as? String { sampling.input = value == "last" ? .last : .all }
    if let value = int(map["mutation"]) { sampling.mutation = value }
    return sampling
  }

  /// A string is matched whole. A regular expression is a dictionary with `pattern` and `flags`.
  private static func matchers(_ values: [Any], option: String, error: ((String) -> Void)?)
    -> [IdentifierMatcher]
  {
    values.enumerated().compactMap { index, value in
      if let text = value as? String { return .exact(text) }
      return expression(value, option: "\(option)[\(index)]", error: error).map { .regex($0) }
    }
  }

  /// `flags` holds `i` for a pattern that ignores case, `m` for one whose `^` and `$` match at each line and
  /// `s` for one whose `.` matches a line's end.
  private static func expression(_ value: Any, option: String, error report: ((String) -> Void)?)
    -> NSRegularExpression?
  {
    guard let map = value as? [String: Any], let pattern = map["pattern"] as? String else {
      return nil
    }
    let flags = map["flags"] as? String ?? ""
    var options: NSRegularExpression.Options = []
    if flags.contains("i") { options.insert(.caseInsensitive) }
    if flags.contains("m") { options.insert(.anchorsMatchLines) }
    if flags.contains("s") { options.insert(.dotMatchesLineSeparators) }
    guard let expression = try? NSRegularExpression(pattern: pattern, options: options) else {
      // The pattern itself is not written out: it can say what an app looks for. A pattern
      // that matches every text, the empty one too, stands in its place.
      let problem =
        "\(option) is a pattern that NSRegularExpression does not take. For native content it matches everything, until the pattern is one the system takes"
      log.error("\(problem, privacy: .public)")
      report?(RRMobileError.invalidOption(problem).description)
      return try? NSRegularExpression(pattern: everything)
    }
    return expression
  }

  /// Matches every text: any characters, line ends too, and none at all.
  static let everything = "(?s).*"

  private static let log = Logger(subsystem: "io.rrmobile", category: "recorder")

  public static func int(_ value: Any?) -> Int? {
    guard let number = value as? NSNumber, !isBool(number) else { return nil }
    let double = number.doubleValue
    guard double.isFinite, abs(double) < 9_007_199_254_740_992 else { return nil }
    return Int(double)
  }

  public static func bool(_ value: Any?) -> Bool? {
    guard let number = value as? NSNumber, isBool(number) else { return nil }
    return number.boolValue
  }

  /// True for a number that stands for a boolean: Foundation's own, and one another runtime made with
  /// the type of `BOOL`.
  public static func isBool(_ number: NSNumber) -> Bool {
    if CFGetTypeID(number) == CFBooleanGetTypeID() { return true }
    let type = String(cString: number.objCType)
    return type == "c" || type == "B"
  }
}
