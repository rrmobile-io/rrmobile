import Foundation

/// The answers the SDK gives a recorded page (specs/api/web-views.md#rrweb-options-in-the-page). The
/// page reads them in `WebPageScript`.
enum WebPageOptions {
    static let stop = #"{"t":"stop"}"#
    static let end = #"{"t":"end"}"#

    /// The recording's options as the page takes them. They are the same for every page of a recording.
    static func options(_ options: RecordOptions) -> JSONValue {
        var out: [String: JSONValue] = [
            "maskAllInputs": .bool(options.maskAllInputs),
            "maskInputKinds": .array(options.maskInputOptions.filter(\.value).keys.map(\.rawValue).sorted().map { .string($0) }),
            "maskTextKeywords": .array(options.maskTextKeywords.map { .string($0.lowercased()) }),
            "maskTextPatterns": .array(options.maskTextPatterns.map(regex)),
            "blockSelector": selector(options.blockSelector),
            "ignoreSelector": selector(options.ignoreSelector),
            "maskTextSelector": selector(options.maskTextSelector),
            "sampling": [
                "scroll": .number(Double(options.sampling.scroll)),
                "input": .string(options.sampling.input == .last ? "last" : "all"),
            ],
        ]
        if let nth = options.checkoutEveryNth { out["checkoutEveryNth"] = .number(Double(nth)) }
        if let nms = options.checkoutEveryNms { out["checkoutEveryNms"] = .number(Double(nms)) }
        return .object(out)
    }

    /// The answer that starts rrweb in a page: the recording's options, and where the page loads rrweb.
    static func start(options: JSONValue, scriptUrl: String, scriptIntegrity: String, keepDataUrls: Bool) -> String {
        let message: JSONValue = [
            "t": "start",
            "o": options,
            "s": ["url": .string(scriptUrl), "integrity": .string(scriptIntegrity), "keepDataUrls": .bool(keepDataUrls)],
        ]
        return message.json()
    }

    private static func selector(_ list: [IdentifierMatcher]) -> JSONValue {
        .array(list.map {
            switch $0 {
            case .exact(let value): return .string(value)
            case .regex(let expression): return regex(expression)
            }
        })
    }

    /// A regular expression as JavaScript takes it. Its options become flags, and so do flags at its
    /// very start, such as `(?i)`, which JavaScript does not read. Anything else that only
    /// `NSRegularExpression` reads makes the page report it and mask everything
    /// (specs/api/web-views.md#privacy-in-a-page, rule 5).
    static func regex(_ expression: NSRegularExpression) -> JSONValue {
        var source = expression.pattern
        var flags = ""
        func add(_ flag: Character) {
            if !flags.contains(flag) { flags.append(flag) }
        }
        if source.hasPrefix("(?"), let close = source.firstIndex(of: ")") {
            let inline = source[source.index(source.startIndex, offsetBy: 2)..<close]
            if !inline.isEmpty, inline.allSatisfy({ "ims".contains($0) }) {
                inline.forEach(add)
                source = String(source[source.index(after: close)...])
            }
        }
        if expression.options.contains(.caseInsensitive) { add("i") }
        if expression.options.contains(.anchorsMatchLines) { add("m") }
        if expression.options.contains(.dotMatchesLineSeparators) { add("s") }
        return ["source": .string(source), "flags": .string(flags)]
    }
}

extension JSONValue {
    /// What JSON text holds, or nil for text that is not JSON.
    static func parse(_ text: String) -> JSONValue? {
        guard let data = text.data(using: .utf8),
              let value = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]) else { return nil }
        return JSONValue(any: value)
    }

    private init?(any value: Any) {
        switch value {
        case let text as String:
            self = .string(text)
        case let number as NSNumber:
            // JSONSerialization gives true and false as the two Boolean numbers of Core Foundation.
            self = CFGetTypeID(number) == CFBooleanGetTypeID() ? .bool(number.boolValue) : .number(number.doubleValue)
        case let list as [Any]:
            var out: [JSONValue] = []
            out.reserveCapacity(list.count)
            for item in list {
                guard let converted = JSONValue(any: item) else { return nil }
                out.append(converted)
            }
            self = .array(out)
        case let map as [String: Any]:
            var out: [String: JSONValue] = [:]
            out.reserveCapacity(map.count)
            for (key, item) in map {
                guard let converted = JSONValue(any: item) else { return nil }
                out[key] = converted
            }
            self = .object(out)
        case is NSNull:
            self = .null
        default:
            return nil
        }
    }

    fileprivate var object: [String: JSONValue]? {
        if case .object(let value) = self { return value }
        return nil
    }

    fileprivate var array: [JSONValue]? {
        if case .array(let value) = self { return value }
        return nil
    }

    fileprivate var string: String? {
        if case .string(let value) = self { return value }
        return nil
    }

    fileprivate var whole: Int64? {
        if case .number(let value) = self { return JSONValue.whole(value) }
        return nil
    }
}

/// Turns the messages of recorded pages into the payloads of web page events
/// (specs/format/events.md#web-pages). Used on the recorder's queue only, which is where the app's
/// `transformImageUrlFn` is called. To know which element an image address in a later change belongs
/// to, it keeps the tag and the identifier of each element of each page.
final class WebPages {
    static let plugin = "rrmobile/web@1"
    static let eventPrefix = #"{"t":"event","e":"#

