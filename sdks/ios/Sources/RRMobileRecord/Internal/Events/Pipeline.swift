import CoreGraphics
import Foundation

/// Turns what the main thread read into events, in order, on the SDK's queue. Everything here runs on
/// that queue. It keeps the last tree that was emitted, so a UI change is the difference from it and a
/// checkout can be written without reading the UI again.
final class Pipeline {
  private let options: RecordOptions
  let sampling: Sampling
  private let privacy: Privacy
  private let processors: [RecordPlugin.EventProcessor]
  private let deliver: (Event, Bool) -> Void

  private(set) var tree: Node?
  private var ids: Set<Int> = []
  /// The IDs of the wireframes of the native views inside what guests show. They are not in `tree`.
  var nativeIds: Set<Int> = []
  var meta: JSONValue = .null

  /// The copy of what each guest shows (feature spec 012, rule 17), by the guest.
  var guestTrees: [ObjectIdentifier: (guest: Guest, copy: GuestTree)] = [:]
  /// The guests whose view is in `tree`, with the ID of that view's wireframe, in the tree's order.
  var mounts: [(copy: GuestTree, host: Int)] = []
  /// Called when the copy of a guest's subtree is of no use and the guest has to hand it over again.
  var onTreeWanted: ((Guest) -> Void)?
  /// The toolkit of the host's own reading, and whether that reading recorded nothing but the views of guests.
  private(set) var hostToolkit = ""
  private(set) var guestsOnly = false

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
  static let sourceInteraction = 2
  private static let sourceScroll = 3
  private static let sourceResize = 4
  private static let sourceInput = 5
  static let sourceTouchMove = 6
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
  func snapshot(
    _ root: Node, meta: JSONValue, timestamp: Int64, isCheckout: Bool, guestsOnly: Bool = false
  ) {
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
        send(
          Event(type: event.type, data: event.data, timestamp: max(event.timestamp, timestamp)),
          false)
      }
      held.removeAll()
    }
  }

  /// Emits what changed since the last reading.
  func update(_ root: Node, timestamp: Int64, guestsOnly: Bool = false) {
    guard let old = tree else { return }
    privacy.apply(to: root)
    Ignored.hold(old: old, new: root)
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
  func rest(_ changes: Changes, _ timestamp: Int64) {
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
      if let waiting = waitingInputs.removeValue(forKey: id), known(id) {
        input(waiting.change, timestamp)
      }
      if known(id), sampling.allows(.blur) {
        incremental(
          [
            "source": .number(Double(Pipeline.sourceInteraction)),
            "type": .number(Double(TouchInteraction.blur.number)), "id": .number(Double(id)),
          ], timestamp)
      }
    }
    for id in changes.focused where sampling.allows(.focus) {
      incremental(
        [
          "source": .number(Double(Pipeline.sourceInteraction)),
          "type": .number(Double(TouchInteraction.focus.number)), "id": .number(Double(id)),
        ], timestamp)
    }
  }

  private func known(_ id: Int) -> Bool { ids.contains(id) || nativeIds.contains(id) }

  /// Called on every tick, also when nothing changed: emits what sampling held back.
  func tick(timestamp: Int64) {
    guard tree != nil else { return }
    waiting(timestamp)
    finish(timestamp)
  }

  /// The app's window changed size. The checkout that follows is a snapshot of its own.
  func resize(_ size: CGSize, timestamp: Int64) {
    guard tree != nil else { return }
    incremental(
      [
        "source": .number(Double(Pipeline.sourceResize)), "width": .number(r1(size.width)),
        "height": .number(r1(size.height)),
      ], timestamp)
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
    incremental(
      [
        "source": .number(Double(Pipeline.sourceScroll)), "id": .number(Double(scroll.id)),
        "x": .number(scroll.x), "y": .number(scroll.y),
      ], timestamp)
  }

  private func input(_ input: InputChange, _ timestamp: Int64) {
    incremental(
      [
        "source": .number(Double(Pipeline.sourceInput)), "id": .number(Double(input.id)),
        "text": .string(input.text), "isChecked": .bool(input.isChecked),
      ], timestamp)
  }

  func incremental(_ data: JSONValue, _ timestamp: Int64) {
    send(Event(type: Pipeline.incremental, data: data, timestamp: timestamp), false)
    incrementalSinceSnapshot += 1
    if let nth = options.checkoutEveryNth, incrementalSinceSnapshot >= nth { checkoutDue = true }
    if let nms = options.checkoutEveryNms, timestamp - lastSnapshotAt > Int64(nms) {
      checkoutDue = true
    }
  }

  /// A checkout is written after all the events of one reading, never between them: the tree kept
  /// here already holds everything those events say.
  func finish(_ timestamp: Int64) {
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

  static func collect(_ node: Node) -> Set<Int> {
    var ids: Set<Int> = []
    func add(_ node: Node) {
      ids.insert(node.id)
      node.children.forEach(add)
    }
    add(node)
    return ids
  }
}
