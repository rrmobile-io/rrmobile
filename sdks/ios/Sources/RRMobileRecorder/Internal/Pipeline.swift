import CoreGraphics
import Foundation

/// Where a finger was, as the main thread saw it.
struct TouchPosition {
    /// Measured from the top left corner of the app's window.
    let point: CGPoint
    /// When, in milliseconds since the Unix epoch.
    let at: Int64
    /// The number the format gives the finger: 0 for the first one down.
    let finger: Int
}

/// Turns what the main thread read into events, in order, on the SDK's queue. Everything here runs on
/// that queue. It keeps the last tree that was emitted, so a UI change is the difference from it and a
/// checkout can be written without reading the UI again.
final class Pipeline {
    private let options: RecordOptions
    private let sampling: Sampling
    private let privacy: Privacy
    private let processors: [RecordPlugin.EventProcessor]
    private let deliver: (Event, Bool) -> Void

    private var tree: Node?
    private var ids: Set<Int> = []
    /// The IDs of the wireframes of the native views inside what guests show. They are not in `tree`.
    private var nativeIds: Set<Int> = []
    private var meta: JSONValue = .null

    /// The copy of what each guest shows (feature spec 012, rule 17), by the guest.
    private var guestTrees: [ObjectIdentifier: (guest: Guest, copy: GuestTree)] = [:]
    /// The guests whose view is in `tree`, with the ID of that view's wireframe, in the tree's order.
    private var mounts: [(copy: GuestTree, host: Int)] = []
    /// Called when the copy of a guest's subtree is of no use and the guest has to hand it over again.
    var onTreeWanted: ((Guest) -> Void)?
    /// The toolkit of the host's own reading, and whether that reading recorded nothing but the views of guests.
    private var hostToolkit = ""
    private var guestsOnly = false

    /// Custom, annotation and plugin events that arrived before the first full snapshot.
    private var held: [Event] = []

    private var incrementalSinceSnapshot = 0
    private var lastSnapshotAt: Int64 = 0
    private var checkoutDue = false

    private var lastScrollAt: [Int: Int64] = [:]
    private var waitingScrolls: [Int: ScrollChange] = [:]
    /// With `sampling.input` set to last: the latest value of each input still being edited, and since when.
    private var waitingInputs: [Int: (change: InputChange, since: Int64)] = [:]

    static let fullSnapshot = 2
    static let incremental = 3
    static let metaEvent = 4
    private static let sourceInteraction = 2
    private static let sourceScroll = 3
    private static let sourceResize = 4
    private static let sourceInput = 5
    private static let sourceTouchMove = 6
    /// A slider has no focus to lose. It is done when it has not moved for this long.
    private static let sliderSettle: Int64 = 300

    init(options: RecordOptions, send: @escaping (Event, Bool) -> Void) {
        self.options = options
        sampling = options.sampling
        privacy = Privacy(options: options)
        processors = options.plugins.compactMap(\.eventProcessor)
        deliver = send
    }

    /// Every event passes each plugin's event processor, in the order the plugins were given, and then
    /// goes to `emit` (specs/api/plugins.md#event-processor). It is masked by then.
    private func send(_ event: Event, _ isCheckout: Bool) {
        var processed = event
        for processor in processors {
            do {
                processed = try processor(processed)
            } catch {
                // A failed event processor is skipped for this event.
                options.errorHandler?(error)
            }
        }
        deliver(processed, isCheckout)
    }

    /// Emits a meta event and a full snapshot of `root`. `guestsOnly` says that the reading recorded
    /// nothing a native view shows but the views of guests: the meta event's `toolkit` is then the
    /// guests' alone (feature spec 012, rule 49).
    func snapshot(_ root: Node, meta: JSONValue, timestamp: Int64, isCheckout: Bool, guestsOnly: Bool = false) {
        let first = tree == nil
        privacy.apply(to: root)
        mount(root)
        tree = root
        ids = Pipeline.collect(root)
        self.meta = meta
        if case .string(let toolkit)? = meta["rrmobile"]?["toolkit"] { hostToolkit = toolkit }
        self.guestsOnly = guestsOnly
        for mount in mounts { natives(mount.copy, timestamp, emit: false) }
        retool()
        // The snapshot holds every value as it is now, so nothing older is still owed.
        waitingScrolls.removeAll()
        waitingInputs.removeAll()
        writeSnapshot(timestamp, isCheckout: isCheckout)
        if first {
            // The first two events are always the meta event and the snapshot. What the app added
            // before them follows now, no earlier than they are.
            for event in held {
                send(Event(type: event.type, data: event.data, timestamp: max(event.timestamp, timestamp)), false)
            }
            held.removeAll()
        }
    }

