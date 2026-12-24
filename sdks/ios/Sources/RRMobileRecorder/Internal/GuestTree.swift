import CoreGraphics
import Foundation

/// The host's copy of what one guest shows (feature spec 012, rules 17 and 18): the guest's wireframes
/// after masking, as the events emitted so far describe them. The host keeps it so a full snapshot
/// holds the guest's part without asking the guest for it.
///
/// It is changed by the same rules a reader of the recording follows (specs/format/events.md), so a
/// snapshot written from it says what the events before it said. It knows nothing about UIKit. One
/// pipeline owns it, and only that pipeline's queue touches it.
final class GuestTree {
    private final class Entry {
        let id: Int
        let type: JSONValue?
        var props: [String: JSONValue]
        weak var parent: Entry?
        var children: [Entry] = []

        init(id: Int, type: JSONValue?, props: [String: JSONValue]) {
            self.id = id
            self.type = type
            self.props = props
        }
    }

    private static let sourceMutation = 0
    private static let sourceScroll = 3
    private static let sourceInput = 5

    private var byId: [Int: Entry] = [:]
    private var root: Entry?

    /// The guest's toolkit, for the meta event's `toolkit`: `material`, `cupertino` or `flutter`.
    var toolkit = ""

    /// True when a change named a wireframe this copy does not have. The copy is then of no use until
    /// the guest hands over its whole subtree again.
    private(set) var broken = false

    /// The ID of the subtree's root. Nil when the copy is empty.
    var rootId: Int? { root?.id }

    var isEmpty: Bool { root == nil }

    /// The native views inside the guest's subtree as the host's last reading found them, and what of
    /// each is in the copy now, by the ID of the guest's wireframe it hangs under (feature spec 012,
    /// rule 33). `Pipeline` keeps both.
    var read: [NativeNode] = []
    var placed: [Int: Node] = [:]

    /// True while the copy holds a wireframe with `id`.
    func has(_ id: Int) -> Bool { byId[id] != nil }

    /// Takes `node`, a wireframe with everything inside it, as the whole subtree. Nil empties the copy.
    func replace(_ node: JSONValue?) {
        byId.removeAll()
        root = nil
        broken = false
        guard let node, node != .null else { return }
        guard let built = build(node, parent: nil) else { return fail() }
        root = built
    }

    /// Applies the `data` of one incremental event. Events that change no wireframe change nothing.
    func apply(_ data: JSONValue) {
        guard !broken else { return }
        switch data["source"]?.integer {
        case GuestTree.sourceMutation:
            mutation(data)
        case GuestTree.sourceScroll:
            guard let entry = entry(data["id"]) else { return fail() }
            let x = data["x"] ?? .null
            let y = data["y"] ?? .null
            // A missing one of the two is 0 (specs/format/wireframes.md, Scrolling, rule 1).
            if entry.props["scrollX"] != nil || !GuestTree.isZero(x) { entry.props["scrollX"] = x }
            if entry.props["scrollY"] != nil || !GuestTree.isZero(y) { entry.props["scrollY"] = y }
        case GuestTree.sourceInput:
            guard let entry = entry(data["id"]) else { return fail() }
            switch entry.type {
            case .string("input"):
                entry.props["value"] = data["text"] ?? .string("")
            case .string("slider"):
                // The number written as text (specs/format/events.md, Input).
                if case .string(let text)? = data["text"], let number = Double(text) { entry.props["value"] = .number(number) }
            default:
                entry.props["checked"] = .bool(data["isChecked"] == .bool(true))
            }
        default:
            break
        }
    }

    /// The subtree as a wireframe with everything inside it. Nil when the copy is empty or broken.
    var json: JSONValue? {
        guard !broken, let root else { return nil }
        return GuestTree.json(root)
    }

    /// The topmost wireframe of the copy under `point`, which is measured in the guest's view, by the
    /// rules the host's own hit test follows. Nil when the copy is empty or nothing of it is there.
    func hit(at point: CGPoint) -> Int? {
        guard !broken, let root else { return nil }
        return GuestTree.find(root, point)
    }

