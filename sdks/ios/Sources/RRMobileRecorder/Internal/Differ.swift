import CoreGraphics
import Foundation

/// A new value of an input or a control.
struct InputChange: Equatable {
    let id: Int
    let text: String
    let isChecked: Bool
    /// True for a text input, whose editing ends when it loses focus. False for a control.
    let isText: Bool
    /// True for a slider, which passes through many values while it is dragged.
    let isSlider: Bool
}

struct ScrollChange: Equatable {
    let id: Int
    let x: Double
    let y: Double
}

/// What changed between two readings of the UI, sorted by the event each change goes into.
struct Changes {
    var removes: [JSONValue] = []
    var adds: [JSONValue] = []
    var texts: [JSONValue] = []
    var attributes: [JSONValue] = []
    var inputs: [InputChange] = []
    var scrolls: [ScrollChange] = []
    /// Inputs that gained and lost focus.
    var focused: [Int] = []
    var blurred: [Int] = []
    /// The ID of every wireframe in the new reading.
    var ids: Set<Int> = []

    var hasMutation: Bool { !(removes.isEmpty && adds.isEmpty && texts.isEmpty && attributes.isEmpty) }

    /// The `data` of a UI change event. All four lists are always present.
    var mutation: JSONValue {
        ["source": 0, "removes": .array(removes), "adds": .array(adds), "texts": .array(texts), "attributes": .array(attributes)]
    }
}

/// Compares two wireframe trees and says what a reader has to do to turn the first into the second,
/// in the terms of specs/format/events.md#ui-change. It knows nothing about UIKit.
enum Differ {
    private struct Entry {
        let node: Node
        let parent: Int
        let index: Int
    }

    static func diff(old: Node, new: Node) -> Changes {
        var before: [Int: Entry] = [:]
        var after: [Int: Entry] = [:]
        var wasFocused: [Int] = []
        var isFocused: [Int] = []
        index(old, parent: 0, position: 0, into: &before, focused: &wasFocused)
        index(new, parent: 0, position: 0, into: &after, focused: &isFocused)

        var changes = Changes()
        changes.ids = Set(after.keys)

        // A wireframe that changed parent or type, or its place among its siblings, is removed and added
        // again with the same ID.
        var moved: Set<Int> = []
        for (id, entry) in after {
            guard let was = before[id] else { continue }
            // So is the view of a guest when another guest draws in it: what is added then holds the
            // new guest's wireframes (feature spec 012, rule 19).
            if was.parent != entry.parent || was.node.type != entry.node.type || was.node.guest !== entry.node.guest { moved.insert(id) }
        }
        for (id, entry) in after where entry.node.children.count > 1 && before[id] != nil {
            reordered(entry.node, before, &moved)
        }

        removes(old, after, moved, &changes)
        walk(new, before, moved, &changes)

        changes.blurred = wasFocused.filter { !isFocused.contains($0) }
        changes.focused = isFocused.filter { !wasFocused.contains($0) }
        return changes
    }

    private static func index(_ node: Node, parent: Int, position: Int, into: inout [Int: Entry], focused: inout [Int]) {
        into[node.id] = Entry(node: node, parent: parent, index: position)
        if node.focused { focused.append(node.id) }
        for (place, child) in node.children.enumerated() {
            index(child, parent: node.id, position: place, into: &into, focused: &focused)
        }
    }

    /// Finds the children of `parent` that are not in the order they were in. The longest run that kept
    /// its order stays, so moving one row of a list adds one wireframe again, not all of them.
    private static func reordered(_ parent: Node, _ before: [Int: Entry], _ moved: inout Set<Int>) {
        var stayed: [Int] = []
        var positions: [Int] = []
        for child in parent.children {
            guard let was = before[child.id], was.parent == parent.id, !moved.contains(child.id) else { continue }
            stayed.append(child.id)
            positions.append(was.index)
        }
        guard stayed.count > 1, zip(positions, positions.dropFirst()).contains(where: { $0 > $1 }) else { return }

        // The longest run of old positions that rises.
        var tails: [Int] = []
        var previous = [Int](repeating: -1, count: positions.count)
        for at in positions.indices {
            var low = 0
            var high = tails.count
            while low < high {
                let middle = (low + high) / 2
                if positions[tails[middle]] < positions[at] { low = middle + 1 } else { high = middle }
            }
            if low > 0 { previous[at] = tails[low - 1] }
            if low == tails.count { tails.append(at) } else { tails[low] = at }
        }
        var keep = [Bool](repeating: false, count: positions.count)
        var at = tails.last ?? -1
        while at >= 0 {
            keep[at] = true
            at = previous[at]
        }
        for place in stayed.indices where !keep[place] { moved.insert(stayed[place]) }
    }

