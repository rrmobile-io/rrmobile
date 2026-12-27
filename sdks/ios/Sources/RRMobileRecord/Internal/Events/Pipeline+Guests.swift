import Foundation

/// What guests show, in the events of the recording (feature spec 012).
extension Pipeline {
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
    let removes: [JSONValue] =
      before.map { [["parentId": .number(Double(host)), "id": .number(Double($0))]] } ?? []
    let adds: [JSONValue] =
      inside.map { [["parentId": .number(Double(host)), "nextId": .null, "node": $0]] } ?? []
    incremental(
      [
        "source": 0, "removes": .array(removes), "adds": .array(adds), "texts": [],
        "attributes": [],
      ], timestamp)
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
    [
      "source": 0, "removes": [["parentId": .number(Double(host)), "id": .number(Double(id))]],
      "adds": [], "texts": [], "attributes": [],
    ]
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
  func mount(_ root: Node) {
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
    for mount in mounts
    where !mount.copy.toolkit.isEmpty && !mount.copy.isEmpty && !guests.contains(mount.copy.toolkit)
    {
      guests.append(mount.copy.toolkit)
    }
    if guests.isEmpty { return hostToolkit }
    return (guestsOnly ? guests : [hostToolkit] + guests).joined(separator: "+")
  }

  /// Keeps the meta event that goes with the tree in step with the toolkits on the screen.
  func retool() {
    guard case .object(var fields) = meta, case .object(var about)? = fields["rrmobile"] else {
      return
    }
    let toolkit = JSONValue.string(toolkit())
    guard about["toolkit"] != toolkit else { return }
    about["toolkit"] = toolkit
    fields["rrmobile"] = .object(about)
    meta = .object(fields)
  }

  private func renumber() {
    var all: Set<Int> = []
    for mount in mounts {
      for node in mount.copy.placed.values { all.formUnion(Pipeline.collect(node)) }
    }
    nativeIds = all
  }

  /// Brings the native views inside a guest's subtree in step with the host's last reading of them
  /// (feature spec 012, rule 33). Each hangs under the guest's wireframe that stands for it, for as long
  /// as the copy holds that wireframe: a native view whose wireframe the guest took out went with it,
  /// and is added again when the wireframe is back. With `emit` what changed goes into the recording;
  /// without, only the copy follows, for a snapshot that is about to be written or a subtree that is
  /// not in the recording yet.
  func natives(_ copy: GuestTree, _ timestamp: Int64, emit: Bool) {
    if copy.read.isEmpty, copy.placed.isEmpty { return }
    var changes = Changes()
    for (anchor, was) in copy.placed where !copy.read.contains(where: { $0.anchor == anchor }) {
      // No longer named by the guest, or no longer on the screen.
      if copy.has(anchor), copy.has(was.id) {
        changes.removes.append(Pipeline.removal(of: was.id, under: anchor))
      }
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
      // An ignored input stays as it was recorded until the next full snapshot.
      if let was, emit { Ignored.hold(old: was, new: node) }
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
        changes.adds.append([
          "parentId": .number(Double(anchor)), "nextId": .null, "node": node.json,
        ])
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
  func settle(_ copy: GuestTree) {
    guard !copy.placed.isEmpty else { return }
    var removes: [JSONValue] = []
    var adds: [JSONValue] = []
    for (anchor, node) in copy.placed where copy.has(anchor) {
      if copy.has(node.id) { removes.append(Pipeline.removal(of: node.id, under: anchor)) }
      adds.append(["parentId": .number(Double(anchor)), "nextId": .null, "node": node.json])
    }
    guard !adds.isEmpty else { return }
    copy.apply([
      "source": 0, "removes": .array(removes), "adds": .array(adds), "texts": [], "attributes": [],
    ])
  }

  private static func removal(of id: Int, under parent: Int) -> JSONValue {
    ["parentId": .number(Double(parent)), "id": .number(Double(id))]
  }
}