    /// - Parameter point: measured in the wireframe that holds `entry`.
    private static func find(_ entry: Entry, _ point: CGPoint) -> Int? {
        func number(_ name: String) -> CGFloat? {
            if case .number(let value)? = entry.props[name] { return CGFloat(value) }
            return nil
        }
        var inner = CGPoint(x: point.x - (number("x") ?? 0), y: point.y - (number("y") ?? 0))
        let inside = inner.x >= 0 && inner.y >= 0 && inner.x < (number("width") ?? 0) && inner.y < (number("height") ?? 0)
        let scrollX = number("scrollX"), scrollY = number("scrollY")
        let scrolls = scrollX != nil || scrollY != nil || entry.props["contentWidth"] != nil || entry.props["contentHeight"] != nil
        var clips = false
        if case .object(let style)? = entry.props["style"] { clips = style["clip"] == .bool(true) }
        // What a view cuts off cannot be touched.
        if !inside, clips || scrolls { return nil }
        inner.x += scrollX ?? 0
        inner.y += scrollY ?? 0
        for child in entry.children.reversed() {
            if let hit = find(child, inner) { return hit }
        }
        return inside ? entry.id : nil
    }

    private func mutation(_ data: JSONValue) {
        // A reader applies removes first, then adds, then texts, then attributes (UI change, rule 2).
        for remove in data["removes"]?.items ?? [] {
            guard let entry = entry(remove["id"]), let parent = entry.parent else { return fail() }
            parent.children.removeAll { $0 === entry }
            forget(entry)
        }
        for add in data["adds"]?.items ?? [] {
            guard let parent = entry(add["parentId"]), let source = add["node"], let node = build(source, parent: parent) else { return fail() }
            if let nextId = add["nextId"], nextId != .null {
                guard let next = entry(nextId), let index = parent.children.firstIndex(where: { $0 === next }) else { return fail() }
                parent.children.insert(node, at: index)
            } else {
                parent.children.append(node)
            }
        }
        for text in data["texts"]?.items ?? [] {
            guard let entry = entry(text["id"]) else { return fail() }
            entry.props["text"] = text["value"] ?? .string("")
        }
        for change in data["attributes"]?.items ?? [] {
            guard let entry = entry(change["id"]) else { return fail() }
            guard case .object(let attributes)? = change["attributes"] else { continue }
            for (name, value) in attributes {
                if name == "style", case .object(let changed) = value {
                    // Style is merged one key at a time (UI change, rule 3).
                    var style: [String: JSONValue] = [:]
                    if case .object(let old)? = entry.props["style"] { style = old }
                    // `nil` in a ternary would be the JSON null, which is a value: the keys are removed by name.
                    for (key, part) in changed {
                        if part == .null { style.removeValue(forKey: key) } else { style[key] = part }
                    }
                    if style.isEmpty { entry.props.removeValue(forKey: "style") } else { entry.props["style"] = .object(style) }
                } else if value == .null {
                    // A property set to null is removed from the wireframe.
                    entry.props.removeValue(forKey: name)
                } else {
                    entry.props[name] = value
                }
            }
        }
    }

    private func build(_ node: JSONValue, parent: Entry?) -> Entry? {
        guard case .object(var props) = node, let id = props["id"]?.integer else { return nil }
        let type = props.removeValue(forKey: "type")
        let children = props.removeValue(forKey: "children")
        props.removeValue(forKey: "id")
        let entry = Entry(id: id, type: type, props: props)
        entry.parent = parent
        // A wireframe that is added again with the same ID replaces the one that was there.
        if let old = byId.updateValue(entry, forKey: id) { old.parent?.children.removeAll { $0 === old } }
        for child in children?.items ?? [] {
            guard let built = build(child, parent: entry) else { return nil }
            entry.children.append(built)
        }
        return entry
    }

    private func forget(_ entry: Entry) {
        if byId[entry.id] === entry { byId[entry.id] = nil }
        entry.parent = nil
        entry.children.forEach(forget)
    }

    private static func json(_ entry: Entry) -> JSONValue {
        var out = entry.props
        out["id"] = .number(Double(entry.id))
        if let type = entry.type { out["type"] = type }
        if !entry.children.isEmpty { out["children"] = .array(entry.children.map(json)) }
        return .object(out)
    }

    private func entry(_ id: JSONValue?) -> Entry? {
        id?.integer.flatMap { byId[$0] }
    }

    private static func isZero(_ value: JSONValue) -> Bool {
        switch value {
        case .null: return true
        case .number(let number): return number == 0
        default: return false
        }
    }

    private func fail() {
        broken = true
        byId.removeAll()
        root = nil
    }
}

extension JSONValue {
    /// The value of `key`, for a map.
    subscript(key: String) -> JSONValue? {
        if case .object(let fields) = self { return fields[key] }
        return nil
    }

    /// The whole number this value is, if it is one.
    var integer: Int? {
        if case .number(let number) = self, number.rounded() == number, abs(number) < 9e15 { return Int(number) }
        return nil
    }

    /// The items, for a list.
    var items: [JSONValue]? {
        if case .array(let items) = self { return items }
        return nil
    }
}
