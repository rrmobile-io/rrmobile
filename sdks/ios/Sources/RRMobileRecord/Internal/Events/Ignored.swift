/// Keeps an ignored input as it was recorded (specs/api/privacy.md#ignore, rule 5). Its value shows in
/// more than its value: a slider's thumb sits where the value puts it, and a placeholder goes when
/// something is typed. So of an ignored input that is in the recording only the place, the size and the
/// focus change, until the next full snapshot.
enum Ignored {
  /// Gives each ignored input of `new` that `old` has what it was recorded with. It changes `new`, and
  /// shares the wireframes inside the input with `old`.
  static func hold(old: Node, new: Node) {
    var ignored: [Int: Node] = [:]
    var others: Set<Int> = []
    find(new, &ignored, &others)
    if !ignored.isEmpty { hold(old, ignored, others) }
  }

  /// True for a whole input: a text input, a switch or a slider, or the box a text field's input is in.
  private static func isInput(_ node: Node) -> Bool {
    if node.ownInput != nil { return true }
    switch node.type {
    case .input, .slider, .switchControl: return true
    default: return false
    }
  }

  /// Finds the ignored inputs, and the IDs of all other wireframes. In SwiftUI the marker reaches
  /// everything in the marked view, and has no effect on what is no input.
  private static func find(_ node: Node, _ ignored: inout [Int: Node], _ others: inout Set<Int>) {
    if isInput(node), (node.ownInput ?? node).ignored {
      ignored[node.id] = node
      return
    }
    others.insert(node.id)
    for child in node.children { find(child, &ignored, &others) }
  }

  private static func hold(_ old: Node, _ ignored: [Int: Node], _ others: Set<Int>) {
    if isInput(old), let now = ignored[old.id] {
      keep(now, as: old, others)
    } else {
      for child in old.children { hold(child, ignored, others) }
    }
  }

  /// A text field that begins to show a button beside its text becomes a box with the input in it. It
  /// is held as the input it was, so the type is taken over too.
  private static func keep(_ now: Node, as before: Node, _ others: Set<Int>) {
    let focused = (now.ownInput ?? now).focused
    now.takeLook(of: before)
    // What was inside it must not stand beside the same wireframe at another place.
    now.children = before.children.filter { !holds($0, others) }
    now.ownInput = nil
    now.focused = focused
    now.ignored = true
    guard let input = before.ownInput else { return }
    now.focused = false
    // `before` is in the tree the new one is compared with, so its input is not changed.
    let copy = Node(id: input.id, type: input.type, frame: input.frame)
    copy.takeLook(of: input)
    copy.children = input.children
    copy.focused = focused
    copy.ignored = true
    now.children = now.children.map { $0 === input ? copy : $0 }
    now.ownInput = copy
  }

  private static func holds(_ node: Node, _ ids: Set<Int>) -> Bool {
    ids.contains(node.id) || node.children.contains { holds($0, ids) }
  }
}

extension Node {
  /// Takes over what the wireframe of an input, or of the box around one, says about itself, but for
  /// its ID, its place, its size and its focus.
  fileprivate func takeLook(of other: Node) {
    type = other.type
    identifier = other.identifier
    style = other.style
    disabled = other.disabled
    scroll = other.scroll
    contentSize = other.contentSize
    masked = other.masked
    inputKind = other.inputKind
    keyboard = other.keyboard
    enterKey = other.enterKey
    isPassword = other.isPassword
    value = other.value
    checked = other.checked
    number = other.number
    minimum = other.minimum
    maximum = other.maximum
  }
}
