import Foundation

/// What reading one stored property by name gave.
enum Field {
    /// No property has that name: the structure is not the one the SDK knows.
    case missing
    /// The property is there and holds nothing.
    case empty
    case value(Any)
}

/// Reads stored properties by name with Swift's reflection. Nothing here calls a private function.
enum Reflect {
    /// The value inside any number of optionals, or nil when one of them is empty.
    static func unwrap(_ value: Any) -> Any? {
        let mirror = Mirror(reflecting: value)
        guard mirror.displayStyle == .optional else { return value }
        guard let some = mirror.children.first?.value else { return nil }
        return unwrap(some)
    }

    static func field(_ value: Any, _ label: String) -> Field {
        guard let value = unwrap(value) else { return .empty }
        var mirror: Mirror? = Mirror(reflecting: value)
        while let current = mirror {
            for child in current.children where child.label == label {
                if let inner = unwrap(child.value) { return .value(inner) }
                return .empty
            }
            mirror = current.superclassMirror
        }
        return .missing
    }

    static func child(_ value: Any, _ label: String) -> Any? {
        if case .value(let inner) = field(value, label) { return inner }
        return nil
    }

    static func path(_ value: Any, _ labels: [String]) -> Field {
        var current: Any = value
        for label in labels {
            switch field(current, label) {
            case .missing: return .missing
            case .empty: return .empty
            case .value(let next): current = next
            }
        }
        return .value(current)
    }

    static func value(_ value: Any, _ labels: String...) -> Any? {
        if case .value(let inner) = path(value, labels) { return inner }
        return nil
    }

    /// A set of bits, whatever width the release keeps it in.
    static func bits(_ value: Any?) -> UInt64? {
        switch value {
        case let bits as UInt8: return UInt64(bits)
        case let bits as UInt16: return UInt64(bits)
        case let bits as UInt32: return UInt64(bits)
        case let bits as UInt64: return bits
        case let bits as UInt: return UInt64(bits)
        case let bits as Int: return UInt64(bitPattern: Int64(bits))
        default: return nil
        }
    }

    /// The name of an enum value's case, and what the case holds.
    static func enumCase(_ value: Any) -> (name: String, payload: Any?) {
        let mirror = Mirror(reflecting: value)
        if let first = mirror.children.first { return (first.label ?? "", unwrap(first.value)) }
        return (String(describing: value), nil)
    }

    static func typeName(_ value: Any) -> String {
        String(reflecting: type(of: value))
    }
}

/// The names the SDK reads SwiftUI by, in one place, with the iOS releases they were tested on
/// (specs/platforms/ios.md#how-a-screen-is-read). They are names of stored properties and of enum cases.
enum SwiftUINames {
    /// A view of SwiftUI's whose class name holds this word keeps a display list.
    static let hostingView = "HostingView"

    /// Where a hosting view keeps the list of what it last drew.
    static let listPaths: [(testedOn: String, path: [String])] = [
        ("iOS 26.5", ["_base", "viewGraph", "renderer", "renderer", "lastList"]),
        ("iOS 18.5", ["_base", "renderer", "renderer", "lastList"]),
        ("iOS 17.5", ["renderer", "renderer", "lastList"]),
    ]
    static let listType = ".DisplayList"

    // A display list and its items. The same on iOS 17.5, 18.5 and 26.5.
    static let items = "items"
    static let frame = "frame"
    static let identity = ["identity", "value"]
    static let value = "value"
    static let content = "content"
    static let effect = "effect"

    // Where a text keeps its attributed string, and its line limit.
    static let textString: [[String]] = [[".0", "text", "storage"], [".0", "text", "cache", "string"]]
    static let textLineLimit = [".0", "text", "cache", "lineLimit"]

    /// The bit of an item's properties that `privacySensitive()` sets.
    static let privacySensitiveBit: UInt64 = 4

    /// The bit of an item's properties that marks an item kept to be used again, which is not drawn.
    static let hiddenForReuseBit: UInt64 = 256
}