    /// Emits what changed since the last reading.
    func update(_ root: Node, timestamp: Int64, guestsOnly: Bool = false) {
        guard let old = tree else { return }
        privacy.apply(to: root)
        mount(root)
        let changes = Differ.diff(old: old, new: root)
        tree = root
        ids = changes.ids
        self.guestsOnly = guestsOnly
        retool()

        if changes.hasMutation { incremental(changes.mutation, timestamp) }
        rest(changes, timestamp)
        for mount in mounts { natives(mount.copy, timestamp, emit: true) }
        if lastScrollAt.count > 64 { lastScrollAt = lastScrollAt.filter { known($0.key) } }
        waiting(timestamp)
        finish(timestamp)
    }

    /// The scrolls, the input values and the changes of focus of one comparison, after its UI change.
    private func rest(_ changes: Changes, _ timestamp: Int64) {
        for scroll in changes.scrolls {
            if let last = lastScrollAt[scroll.id], timestamp - last < Int64(sampling.scroll) {
                waitingScrolls[scroll.id] = scroll
            } else {
                waitingScrolls[scroll.id] = nil
                self.scroll(scroll, timestamp)
            }
        }
        for input in changes.inputs {
            if sampling.input == .all || !(input.isText || input.isSlider) {
                self.input(input, timestamp)
            } else {
                waitingInputs[input.id] = (input, timestamp)
            }
        }
        for id in changes.blurred {
            // Editing ended: the last value of the input goes out before the blur.
            if let waiting = waitingInputs.removeValue(forKey: id), known(id) { input(waiting.change, timestamp) }
            if known(id), sampling.allows(.blur) {
                incremental(["source": .number(Double(Pipeline.sourceInteraction)), "type": .number(Double(TouchInteraction.blur.number)), "id": .number(Double(id))], timestamp)
            }
        }
        for id in changes.focused where sampling.allows(.focus) {
            incremental(["source": .number(Double(Pipeline.sourceInteraction)), "type": .number(Double(TouchInteraction.focus.number)), "id": .number(Double(id))], timestamp)
        }
    }

    private func known(_ id: Int) -> Bool { ids.contains(id) || nativeIds.contains(id) }

    private func renumber() {
        var all: Set<Int> = []
        for mount in mounts { for node in mount.copy.placed.values { all.formUnion(Pipeline.collect(node)) } }
        nativeIds = all
    }

