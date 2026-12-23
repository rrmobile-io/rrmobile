import Foundation
import WebKit

/// The Objective-C face of the recorder (specs/platforms/ios.md#for-the-kotlin-multiplatform-sdk;
/// feature spec 014, rules 12 to 14). Kotlin on iOS can call Objective-C and not Swift, so rrmobile's
/// Kotlin Multiplatform SDK reaches this SDK through it. It is not part of the API for apps: it is
/// behind `@_spi(Face)`, an app that imports the module does not see it, and it changes without notice.
///
/// Each call does what the Swift call of the same name does and adds no behavior. Options and events
/// cross as the collections Objective-C has: dictionaries, arrays, strings and numbers.
@_spi(Face)
@objc(RRMobileRecorderFace)
public protocol RecorderFace: NSObjectProtocol {
    /// The number of this face. It grows when a call changes in a way an older caller cannot use.
    var face: Int { get }

    /// `RRMobile.version`.
    var version: String { get }

    /// `RRMobile.record`. `options` holds the options that are data, by their names. `emit` receives each
    /// event as a dictionary with `type`, `data` and `timestamp`, and `error` what `errorHandler` would,
    /// as text. Returns what stops the recording, or nil when none was started.
    func record(
        _ options: [String: Any], emit: @escaping ([String: Any], Bool) -> Void, error: ((String) -> Void)?
    ) -> (() -> Void)?

    func setScreenName(_ name: String)

    func addCustomEvent(_ tag: String, payload: Any?)

    /// `type` is `caption` or `timelineMarker`.
    func addAnnotation(_ type: String, text: String?)

    func takeFullSnapshot(_ isCheckout: Bool)

    /// `RRMobile.recordWebView`. `webView` is a `WKWebView`. Returns what stops recording its pages.
    func recordWebView(_ webView: Any, options: [String: Any]) -> () -> Void
}

/// The one class of the face in this module. A caller finds it by its Objective-C name, makes one with
/// `new` and uses it as a `RRMobileRecorderFace`: it then links no symbol of this SDK's.
@_spi(Face)
@objc(RRMobileRecorderFaceImpl)
public final class RecorderFaceImpl: NSObject, RecorderFace {
    public static let number = 1

    public override init() { super.init() }

    public var face: Int { RecorderFaceImpl.number }

    public var version: String { RRMobile.version }

    public func record(
        _ options: [String: Any], emit: @escaping ([String: Any], Bool) -> Void, error: ((String) -> Void)?
    ) -> (() -> Void)? {
        guard Thread.isMainThread else {
            error?(RRMobileError.notOnMainThread.description)
            return nil
        }
        let emit = FaceBlock(emit)
        let options = FaceValues.recordOptions(options, error: error)
        let handle = MainActor.assumeIsolated {
            RRMobile.record(options) { event, isCheckout in emit.block(FaceValues.event(event), isCheckout) }
        }
        // No recording was started, as when one is active already: the error was reported.
        guard handle.token != 0 else { return nil }
        return { handle.stop() }
    }

    public func setScreenName(_ name: String) {
        RRMobile.setScreenName(name)
    }

    public func addCustomEvent(_ tag: String, payload: Any?) {
        RRMobile.addCustomEvent(tag, payload: FaceValues.json(payload))
    }

    public func addAnnotation(_ type: String, text: String?) {
        guard let annotation = FaceValues.annotation(type, text: text) else { return }
        RRMobile.addAnnotation(annotation)
    }

    public func takeFullSnapshot(_ isCheckout: Bool) {
        RRMobile.takeFullSnapshot(isCheckout: isCheckout)
    }

    public func recordWebView(_ webView: Any, options: [String: Any]) -> () -> Void {
        guard let webView = webView as? WKWebView else { return {} }
        let options = FaceValues.webViewOptions(options)
        let record: @MainActor () -> WebViewHandle = { RRMobile.recordWebView(webView, options: options) }
        let handle = Thread.isMainThread
            ? MainActor.assumeIsolated(record)
            : DispatchQueue.main.sync { MainActor.assumeIsolated(record) }
        return { handle.stop() }
    }
}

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

    public static func event(_ event: Event) -> [String: Any] {
        ["type": NSNumber(value: event.type), "data": object(event.data), "timestamp": NSNumber(value: event.timestamp)]
    }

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
    /// another kind, keeps its default. A pattern that `NSRegularExpression` does not take is reported to
    /// `error` and left out (feature spec 014, rule 32). `error` becomes the `errorHandler`.
    public static func recordOptions(_ map: [String: Any], error: ((String) -> Void)?) -> RecordOptions {
        var options = RecordOptions()
        if let error {
            let report = FaceBlock(error)
            options.errorHandler = { failure in report.block(String(describing: failure)) }
        }
        options.checkoutEveryNth = int(map["checkoutEveryNth"])
        options.checkoutEveryNms = int(map["checkoutEveryNms"])
        if let sampling = map["sampling"] as? [String: Any] { options.sampling = self.sampling(sampling) }
        if let value = bool(map["maskAllInputs"]) { options.maskAllInputs = value }
        if let kinds = map["maskInputOptions"] as? [String: Any] {
            for (name, value) in kinds {
                if let kind = InputKind(rawValue: name), let masked = bool(value) { options.maskInputOptions[kind] = masked }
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
        return options
    }

    private static func sampling(_ map: [String: Any]) -> Sampling {
        var sampling = Sampling()
        // `NSNull` records no touch movement. A missing key keeps the default.
        if map["touchMove"] is NSNull { sampling.touchMove = nil } else if let value = int(map["touchMove"]) { sampling.touchMove = value }
        if let value = int(map["touchMoveCallback"]) { sampling.touchMoveCallback = value }
        if let value = bool(map["touchInteraction"]) { sampling.touchInteraction = value }
        if let interactions = map["touchInteractions"] as? [String: Any] {
            for (name, value) in interactions {
                if let interaction = TouchInteraction(rawValue: name), let on = bool(value) { sampling.touchInteractions[interaction] = on }
            }
        }
        if let value = int(map["scroll"]) { sampling.scroll = value }
        if let value = map["input"] as? String { sampling.input = value == "last" ? .last : .all }
        if let value = int(map["mutation"]) { sampling.mutation = value }
        return sampling
    }

    /// A string is matched whole. A regular expression is a dictionary with `pattern` and `flags`.
    private static func matchers(_ values: [Any], option: String, error: ((String) -> Void)?) -> [IdentifierMatcher] {
        values.enumerated().compactMap { index, value in
            if let text = value as? String { return .exact(text) }
            return expression(value, option: "\(option)[\(index)]", error: error).map { .regex($0) }
        }
    }

    /// `flags` holds `i` for a pattern that ignores case and `m` for one whose `^` and `$` match at each line.
    private static func expression(_ value: Any, option: String, error report: ((String) -> Void)?) -> NSRegularExpression? {
        guard let map = value as? [String: Any], let pattern = map["pattern"] as? String else { return nil }
        let flags = map["flags"] as? String ?? ""
        var options: NSRegularExpression.Options = []
        if flags.contains("i") { options.insert(.caseInsensitive) }
        if flags.contains("m") { options.insert(.anchorsMatchLines) }
        guard let expression = try? NSRegularExpression(pattern: pattern, options: options) else {
            // The pattern itself is not written out: it can say what an app looks for.
            report?(RRMobileError.invalidOption("\(option) is a pattern that NSRegularExpression does not take. It is left out").description)
            return nil
        }
        return expression
    }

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
