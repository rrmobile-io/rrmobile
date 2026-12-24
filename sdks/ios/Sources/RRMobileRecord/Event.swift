import Foundation

/// A value that can be written as JSON: what an event's `data` and a custom event's payload hold.
public enum JSONValue: Sendable, Equatable {
    case string(String)
    case number(Double)
    case bool(Bool)
    case array([JSONValue])
    case object([String: JSONValue])
    case null
}

extension JSONValue: ExpressibleByStringLiteral, ExpressibleByIntegerLiteral, ExpressibleByFloatLiteral,
    ExpressibleByBooleanLiteral, ExpressibleByArrayLiteral, ExpressibleByDictionaryLiteral, ExpressibleByNilLiteral {
    public init(stringLiteral value: String) { self = .string(value) }
    public init(integerLiteral value: Int) { self = .number(Double(value)) }
    public init(floatLiteral value: Double) { self = .number(value) }
    public init(booleanLiteral value: Bool) { self = .bool(value) }
    public init(arrayLiteral elements: JSONValue...) { self = .array(elements) }
    public init(dictionaryLiteral elements: (String, JSONValue)...) {
        self = .object(Dictionary(elements, uniquingKeysWith: { _, last in last }))
    }
    public init(nilLiteral: ()) { self = .null }
}

extension JSONValue: Encodable {
    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .string(let value): try container.encode(value)
        case .number(let value):
            if let whole = JSONValue.whole(value) { try container.encode(whole) } else { try container.encode(value) }
        case .bool(let value): try container.encode(value)
        case .array(let value): try container.encode(value)
        case .object(let value): try container.encode(value)
        case .null: try container.encodeNil()
        }
    }
}

extension JSONValue {
    /// The value as JSON text. The keys of a map are written in alphabetical order.
    public func json() -> String {
        var out = ""
        write(to: &out)
        return out
    }

    static func whole(_ value: Double) -> Int64? {
        guard value.isFinite, value == value.rounded(), abs(value) < 9_007_199_254_740_992 else { return nil }
        return Int64(value)
    }

    func write(to out: inout String) {
        switch self {
        case .string(let value): JSONValue.write(string: value, to: &out)
        case .number(let value):
            if let whole = JSONValue.whole(value) {
                out += String(whole)
            } else if value.isFinite {
                out += String(value)
            } else {
                out += "null"
            }
        case .bool(let value): out += value ? "true" : "false"
        case .null: out += "null"
        case .array(let values):
            out += "["
            var first = true
            for value in values {
                if !first { out += "," }
                first = false
                value.write(to: &out)
            }
            out += "]"
        case .object(let values):
            out += "{"
            var first = true
            for key in values.keys.sorted() {
                if !first { out += "," }
                first = false
                JSONValue.write(string: key, to: &out)
                out += ":"
                values[key]?.write(to: &out)
            }
            out += "}"
        }
    }

    static func write(string: String, to out: inout String) {
        out += "\""
        for scalar in string.unicodeScalars {
            switch scalar {
            case "\"": out += "\\\""
            case "\\": out += "\\\\"
            case "\n": out += "\\n"
            case "\r": out += "\\r"
            case "\t": out += "\\t"
            default:
                if scalar.value < 0x20 || scalar.value == 0x2028 || scalar.value == 0x2029 {
                    out += String(format: "\\u%04x", scalar.value)
                } else {
                    out.unicodeScalars.append(scalar)
                }
            }
        }
        out += "\""
    }
}

/// One recorded event, in rrweb's envelope (specs/format/events.md).
public struct Event: Sendable, Equatable, Encodable {
    /// The kind of event: one of rrweb's `EventType` numbers.
    public let type: Int
    /// What happened. Its shape depends on `type`.
    public let data: JSONValue
    /// Milliseconds since the Unix epoch, taken when the event happened.
    public let timestamp: Int64

    public init(type: Int, data: JSONValue, timestamp: Int64) {
        self.type = type
        self.data = data
        self.timestamp = timestamp
    }

    /// The event as one JSON object.
    public func json() -> String {
        var out = "{\"type\":\(type),\"data\":"
        data.write(to: &out)
        out += ",\"timestamp\":\(timestamp)}"
        return out
    }
}

/// One element of `RRMobile.recordedEvents`: what `emit` receives.
public struct RecordedEvent: Sendable, Equatable {
    public let event: Event
    /// True for the meta event and the full snapshot of a checkout.
    public let isCheckout: Bool

    public init(event: Event, isCheckout: Bool) {
        self.event = event
        self.isCheckout = isCheckout
    }
}