    /// Brings the native views inside a guest's subtree in step with the host's last reading of them
    /// (feature spec 012, rule 33). Each hangs under the guest's wireframe that stands for it, for as long
    /// as the copy holds that wireframe: a native view whose wireframe the guest took out went with it,
    /// and is added again when the wireframe is back. With `emit` what changed goes into the recording;
    /// without, only the copy follows, for a snapshot that is about to be written or a subtree that is
    /// not in the recording yet.
    private func natives(_ copy: GuestTree, _ timestamp: Int64, emit: Bool) {
        if copy.read.isEmpty, copy.placed.isEmpty { return }
        var changes = Changes()
        for (anchor, was) in copy.placed where !copy.read.contains(where: { $0.anchor == anchor }) {
            // No longer named by the guest, or no longer on the screen.
            if copy.has(anchor), copy.has(was.id) { changes.removes.append(Pipeline.removal(of: was.id, under: anchor)) }
            copy.placed[anchor] = nil
        }
        for native in copy.read {
            let anchor = native.anchor
            guard copy.has(anchor) else {
                copy.placed[anchor] = nil
                continue
            }
            let was = copy.placed[anchor].flatMap { copy.has($0.id) ? $0 : nil }
            // Nothing was read since: only a wireframe the guest took out and put back needs its native view again.
            if was === native.node { continue }
            let node = native.node
            if let was, was.id == node.id, was.type == node.type {
                let inside = Differ.diff(old: was, new: node)
                changes.removes += inside.removes
                changes.adds += inside.adds
                changes.texts += inside.texts
                changes.attributes += inside.attributes
                changes.inputs += inside.inputs
                changes.scrolls += inside.scrolls
                changes.focused += inside.focused
                changes.blurred += inside.blurred
            } else {
                if let was { changes.removes.append(Pipeline.removal(of: was.id, under: anchor)) }
                changes.adds.append(["parentId": .number(Double(anchor)), "nextId": .null, "node": node.json])
            }
            copy.placed[anchor] = node
        }
        renumber()
        if changes.hasMutation {
            let data = changes.mutation
            copy.apply(data)
            if emit { incremental(data, timestamp) }
        }
        if emit { rest(changes, timestamp) }
    }

    /// Writes each native view into the copy as it is now, for a full snapshot: the copy follows the UI
    /// changes of a native view, and not its scroll positions and input values.
    private func settle(_ copy: GuestTree) {
        guard !copy.placed.isEmpty else { return }
        var removes: [JSONValue] = []
        var adds: [JSONValue] = []
        for (anchor, node) in copy.placed where copy.has(anchor) {
            if copy.has(node.id) { removes.append(Pipeline.removal(of: node.id, under: anchor)) }
            adds.append(["parentId": .number(Double(anchor)), "nextId": .null, "node": node.json])
        }
        guard !adds.isEmpty else { return }
        copy.apply(["source": 0, "removes": .array(removes), "adds": .array(adds), "texts": [], "attributes": []])
    }

    private static func removal(of id: Int, under parent: Int) -> JSONValue {
        ["parentId": .number(Double(parent)), "id": .number(Double(id))]
    }

    // MARK: Guests

    /// A guest's whole subtree (feature spec 012, rule 19): `node` is a wireframe with everything inside
    /// it, or nil when the guest shows nothing. It replaces what the guest showed before.
    func guestTree(_ guest: Guest, _ node: JSONValue?, toolkit: String, timestamp: Int64) {
        let copy = self.copy(of: guest)
        let before = copy.rootId
        copy.replace(node)
        copy.toolkit = toolkit
        // The native views inside the old subtree went with it. They are in the new one from the start.
        copy.placed.removeAll()
        guard tree != nil, let host = host(of: copy) else { return }
        natives(copy, timestamp, emit: false)
        retool()
        let inside = copy.json
        if before == nil, inside == nil { return }
        let removes: [JSONValue] = before.map { [["parentId": .number(Double(host)), "id": .number(Double($0))]] } ?? []
        let adds: [JSONValue] = inside.map { [["parentId": .number(Double(host)), "nextId": .null, "node": $0]] } ?? []
        incremental(["source": 0, "removes": .array(removes), "adds": .array(adds), "texts": [], "attributes": []], timestamp)
        finish(timestamp)
    }

    /// The `data` of one incremental event that a guest hands over (rules 15 and 16). It is emitted as
    /// it is, and the copy of the guest's subtree follows it. Dropped while the guest has handed over no
    /// subtree, and while its view is not in the recording.
    func guestChange(_ guest: Guest, _ data: JSONValue, timestamp: Int64) {
        guard let copy = guestTrees[ObjectIdentifier(guest)]?.copy, !copy.isEmpty else { return }
        let before = copy.rootId
        copy.apply(data)
        let host = host(of: copy)
        if copy.broken {
            // The change names a wireframe the copy does not have. What was emitted for the guest is
            // taken out, and the guest hands over its whole subtree again.
            if tree != nil, let host, let before {
                incremental(Pipeline.removal(of: before, from: host), timestamp)
                finish(timestamp)
            }
            copy.replace(nil)
            copy.placed.removeAll()
            onTreeWanted?(guest)
            return
        }
        guard tree != nil, host != nil else { return }
        incremental(data, timestamp)
        // A wireframe the guest added, or took out and added again, gets its native view (again).
        natives(copy, timestamp, emit: true)
        finish(timestamp)
    }

