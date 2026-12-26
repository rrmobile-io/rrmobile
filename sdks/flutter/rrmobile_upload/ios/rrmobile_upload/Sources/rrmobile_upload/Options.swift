import Foundation
import RRMobileRecord
import RRMobileUpload

/// The options Dart gave, as the iOS SDK's. Only the ones that are data come over: a function stays
/// in Dart, and what it would do for native content is not done (feature spec 012, rules 28 and 29).
enum Options {
    /// rrweb's numbers for the interactions that sampling can turn off.
    private static let interactions: [Int: TouchInteraction] = [5: .focus, 6: .blur, 7: .touchStart, 9: .touchEnd, 10: .touchCancel]

    static func uploader(_ map: [String: Any], record: RecordOptions) -> UploadOptions {
        var options = UploadOptions(
            serverUrl: map["serverUrl"] as? String ?? "",
            publicApiKey: map["publicApiKey"] as? String ?? "",
            meta: meta(map["meta"]),
            record: record
        )
        if let timeout = whole(map["sessionTimeout"]) { options.sessionTimeout = timeout }
        if let bytes = whole(map["maxQueueBytes"]) { options.maxQueueBytes = bytes }
        if let value = whole(map["sendInterval"]) { options.sendInterval = value }
        if let value = whole(map["maxRetryInterval"]) { options.maxRetryInterval = value }
        if let value = whole(map["requestTimeout"]) { options.requestTimeout = value }
        if let value = whole(map["maxRequestBytes"]) { options.maxRequestBytes = value }
        if let value = whole(map["maxSocketMessageBytes"]) { options.maxSocketMessageBytes = value }
        switch map["allowedRedirects"] as? String {
        case "sameHost": options.allowedRedirects = .sameHost
        case "none": options.allowedRedirects = AllowedRedirects.none
        default: options.allowedRedirects = .any
        }
        return options
    }

    /// Metadata: strings, numbers and booleans by name. Anything else is left out.
    static func meta(_ value: Any?) -> [String: MetaValue] {
        var out: [String: MetaValue] = [:]
        for (key, item) in value as? [String: Any] ?? [:] {
            switch item {
            case let text as String:
                out[key] = .string(text)
            case let number as NSNumber:
                out[key] = CFGetTypeID(number) == CFBooleanGetTypeID() ? .bool(number.boolValue) : .number(number.doubleValue)
            default:
                break
            }
        }
        return out
    }

    static func record(_ map: [String: Any], report: @escaping @Sendable (any Error) -> Void) -> RecordOptions {
        // An expression that iOS cannot read cannot say what is safe to record: for native content one that
        // matches everything takes its place (rule 29). The report never quotes it: it can come from an app's
        // settings, and says what the app looks for.
        func expression(_ value: Any?, of option: String) -> NSRegularExpression? {
            guard let source = value as? [String: Any], let pattern = source["pattern"] as? String else { return nil }
            var options: NSRegularExpression.Options = []
            if source["caseSensitive"] as? Bool == false { options.insert(.caseInsensitive) }
            if source["multiLine"] as? Bool == true { options.insert(.anchorsMatchLines) }
            if source["dotAll"] as? Bool == true { options.insert(.dotMatchesLineSeparators) }
            if let expression = try? NSRegularExpression(pattern: pattern, options: options) { return expression }
            report(UnreadableExpression(option: option))
            return try? NSRegularExpression(pattern: #"[\s\S]*"#)
        }

        func selectors(_ option: String) -> [IdentifierMatcher] {
            (map[option] as? [Any] ?? []).enumerated().compactMap { index, item in
                if let text = item as? String { return .exact(text) }
                return expression(item, of: "\(option)[\(index)]").map { .regex($0) }
            }
        }

        var options = RecordOptions(errorHandler: report)
        options.checkoutEveryNth = whole(map["checkoutEveryNth"])
        options.checkoutEveryNms = whole(map["checkoutEveryNms"])
        options.maskAllInputs = map["maskAllInputs"] as? Bool != false
        if let kinds = map["maskInputOptions"] as? [String: Any] {
            for kind in InputKind.allCases {
                if let masked = kinds[kind.rawValue] as? Bool { options.maskInputOptions[kind] = masked }
            }
        }
        if let keywords = map["maskTextKeywords"] as? [Any] { options.maskTextKeywords = keywords.compactMap { $0 as? String } }
        if let patterns = map["maskTextPatterns"] as? [Any] {
            options.maskTextPatterns = patterns.enumerated().compactMap { expression($1, of: "maskTextPatterns[\($0)]") }
        }
        options.blockSelector = selectors("blockSelector")
        options.ignoreSelector = selectors("ignoreSelector")
        options.maskTextSelector = selectors("maskTextSelector")
        options.includePii = map["includePii"] as? Bool == true
        if let size = whole(map["inlineIconSize"]) { options.inlineIconSize = size }
        if let length = whole(map["maxInlineIconLength"]) { options.maxInlineIconLength = length }
        if let length = whole(map["maxDrawingLength"]) { options.maxDrawingLength = length }
        if let sampling = map["sampling"] as? [String: Any] {
            var out = Sampling()
            out.touchMove = whole(sampling["touchMove"])
            if let time = whole(sampling["touchMoveCallback"]) { out.touchMoveCallback = time }
            out.touchInteraction = sampling["touchInteraction"] as? Bool != false
            // The names of the single interactions are their numbers.
            for (key, value) in sampling["touchInteractions"] as? NSDictionary ?? [:] {
                if let number = (key as? NSNumber)?.intValue, let interaction = interactions[number], let on = value as? Bool {
                    out.touchInteractions[interaction] = on
                }
            }
            if let time = whole(sampling["scroll"]) { out.scroll = time }
            out.input = sampling["input"] as? String == "last" ? .last : .all
            if let time = whole(sampling["mutation"]) { out.mutation = time }
            options.sampling = out
        }
        return options
    }

    /// A whole number the codec read. Not true or false, which it reads as numbers too.
    private static func whole(_ value: Any?) -> Int? {
        guard let number = value as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID() else { return nil }
        return number.intValue
    }
}

/// An expression of Dart's that iOS cannot read.
struct UnreadableExpression: Error, CustomStringConvertible {
    let option: String
    var description: String { "\(option) is not a pattern that can be read on iOS, and matches everything in native content." }
}
