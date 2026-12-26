import Foundation

/// The record options that settings hold, over the app's own (specs/api/options.md, "Options from data").
/// A new option that is data gets its line here.
@_spi(Face)
public enum RecordSettings {
  /// What only the app sets, on any platform: code, and what says which app it is.
  private static let appOnly: Set<String> = [
    "emit", "plugins", "errorHandler", "maskInputFn", "maskTextFn", "transformImageUrlFn",
    "emitExecutor", "emitQueue", "appVersion", "appBuild", "webScripts",
  ]

  public static func apply(_ settings: SettingsReader, to base: RecordOptions) -> RecordOptions {
    var options = base
    options.checkoutEveryNth = settings.int("checkoutEveryNth") ?? options.checkoutEveryNth
    options.checkoutEveryNms = settings.int("checkoutEveryNms") ?? options.checkoutEveryNms
    options.maskAllInputs = settings.bool("maskAllInputs") ?? options.maskAllInputs
    if let kinds = settings.inner("maskInputOptions") {
      options.maskInputOptions.merge(kinds.switches(InputKind.init(rawValue:))) { $1 }
    }
    options.maskTextKeywords = settings.texts("maskTextKeywords") ?? options.maskTextKeywords
    options.maskTextPatterns = settings.patterns("maskTextPatterns") ?? options.maskTextPatterns
    options.blockSelector = settings.matchers("blockSelector") ?? options.blockSelector
    options.ignoreSelector = settings.matchers("ignoreSelector") ?? options.ignoreSelector
    options.maskTextSelector = settings.matchers("maskTextSelector") ?? options.maskTextSelector
    options.includePii = settings.bool("includePii") ?? options.includePii
    options.inlineIconSize = settings.int("inlineIconSize") ?? options.inlineIconSize
    options.maxInlineIconLength = settings.int("maxInlineIconLength") ?? options.maxInlineIconLength
    options.maxDrawingLength = settings.int("maxDrawingLength") ?? options.maxDrawingLength
    if let inner = settings.inner("sampling") {
      options.sampling = sampling(inner, over: base.sampling)
    }
    settings.reportOthers(appOnly: appOnly)
    return options
  }

  private static func sampling(_ settings: SettingsReader, over base: Sampling) -> Sampling {
    var sampling = base
    // The outer nil is a setting that is not there, the inner one is `false`: no touch movement.
    let move = settings.read("touchMove", "false or a whole number") { value -> Int?? in
      FaceValues.bool(value) == false ? .some(nil) : SettingsReader.whole(value).map { .some($0) }
    }
    if let move { sampling.touchMove = move }
    sampling.touchMoveCallback = settings.int("touchMoveCallback") ?? sampling.touchMoveCallback
    interactions(settings, &sampling)
    sampling.scroll = settings.int("scroll") ?? sampling.scroll
    sampling.input =
      settings.word("input", ["all": InputSampling.all, "last": .last]) ?? sampling.input
    sampling.mutation = settings.int("mutation") ?? sampling.mutation
    settings.reportOthers()
    return sampling
  }

  private static func interactions(_ settings: SettingsReader, _ sampling: inout Sampling) {
    let name = "touchInteraction"
    let given = settings.read(name, "true, false or a map") { value in
      FaceValues.bool(value) ?? (value is [String: Any] ? true : nil)
    }
    guard let given else { return }
    sampling.touchInteraction = given
    // A map turns single interactions off, so the others are recorded.
    guard let map = settings.map(name) else {
      sampling.touchInteractions = [:]
      return
    }
    sampling.touchInteractions.merge(map.switches(TouchInteraction.init(rawValue:))) { $1 }
  }
}