    /// A guest left the recording (rule 4): what it showed is taken out.
    func guestLeft(_ guest: Guest, timestamp: Int64) {
        guard let copy = guestTrees.removeValue(forKey: ObjectIdentifier(guest))?.copy else { return }
        let before = copy.rootId
        let host = host(of: copy)
        mounts.removeAll { $0.copy === copy }
        // The wireframe of its view may live on in `tree` for one more reading. It is empty from now on.
        copy.replace(nil)
        copy.placed.removeAll()
        copy.read = []
        renumber()
        guard tree != nil, let host, let before else { return }
        retool()
        incremental(Pipeline.removal(of: before, from: host), timestamp)
        finish(timestamp)
    }

    private static func removal(of id: Int, from host: Int) -> JSONValue {
        ["source": 0, "removes": [["parentId": .number(Double(host)), "id": .number(Double(id))]], "adds": [], "texts": [], "attributes": []]
    }

    private func copy(of guest: Guest) -> GuestTree {
        let key = ObjectIdentifier(guest)
        if let known = guestTrees[key] { return known.copy }
        let copy = GuestTree()
        guestTrees[key] = (guest, copy)
        return copy
    }

    private func host(of copy: GuestTree) -> Int? {
        mounts.first { $0.copy === copy }?.host
    }

    /// Finds the views of guests in the tree that was just read, and gives each the copy of what its
    /// guest shows.
    private func mount(_ root: Node) {
        mounts.removeAll(keepingCapacity: true)
        func find(_ node: Node) {
            if let guest = node.guestKey {
                let copy = self.copy(of: guest)
                node.guest = copy
                copy.read = node.natives ?? []
                mounts.append((copy, node.id))
            }
            node.children.forEach(find)
        }
        find(root)
    }

    /// The meta event's `toolkit`: the host's, then each guest's, joined by `+`. A screen whose only
    /// native content is the view of a guest has the guest's alone (rule 49).
    private func toolkit() -> String {
        var guests: [String] = []
        for mount in mounts where !mount.copy.toolkit.isEmpty && !mount.copy.isEmpty && !guests.contains(mount.copy.toolkit) {
            guests.append(mount.copy.toolkit)
        }
        if guests.isEmpty { return hostToolkit }
        return (guestsOnly ? guests : [hostToolkit] + guests).joined(separator: "+")
    }

    /// Keeps the meta event that goes with the tree in step with the toolkits on the screen.
    private func retool() {
        guard case .object(var fields) = meta, case .object(var about)? = fields["rrmobile"] else { return }
        let toolkit = JSONValue.string(toolkit())
        guard about["toolkit"] != toolkit else { return }
        about["toolkit"] = toolkit
        fields["rrmobile"] = .object(about)
        meta = .object(fields)
    }

    /// Called on every tick, also when nothing changed: emits what sampling held back.
    func tick(timestamp: Int64) {
        guard tree != nil else { return }
        waiting(timestamp)
        finish(timestamp)
    }

    /// A finger went down, came up or was taken away.
    func touch(_ interaction: TouchInteraction, at point: CGPoint, pointerType: Int, finger: Int, timestamp: Int64) {
        guard let tree, sampling.allows(interaction) else { return }
        incremental([
            "source": .number(Double(Pipeline.sourceInteraction)),
            "type": .number(Double(interaction.number)),
            "id": .number(Double(HitTest.id(at: point, in: tree))),
            "x": .number(r1(point.x)),
            "y": .number(r1(point.y)),
            "pointerType": .number(Double(pointerType)),
            "pointerId": .number(Double(finger)),
        ], timestamp)
        finish(timestamp)
    }