    /// Lists the wireframes that left. Removing one removes everything inside it.
    private static func removes(_ node: Node, _ after: [Int: Entry], _ moved: Set<Int>, _ changes: inout Changes) {
        for child in node.children {
            if after[child.id] == nil || moved.contains(child.id) {
                changes.removes.append(["parentId": .number(Double(node.id)), "id": .number(Double(child.id))])
            } else {
                removes(child, after, moved, &changes)
            }
        }
    }

    /// `node` is in both trees, at the same place. Children are visited from the last to the first, so
    /// the sibling an added wireframe names in `nextId` is already there.
    private static func walk(_ node: Node, _ before: [Int: Entry], _ moved: Set<Int>, _ changes: inout Changes) {
        if let was = before[node.id]?.node { properties(was, node, &changes) }
        let children = node.children
        for place in children.indices.reversed() {
            let child = children[place]
            if before[child.id] == nil || moved.contains(child.id) {
                let next: JSONValue = place + 1 < children.count ? .number(Double(children[place + 1].id)) : .null
                changes.adds.append(["parentId": .number(Double(node.id)), "nextId": next, "node": child.json])
            } else {
                walk(child, before, moved, &changes)
            }
        }
    }

    private static func properties(_ was: Node, _ node: Node, _ changes: inout Changes) {
        if was.hasSameProperties(as: node) { return }
        let old = was.properties
        let new = node.properties
        var attributes: [String: JSONValue] = [:]
        // A new position of a view that scrolls is a scroll event. A view that begins or stops being one
        // that scrolls changed what it is, which is a UI change.
        let scrolls = was.scroll != nil && node.scroll != nil
        var scrolled = false

        for (key, value) in new where old[key] != value {
            switch (key, node.type) {
            case ("text", .text):
                changes.texts.append(["id": .number(Double(node.id)), "value": value])
            // Changes to the value of an ignored input are not recorded.
            case ("value", .input) where node.ignored, ("value", .slider) where node.ignored, ("checked", _) where node.ignored:
                break
            case ("value", .input):
                changes.inputs.append(InputChange(id: node.id, text: node.value ?? "", isChecked: false, isText: true, isSlider: false))
            case ("value", .slider):
                changes.inputs.append(InputChange(id: node.id, text: value.json(), isChecked: false, isText: false, isSlider: true))
            case ("checked", _):
                changes.inputs.append(InputChange(id: node.id, text: "", isChecked: node.checked ?? false, isText: false, isSlider: false))
            case ("scrollX", _) where scrolls, ("scrollY", _) where scrolls:
                scrolled = true
            case ("style", _):
                attributes["style"] = style(old[key], value)
            default:
                attributes[key] = value
            }
        }
        for key in old.keys where new[key] == nil {
            switch key {
            case "style": attributes["style"] = style(old[key], nil)
            // A property set to null is removed from the wireframe.
            default: attributes[key] = .null
            }
        }
        if scrolled, let scroll = node.scroll {
            changes.scrolls.append(ScrollChange(id: node.id, x: r1(scroll.x), y: r1(scroll.y)))
        }
        if !attributes.isEmpty {
            changes.attributes.append(["id": .number(Double(node.id)), "attributes": .object(attributes)])
        }
    }

    /// Style is merged one key at a time: only the keys that changed, and null for one that went away.
    private static func style(_ old: JSONValue?, _ new: JSONValue?) -> JSONValue {
        var before: [String: JSONValue] = [:]
        var after: [String: JSONValue] = [:]
        if case .object(let fields)? = old { before = fields }
        if case .object(let fields)? = new { after = fields }
        var changed: [String: JSONValue] = [:]
        for (key, value) in after where before[key] != value { changed[key] = value }
        for key in before.keys where after[key] == nil { changed[key] = .null }
        return .object(changed)
    }
}

/// Finds the wireframe under a point of the app's window (specs/format/events.md#touch-interaction).
enum HitTest {
    /// The topmost wireframe under `point`, or the root when nothing is.
    static func id(at point: CGPoint, in root: Node) -> Int {
        find(root, point) ?? root.id
    }

    /// - Parameter point: measured in the wireframe that holds `node`.
    private static func find(_ node: Node, _ point: CGPoint) -> Int? {
        var inner = CGPoint(x: point.x - node.frame.minX, y: point.y - node.frame.minY)
        let inside = inner.x >= 0 && inner.y >= 0 && inner.x < node.frame.width && inner.y < node.frame.height
        // What a view cuts off cannot be touched.
        if !inside, node.style.clip || node.scroll != nil { return nil }
        if let scroll = node.scroll {
            inner.x += scroll.x
            inner.y += scroll.y
        }
        // What a guest shows is drawn over the view's own children, and the host's copy of it says what
        // is where (specs/platforms/ios.md, A guest, rule 22). A touch that began on the view of a
        // guest that hands its touches over itself does not come here.
        if inside, let hit = node.guest?.hit(at: inner) { return hit }
        for child in node.children.reversed() {
            if let hit = find(child, inner) { return hit }
        }
        return inside ? node.id : nil
    }
}
