import Foundation

/// Reads one map of settings, which an app loaded from somewhere (specs/api/options.md, "Options from
/// data"). A value of the wrong kind is reported and read as missing. A report names the option and never
/// says what its value was. It is not part of the API for apps: the uploader reads its options with it too.
@_spi(Face)
public final class SettingsReader {
  private let settings: [String: Any]
  /// What stands before the name of an option in a report, such as `sampling.`.
  private let prefix: String
  private let report: (String) -> Void
  private var asked: Set<String> = []

  init(_ settings: [String: Any], prefix: String, report: @escaping (String) -> Void) {
    self.settings = settings
    self.prefix = prefix
    self.report = report
  }

  /// `base` as `change` makes it with the text of a JSON object. What goes wrong is told to `errorHandler`.
  public static func apply<Options>(
    text: String, to base: Options, errorHandler: (@Sendable (any Error) -> Void)?,
    _ change: (SettingsReader) -> Options
  ) -> Options {
    guard let settings = try? JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any]
    else {
      errorHandler?(
        RRMobileError.invalidOption(
          "The settings cannot be read as a JSON object, and are not used."))
      return base
    }
    return apply(settings, to: base, errorHandler: errorHandler, change)
  }

  public static func apply<Options>(
    _ settings: [String: Any], to base: Options, errorHandler: (@Sendable (any Error) -> Void)?,
    _ change: (SettingsReader) -> Options
  ) -> Options {
    change(
      SettingsReader(settings, prefix: "") { errorHandler?(RRMobileError.invalidOption($0)) })
  }

  /// What `take` makes of the value under `name`, which is reported when that is nothing.
  public func read<Value>(_ name: String, _ expected: String, _ take: (Any) -> Value?) -> Value? {
    asked.insert(name)
    guard let value = settings[name], !(value is NSNull) else { return nil }
    let taken = take(value)
    if taken == nil { tell(name, "is not \(expected), and is not used") }
    return taken
  }

  public func bool(_ name: String) -> Bool? { read(name, "true or false") { FaceValues.bool($0) } }

  public func int(_ name: String) -> Int? {
    read(name, "a whole number") { SettingsReader.whole($0) }
  }

  /// One of a few words, each with what it stands for.
  public func word<Value>(_ name: String, _ words: [String: Value]) -> Value? {
    read(name, "one of \(words.keys.sorted().joined(separator: ", "))") {
      ($0 as? String).flatMap { words[$0] }
    }
  }

  /// The settings under `name`, for a reader of their own.
  public func inner(_ name: String) -> SettingsReader? {
    read(name, "a map") { _ in map(name) }
  }

  /// The settings under `name` when they are a map, with no report when they are something else.
  func map(_ name: String) -> SettingsReader? {
    (settings[name] as? [String: Any]).map {
      SettingsReader($0, prefix: "\(prefix)\(name).", report: report)
    }
  }

  /// Every value that is true or false under a name that `key` knows. The others are reported.
  func switches<Key: Hashable>(_ key: (String) -> Key?) -> [Key: Bool] {
    var out: [Key: Bool] = [:]
    for name in settings.keys {
      if let known = key(name), let on = bool(name) { out[known] = on }
    }
    reportOthers()
    return out
  }

  /// What `take` makes of every value, whatever its name is. The others are reported.
  public func every<Value>(_ expected: String, _ take: (Any) -> Value?) -> [String: Value] {
    var out: [String: Value] = [:]
    for name in settings.keys { out[name] = read(name, expected, take) }
    return out
  }

  /// Reports every name that was not asked for: one of `appOnly`, or one that is not known.
  public func reportOthers(appOnly: Set<String> = []) {
    for (name, value) in settings where !asked.contains(name) && !(value is NSNull) {
      tell(
        name,
        "\(appOnly.contains(name) ? "can only be set by the app" : "is not known"), and is not used"
      )
    }
  }

  /// A number without a fraction, whatever its type is.
  static func whole(_ value: Any) -> Int? {
    guard let whole = FaceValues.int(value), Double(whole) == (value as? NSNumber)?.doubleValue
    else { return nil }
    return whole
  }

  /// Reports the option `name`. `problem` says what is wrong with its value, and never what the value is.
  private func tell(_ name: String, _ problem: String) {
    report("The setting \(prefix)\(name) \(problem).")
  }
}

// MARK: Lists

extension SettingsReader {
  func texts(_ name: String) -> [String]? {
    list(name, "a list of texts") { value, _ in value as? String }
  }

  /// Each entry is the text of a pattern, or a map with `pattern` and `flags`.
  func patterns(_ name: String) -> [NSRegularExpression]? {
    list(name, "a list of patterns") { value, at in
      if let pattern = value as? String { return expression(pattern, flags: "", at: at) }
      return expression(value, at: at)
    }
  }

  /// Each entry is an identifier, or a map with `pattern` and `flags`.
  func matchers(_ name: String) -> [IdentifierMatcher]? {
    list(name, "a list of identifiers and patterns") { value, at in
      if let identifier = value as? String { return .exact(identifier) }
      return expression(value, at: at).map { .regex($0) }
    }
  }

  /// A list of which every entry is of the right kind. One with a wrong entry is not used at all: with the
  /// rest of it alone, it could hide less than either the settings or the app asked for.
  private func list<Entry>(
    _ name: String, _ expected: String, _ take: (_ value: Any, _ at: String) -> Entry?
  ) -> [Entry]? {
    read(name, expected) { value in
      guard let given = value as? [Any] else { return nil }
      let taken = given.enumerated().compactMap { take($1, "\(name)[\($0)]") }
      return taken.count == given.count ? taken : nil
    }
  }

  private func expression(_ value: Any, at name: String) -> NSRegularExpression? {
    guard let map = value as? [String: Any], let pattern = map["pattern"] as? String else {
      return nil
    }
    guard let flags = map["flags"], !(flags is NSNull) else {
      return expression(pattern, flags: "", at: name)
    }
    return (flags as? String).flatMap { expression(pattern, flags: $0, at: name) }
  }

  /// A pattern that cannot be read cannot say what is safe to record: one that matches everything takes
  /// its place.
  private func expression(_ pattern: String, flags: String, at name: String)
    -> NSRegularExpression?
  {
    var options: NSRegularExpression.Options = []
    if flags.contains("i") { options.insert(.caseInsensitive) }
    if flags.contains("m") { options.insert(.anchorsMatchLines) }
    if flags.contains("s") { options.insert(.dotMatchesLineSeparators) }
    if let expression = try? NSRegularExpression(pattern: pattern, options: options) {
      return expression
    }
    tell(name, "is not a pattern that can be read here, and matches everything")
    return try? NSRegularExpression(pattern: #"[\s\S]*"#)
  }
}
