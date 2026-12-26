import Foundation
import RRMobileRecord

/// Reads the JSON that `src/options.ts` writes into the iOS SDK's `RecordOptions`, and the JSON of a
/// payload into a `JSONValue`. The uploader's pod reads its `record` options with the same code.
///
/// JavaScript has already left out a value of the wrong type (specs/platforms/react-native.md,
/// "Options in TypeScript", rule 3). What is left to report here is a pattern iOS cannot read, which
/// matches everything (rule 1); ranges, such as a negative number, are checked by the SDK itself.
public enum RRMobileRNOptions {
    /// The options of the recording `recording`. Each problem is passed to `report`, and the value is
    /// left out, so the SDK's default is used. `errorHandler` is not set: the caller sets it.
    public static func recordOptions(
        json: String,
        recording: Int,
        report: (String) -> Void
    ) -> RecordOptions {
        guard let object = jsonObject(json) as? [String: Any] else {
            report("rrmobile: the record options could not be read; the defaults are used.")
            return RecordOptions()
        }
        return recordOptions(object, recording: recording, report: report)
    }

    /// The options of the recording `recording`, from the object JSON was read into.
    public static func recordOptions(
        _ object: [String: Any],
        recording: Int,
        report: (String) -> Void
    ) -> RecordOptions {
        var options = RecordOptions()

        if let value = int(object["checkoutEveryNth"]) { options.checkoutEveryNth = value }
        if let value = int(object["checkoutEveryNms"]) { options.checkoutEveryNms = value }
        if let value = int(object["inlineIconSize"]) { options.inlineIconSize = value }
        if let value = int(object["maxInlineIconLength"]) { options.maxInlineIconLength = value }
        if let value = int(object["maxDrawingLength"]) { options.maxDrawingLength = value }
        if let value = bool(object["maskAllInputs"]) { options.maskAllInputs = value }
        if let value = bool(object["includePii"]) { options.includePii = value }

        if let kinds = object["maskInputOptions"] as? [String: Any] {
            var map: [InputKind: Bool] = [:]
            for (name, on) in kinds {
                if let kind = InputKind(rawValue: name), let on = bool(on) { map[kind] = on }
            }
            options.maskInputOptions = map
        }

        if let names = object["imageUrlParamsToRemove"] as? [Any] {
            let list = names.compactMap { $0 as? String }
            if !list.isEmpty {
                options.transformImageUrlFn = { url, _ in RRMobileRNImageUrls.removeParams(url, names: list) }
            }
        }

        if let words = object["maskTextKeywords"] as? [Any] {
            options.maskTextKeywords = words.compactMap { $0 as? String }
        }

        if let patterns = object["maskTextPatterns"] as? [Any] {
            options.maskTextPatterns = patterns.enumerated().compactMap { index, entry in
                guard let entry = entry as? [String: Any] else { return nil }
                return expression(entry, of: "maskTextPatterns[\(index)]", report: report)
            }
        }

        if let list = object["blockSelector"] as? [Any] {
            options.blockSelector = matchers(list, in: "blockSelector", report: report)
        }
        if let list = object["ignoreSelector"] as? [Any] {
            options.ignoreSelector = matchers(list, in: "ignoreSelector", report: report)
        }
        if let list = object["maskTextSelector"] as? [Any] {
            options.maskTextSelector = matchers(list, in: "maskTextSelector", report: report)
        }

        if let sampling = object["sampling"] as? [String: Any] {
            options.sampling = self.sampling(sampling)
        }

        if let plugins = object["plugins"] as? [Any] {
            options.plugins = plugins.enumerated().map { index, entry in
                let entry = entry as? [String: Any] ?? [:]
                let name = entry["name"] as? String ?? "plugin-\(index)"
                return RRMobileRNPlugins.shared.plugin(
                    name: name,
                    options: entry["options"].map(jsonValue) ?? .null,
                    recording: recording,
                    index: index
                )
            }
        }
        return options
    }

    /// A payload as JSON reads it, or nil when the text is not JSON.
    public static func jsonValue(json: String) -> JSONValue? {
        guard let data = json.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
        else { return nil }
        return jsonValue(object)
    }

    /// A value JSONSerialization read, as a `JSONValue`.
    public static func jsonValue(_ value: Any) -> JSONValue {
        switch value {
        case let number as NSNumber:
            if isBoolean(number) { return .bool(number.boolValue) }
            return .number(number.doubleValue)
        case let string as String: return .string(string)
        case let array as [Any]: return .array(array.map(jsonValue))
        case let object as [String: Any]: return .object(object.mapValues(jsonValue))
        default: return .null
        }
    }

