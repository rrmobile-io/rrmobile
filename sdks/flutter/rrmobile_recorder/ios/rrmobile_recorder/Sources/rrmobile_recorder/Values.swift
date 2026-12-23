import Foundation
import RRMobileRecorder

/// What a channel's codec read, as the JSON value the iOS SDK takes.
enum Values {
    static func json(_ value: Any?) -> JSONValue {
        switch value {
        case nil, is NSNull:
            return .null
        case let text as String:
            return .string(text)
        case let number as NSNumber:
            // The codec reads true and false as the two boolean numbers, and every other number as a number.
            if CFGetTypeID(number) == CFBooleanGetTypeID() { return .bool(number.boolValue) }
            return .number(number.doubleValue)
        case let list as [Any]:
            return .array(list.map(json))
        case let map as NSDictionary:
            var out: [String: JSONValue] = [:]
            out.reserveCapacity(map.count)
            for (key, item) in map {
                if let name = key as? String { out[name] = json(item) }
            }
            return .object(out)
        default:
            // Bytes and other things the wireframe format has no place for.
            return .null
        }
    }
}