    /// Where the fingers went, oldest first.
    func moves(_ positions: [TouchPosition], timestamp: Int64) {
        guard let tree, !positions.isEmpty else { return }
        let list: [JSONValue] = positions.map { position in
            var entry: [String: JSONValue] = [
                "x": .number(r1(position.point.x)),
                "y": .number(r1(position.point.y)),
                "id": .number(Double(HitTest.id(at: position.point, in: tree))),
                "timeOffset": .number(Double(min(0, position.at - timestamp))),
            ]
            // Left out for the first finger.
            if position.finger != 0 { entry["pointerId"] = .number(Double(position.finger)) }
            return .object(entry)
        }
        incremental(["source": .number(Double(Pipeline.sourceTouchMove)), "positions": .array(list)], timestamp)
        finish(timestamp)
    }

    /// The app's window changed size. The checkout that follows is a snapshot of its own.
    func resize(_ size: CGSize, timestamp: Int64) {
        guard tree != nil else { return }
        incremental(["source": .number(Double(Pipeline.sourceResize)), "width": .number(r1(size.width)), "height": .number(r1(size.height))], timestamp)
    }

    /// A custom, annotation or plugin event. These do not count towards a checkout.
    func extra(_ event: Event) {
        if tree == nil { held.append(event) } else { send(event, false) }
    }

    private func waiting(_ timestamp: Int64) {
        for (id, scroll) in waitingScrolls.sorted(by: { $0.key < $1.key }) {
            if !known(id) {
                waitingScrolls[id] = nil
            } else if timestamp - (lastScrollAt[id] ?? 0) >= Int64(sampling.scroll) {
                waitingScrolls[id] = nil
                self.scroll(scroll, timestamp)
            }
        }
        for (id, waiting) in waitingInputs.sorted(by: { $0.key < $1.key }) {
            if !known(id) {
                waitingInputs[id] = nil
            } else if waiting.change.isSlider, timestamp - waiting.since >= Pipeline.sliderSettle {
                waitingInputs[id] = nil
                input(waiting.change, timestamp)
            }
        }
    }

    private func scroll(_ scroll: ScrollChange, _ timestamp: Int64) {
        lastScrollAt[scroll.id] = timestamp
        incremental(["source": .number(Double(Pipeline.sourceScroll)), "id": .number(Double(scroll.id)), "x": .number(scroll.x), "y": .number(scroll.y)], timestamp)
    }

    private func input(_ input: InputChange, _ timestamp: Int64) {
        incremental(["source": .number(Double(Pipeline.sourceInput)), "id": .number(Double(input.id)), "text": .string(input.text), "isChecked": .bool(input.isChecked)], timestamp)
    }

    private func incremental(_ data: JSONValue, _ timestamp: Int64) {
        send(Event(type: Pipeline.incremental, data: data, timestamp: timestamp), false)
        incrementalSinceSnapshot += 1
        if let nth = options.checkoutEveryNth, incrementalSinceSnapshot >= nth { checkoutDue = true }
        if let nms = options.checkoutEveryNms, timestamp - lastSnapshotAt > Int64(nms) { checkoutDue = true }
    }

    /// A checkout is written after all the events of one reading, never between them: the tree kept
    /// here already holds everything those events say.
    private func finish(_ timestamp: Int64) {
        if checkoutDue { writeSnapshot(timestamp, isCheckout: true) }
    }

    private func writeSnapshot(_ timestamp: Int64, isCheckout: Bool) {
        guard let tree else { return }
        for mount in mounts { settle(mount.copy) }
        incrementalSinceSnapshot = 0
        lastSnapshotAt = timestamp
        checkoutDue = false
        send(Event(type: Pipeline.metaEvent, data: meta, timestamp: timestamp), isCheckout)
        let full: JSONValue = ["node": tree.json, "initialOffset": ["top": 0, "left": 0]]
        send(Event(type: Pipeline.fullSnapshot, data: full, timestamp: timestamp), isCheckout)
    }

    private static func collect(_ node: Node) -> Set<Int> {
        var ids: Set<Int> = []
        func add(_ node: Node) {
            ids.insert(node.id)
            node.children.forEach(add)
        }
        add(node)
        return ids
    }
}
