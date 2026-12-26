import Foundation

/// The options of a recording: what they may hold, and what a guest is told of them.
extension Recorder {
  static func isReserved(_ name: String) -> Bool {
    name.hasPrefix("rrmobile/")
  }

  /// An option with a value it cannot have is replaced by its default, and named (specs/api/recorder.md#errors).
  static func valid(_ given: RecordOptions) -> (RecordOptions, invalid: [String]) {
    var options = given
    var invalid: [String] = []
    let defaults = RecordOptions()
    func checkLimit(_ name: String, _ key: WritableKeyPath<RecordOptions, Int>) {
      guard options[keyPath: key] < 0 else { return }
      invalid.append("\(name) is \(options[keyPath: key])")
      options[keyPath: key] = defaults[keyPath: key]
    }
    checkLimit("inlineIconSize", \.inlineIconSize)
    checkLimit("maxInlineIconLength", \.maxInlineIconLength)
    checkLimit("maxDrawingLength", \.maxDrawingLength)
    if let nth = options.checkoutEveryNth, nth <= 0 {
      invalid.append("checkoutEveryNth is \(nth)")
      options.checkoutEveryNth = nil
    }
    if let nms = options.checkoutEveryNms, nms <= 0 {
      invalid.append("checkoutEveryNms is \(nms)")
      options.checkoutEveryNms = nil
    }
    if let move = options.sampling.touchMove, move < 0 {
      invalid.append("sampling.touchMove is \(move)")
      options.sampling.touchMove = defaults.sampling.touchMove
    }
    func check(_ name: String, _ key: WritableKeyPath<Sampling, Int>) {
      guard options.sampling[keyPath: key] < 0 else { return }
      invalid.append("sampling.\(name) is \(options.sampling[keyPath: key])")
      options.sampling[keyPath: key] = defaults.sampling[keyPath: key]
    }
    check("touchMoveCallback", \.touchMoveCallback)
    check("scroll", \.scroll)
    check("mutation", \.mutation)
    return (options, invalid)
  }

  /// The options that are data, for a guest that joins a recording native code started (rule 30).
  static func guestOptions(_ options: RecordOptions) -> [String: Any] {
    // What a pattern was made with goes with its text, so that a guest matches as the host does:
    // `i` ignores case, `m` matches `^` and `$` at each line, `s` lets `.` match a line's end
    // (specs/platforms/ios.md, A guest, rule 7).
    func flags(_ expression: NSRegularExpression) -> String {
      var flags = ""
      if expression.options.contains(.caseInsensitive) { flags += "i" }
      if expression.options.contains(.anchorsMatchLines) { flags += "m" }
      if expression.options.contains(.dotMatchesLineSeparators) { flags += "s" }
      return flags
    }
    func selectors(_ list: [IdentifierMatcher]) -> [Any] {
      list.map { matcher -> Any in
        switch matcher {
        case .exact(let value): return value
        case .regex(let expression):
          return ["pattern": expression.pattern, "flags": flags(expression)]
        }
      }
    }
    let sampling = options.sampling
    return [
      "maskAllInputs": options.maskAllInputs,
      "maskInputOptions": Dictionary(
        uniqueKeysWithValues: options.maskInputOptions.map { ($0.key.rawValue, $0.value) }),
      "maskTextKeywords": options.maskTextKeywords,
      "maskTextPatterns": options.maskTextPatterns.map(\.pattern),
      "maskTextPatternFlags": options.maskTextPatterns.map(flags),
      "blockSelector": selectors(options.blockSelector),
      "ignoreSelector": selectors(options.ignoreSelector),
      "maskTextSelector": selectors(options.maskTextSelector),
      "inlineIconSize": options.inlineIconSize,
      "maxInlineIconLength": options.maxInlineIconLength,
      "maxDrawingLength": options.maxDrawingLength,
      "includePii": options.includePii,
      "sampling": [
        "touchMove": sampling.touchMove.map { $0 as Any } ?? NSNull(),
        "touchMoveCallback": sampling.touchMoveCallback,
        "touchInteraction": sampling.touchInteraction,
        "touchInteractions": Dictionary(
          uniqueKeysWithValues: sampling.touchInteractions.map { ($0.key.number, $0.value) }),
        "scroll": sampling.scroll,
        "input": sampling.input == .last ? "last" : "all",
        "mutation": sampling.mutation,
      ] as [String: Any],
    ]
  }
}