    /// The options of `RRWebView`'s `recordOptions`, as `src/webview.tsx` writes them, or nil when the
    /// JSON is not an object. The SDK checks the origins.
    public static func webViewOptions(json: String) -> WebViewOptions? {
        guard let object = jsonObject(json) as? [String: Any] else { return nil }
        let text = { (key: String) in (object[key] as? String).flatMap { $0.isEmpty ? nil : $0 } }
        return WebViewOptions(
            allowedOrigins: (object["allowedOrigins"] as? [Any])?.compactMap { $0 as? String } ?? [],
            scriptUrl: text("scriptUrl"),
            scriptIntegrity: text("scriptIntegrity"),
            keepDataUrls: bool(object["keepDataUrls"]) ?? false
        )
    }

    /// The object or array JSON holds, or nil.
    public static func jsonObject(_ json: String) -> Any? {
        guard let data = json.data(using: .utf8) else { return nil }
        return try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
    }

    /// A whole number of a JSON value that is a number and not a boolean.
    public static func int(_ value: Any?) -> Int? {
        guard let number = value as? NSNumber, !isBoolean(number) else { return nil }
        let double = number.doubleValue
        guard double.isFinite, abs(double) < 9_007_199_254_740_992 else { return nil }
        return Int(double.rounded())
    }

    /// A JSON value that is a number and not a boolean.
    public static func double(_ value: Any?) -> Double? {
        guard let number = value as? NSNumber, !isBoolean(number), number.doubleValue.isFinite else { return nil }
        return number.doubleValue
    }

    /// A JSON value that is a boolean.
    public static func bool(_ value: Any?) -> Bool? {
        guard let number = value as? NSNumber, isBoolean(number) else { return nil }
        return number.boolValue
    }

    private static func isBoolean(_ number: NSNumber) -> Bool {
        CFGetTypeID(number) == CFBooleanGetTypeID()
    }

    private static func sampling(_ object: [String: Any]) -> Sampling {
        var sampling = Sampling()
        if let value = object["touchMove"] {
            if bool(value) == false {
                sampling.touchMove = nil
            } else if let value = int(value) {
                sampling.touchMove = value
            }
        }
        if let value = int(object["touchMoveCallback"]) { sampling.touchMoveCallback = value }
        if let value = int(object["scroll"]) { sampling.scroll = value }
        if let value = int(object["mutation"]) { sampling.mutation = value }
        switch object["input"] as? String {
        case "all": sampling.input = .all
        case "last": sampling.input = .last
        default: break
        }
        if let value = object["touchInteraction"] {
            if let on = bool(value) {
                sampling.touchInteraction = on
            } else if let map = value as? [String: Any] {
                var interactions: [TouchInteraction: Bool] = [:]
                for (name, on) in map {
                    if let interaction = TouchInteraction(rawValue: name), let on = bool(on) {
                        interactions[interaction] = on
                    }
                }
                sampling.touchInteractions = interactions
            }
        }
        return sampling
    }

    private static func matchers(_ list: [Any], in option: String, report: (String) -> Void) -> [IdentifierMatcher] {
        list.enumerated().compactMap { index, entry in
            guard let entry = entry as? [String: Any] else { return nil }
            if let exact = entry["exact"] as? String { return .exact(exact) }
            return expression(entry, of: "\(option)[\(index)]", report: report).map { .regex($0) }
        }
    }

    /// A JavaScript RegExp, as its source and its flags i, m and s, compiled by NSRegularExpression. One
    /// that iOS cannot read cannot say what is safe to record: one that matches everything takes its
    /// place. The report names `option` and never quotes the pattern, which can come from an app's
    /// settings and says what the app looks for.
    private static func expression(_ entry: [String: Any], of option: String, report: (String) -> Void) -> NSRegularExpression? {
        guard let pattern = entry["pattern"] as? String else { return nil }
        let flags = entry["flags"] as? String ?? ""
        var options: NSRegularExpression.Options = []
        if flags.contains("i") { options.insert(.caseInsensitive) }
        if flags.contains("m") { options.insert(.anchorsMatchLines) }
        if flags.contains("s") { options.insert(.dotMatchesLineSeparators) }
        if let expression = try? NSRegularExpression(pattern: pattern, options: options) { return expression }
        report("rrmobile: invalid option: \(option) is not a pattern that can be read on iOS, and matches everything.")
        return try? NSRegularExpression(pattern: #"[\s\S]*"#)
    }
}