    private struct Element {
        let tag: String
        var testId: String?
        var idAttribute: String?

        var identifier: String? {
            if let testId, !testId.isEmpty { return testId }
            if let idAttribute, !idAttribute.isEmpty { return idAttribute }
            return nil
        }
    }

    private let transform: (@Sendable (String, ViewInfo) -> String?)?
    /// The elements of each page, by the `id` of its web view's wireframe and then by rrweb's node ID.
    private var pages: [Int: [Int64: Element]] = [:]

    init(transform: (@Sendable (String, ViewInfo) -> String?)?) {
        self.transform = transform
    }

    /// The payload of one event of the page of the wireframe `id`, or nil for a message that holds none.
    func event(id: Int, message: String) -> JSONValue? {
        guard message.hasPrefix(WebPages.eventPrefix), message.hasSuffix("}") else { return nil }
        let text = String(message.dropFirst(WebPages.eventPrefix.count).dropLast())
        guard let parsed = JSONValue.parse(text), var event = parsed.object else { return nil }
        if transform != nil { images(id, &event) }
        return ["id": .number(Double(id)), "event": .object(event)]
    }

    func left(id: Int) -> JSONValue {
        pages[id] = nil
        return ["id": .number(Double(id)), "left": true]
    }

    private func images(_ id: Int, _ event: inout [String: JSONValue]) {
        guard var data = event["data"]?.object else { return }
        switch event["type"]?.whole {
        case WebPages.fullSnapshot:
            var elements: [Int64: Element] = [:]
            if let root = data["node"] { data["node"] = node(root, &elements) }
            pages[id] = elements
        case WebPages.incrementalSnapshot:
            guard data["source"]?.whole == WebPages.sourceMutation else { return }
            var elements = pages[id] ?? [:]
            for remove in data["removes"]?.array ?? [] {
                if let gone = remove.object?["id"]?.whole { elements[gone] = nil }
            }
            if let adds = data["adds"]?.array {
                data["adds"] = .array(adds.map { add in
                    guard var entry = add.object, let added = entry["node"] else { return add }
                    entry["node"] = node(added, &elements)
                    return .object(entry)
                })
            }
            if let changes = data["attributes"]?.array {
                data["attributes"] = .array(changes.map { change in
                    guard var entry = change.object, let target = entry["id"]?.whole, var element = elements[target],
                          var attributes = entry["attributes"]?.object else { return change }
                    if let value = attributes["data-testid"] { element.testId = value.string }
                    if let value = attributes["id"] { element.idAttribute = value.string }
                    elements[target] = element
                    addresses(of: element, in: &attributes)
                    entry["attributes"] = .object(attributes)
                    return .object(entry)
                })
            }
            pages[id] = elements
        default:
            return
        }
        event["data"] = .object(data)
    }

    /// One serialized node and everything inside it.
    private func node(_ value: JSONValue, _ elements: inout [Int64: Element]) -> JSONValue {
        guard var node = value.object else { return value }
        if node["type"]?.whole == WebPages.nodeElement {
            var attributes = node["attributes"]?.object
            let element = Element(
                tag: (node["tagName"]?.string ?? "").lowercased(),
                testId: attributes?["data-testid"]?.string,
                idAttribute: attributes?["id"]?.string
            )
            if let id = node["id"]?.whole { elements[id] = element }
            if attributes != nil {
                addresses(of: element, in: &attributes!)
                node["attributes"] = .object(attributes!)
            }
        }
        if let children = node["childNodes"]?.array {
            node["childNodes"] = .array(children.map { self.node($0, &elements) })
        }
        return .object(node)
    }

    /// Calls the app's function for each image address of the element (feature spec 004, rule 19).
    private func addresses(of element: Element, in attributes: inout [String: JSONValue]) {
        guard let names = WebPages.imageAttributes[element.tag] else { return }
        for name in names {
            guard let value = attributes[name]?.string, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { continue }
            if name == "srcset" {
                attributes[name] = .string(srcset(value, element))
            } else {
                attributes[name] = .string(one(value.trimmingCharacters(in: .whitespacesAndNewlines), element) ?? "")
            }
        }
    }

    private func srcset(_ value: String, _ element: Element) -> String {
        value.split(separator: ",").compactMap { candidate -> String? in
            let trimmed = candidate.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return nil }
            let space = trimmed.firstIndex(where: \.isWhitespace) ?? trimmed.endIndex
            guard let url = one(String(trimmed[..<space]), element) else { return nil }
            return url + trimmed[space...]
        }.joined(separator: ", ")
    }

    /// The address the app's function gives, or nil when it gives none.
    private func one(_ url: String, _ element: Element) -> String? {
        transform?(url, ViewInfo(kind: .image, inputKind: nil, isPassword: false, identifier: element.identifier))
    }

    // rrweb's numbers: event types, the mutation source and the element node type.
    private static let fullSnapshot: Int64 = 2
    private static let incrementalSnapshot: Int64 = 3
    private static let sourceMutation: Int64 = 0
    private static let nodeElement: Int64 = 2

    /// The attributes that hold an image address, by tag (feature spec 004, rule 19). `image` is SVG's.
    private static let imageAttributes: [String: [String]] = [
        "img": ["src", "srcset"],
        "source": ["src", "srcset"],
        "video": ["poster"],
        "image": ["href", "xlink:href"],
    ]
}
