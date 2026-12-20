import UIKit

/// What tells one item of a display list from another (specs/platforms/ios.md#wireframe-ids).
struct ItemKey: Hashable {
    /// The `id` of the hosting view whose display list holds the item.
    let host: Int
    /// The identity SwiftUI gave the item, or 0 when it gave none.
    let identity: UInt32
    /// For an item with no identity: the `id` of the item around it, and its place among the items with no identity in it.
    let parent: Int
    let index: Int
    let kind: String
}

/// Gives every wireframe its `id` and keeps it for as long as the view lives. Used on the main thread only.
final class IDStore {
    /// The root wireframe.
    static let root = 1

    private var next = 2
    private let views = NSMapTable<UIView, NSNumber>(keyOptions: .weakMemory, valueOptions: .strongMemory)
    private let layers = NSMapTable<CALayer, NSNumber>(keyOptions: .weakMemory, valueOptions: .strongMemory)
    private let objects = NSMapTable<NSObject, NSNumber>(keyOptions: .weakMemory, valueOptions: .strongMemory)
    private var items: [ItemKey: Int] = [:]
    private var seen: Set<ItemKey> = []

    func id(for view: UIView) -> Int {
        if let known = views.object(forKey: view) { return known.intValue }
        let id = take()
        views.setObject(NSNumber(value: id), forKey: view)
        return id
    }

    /// The `id` of a layer the app added, kept for as long as the layer lives.
    func id(for layer: CALayer) -> Int {
        if let known = layers.object(forKey: layer) { return known.intValue }
        let id = take()
        layers.setObject(NSNumber(value: id), forKey: layer)
        return id
    }

    /// The `id` of another object that stands for a wireframe, such as a text attachment, kept for as long as it lives.
    func id(for object: NSObject) -> Int {
        if let known = objects.object(forKey: object) { return known.intValue }
        let id = take()
        objects.setObject(NSNumber(value: id), forKey: object)
        return id
    }

    func id(for key: ItemKey) -> Int {
        seen.insert(key)
        if let known = items[key] { return known }
        let id = take()
        items[key] = id
        return id
    }

    /// Forgets the items that the reading which just ended did not meet. An `id` is never given out twice.
    func endReading() {
        if items.count != seen.count { items = items.filter { seen.contains($0.key) } }
        seen.removeAll(keepingCapacity: true)
    }

    private func take() -> Int {
        defer { next += 1 }
        return next
    }
}
