import UIKit

/// The items of a display list, with what the markers among them mark.
extension TreeReader {
  func items(of list: Any, host: Int, parent: Int, context: Context) throws -> [Node] {
    guard let items = Reflect.child(list, SwiftUINames.items) else { return [] }
    let all = Mirror(reflecting: items).children.map(\.value)
    var unnamed = 0
    if all.count == 1 {
      // One item marks nothing. A marker's view that is alone in a list, as in an effect SwiftUI
      // put around it, is handed to the list around that.
      guard
        let node = try item(all[0], host: host, parent: parent, unnamed: &unnamed, context: context)
      else { return [] }
      if node.edge != nil { return [node] }
      var nodes: [Node] = []
      TreeReader.append(node, to: &nodes)
      return nodes
    }
    var at = 0
    return try read(
      Run(all), &at, to: all.count, host: host, parent: parent, unnamed: &unnamed, context: context)
  }

  /// One of the two views of a marker, as an item of a display list.
  private struct Edge {
    let view: MarkerView
    /// The box of the marked view, in the list that holds the item.
    let frame: CGRect
  }

  /// The items of one display list, and what is known of each: not looked at yet, no view of a
  /// marker, or one. A marker's view is found when its item is read, so a list without markers
  /// costs nothing more. Only what a marker marks is looked at ahead, to find the marker's end.
  private final class Run {
    let items: [Any]
    var edges: [Edge??]

    init(_ items: [Any]) {
      self.items = items
      edges = Array(repeating: nil, count: items.count)
    }
  }

  private func edge(_ run: Run, _ index: Int) -> Edge? {
    if let known = run.edges[index] { return known }
    let found = edge(in: run.items[index])
    run.edges[index] = .some(found)
    return found
  }

  /// Where the marker that starts before `at` ends, when its second view is in the list before `limit`.
  private func end(of pair: MarkerPair?, in run: Run, from at: Int, before limit: Int) -> Int? {
    guard let pair, at < limit else { return nil }
    // A marker around all of a stack ends with the list. Looking there first saves a look at every item.
    if let last = edge(run, limit - 1), !last.view.isStart, last.view.pair === pair {
      return limit - 1
    }
    return (at..<limit).first { index in
      guard let edge = edge(run, index) else { return false }
      return !edge.view.isStart && edge.view.pair === pair
    }
  }

  /// True when what lies from `at` to `end` is one view: one item, or all that one marker marks.
  /// A marker around it is then on that view itself, not around it.
  private func isOneView(_ run: Run, from at: Int, to end: Int) -> Bool {
    guard at < end else { return false }
    guard let edge = edge(run, at) else { return at + 1 == end }
    guard edge.view.isStart,
      let inner = self.end(of: edge.view.pair, in: run, from: at + 1, before: end)
    else { return false }
    return inner + 1 == end
  }

  /// The marker view an item is, or holds as its only item, found without reading the item.
  private func edge(in item: Any, depth: Int = 0) -> Edge? {
    guard let frame = Reflect.child(item, SwiftUINames.frame) as? CGRect,
      let value = Reflect.child(item, SwiftUINames.value)
    else { return nil }
    let (caseName, payload) = Reflect.enumCase(value)
    guard let payload else { return nil }
    switch caseName {
    case SwiftUINames.content:
      guard let contentValue = Reflect.child(payload, SwiftUINames.value) else { return nil }
      let (kind, inner) = Reflect.enumCase(contentValue)
      guard kind == "platformView", let inner,
        let view = Reflect.child(inner, "platformView") as? UIView
      else { return nil }
      guard
        let marker = (view as? MarkerView)
          ?? view.subviews.lazy.compactMap({ $0 as? MarkerView }).first
      else { return nil }
      return Edge(view: marker, frame: frame)
    case SwiftUINames.effect:
      // SwiftUI can put the view into an effect of its own, such as the one that takes no touches.
      guard depth < 4, let list = Reflect.child(payload, ".1"),
        let items = Reflect.child(list, SwiftUINames.items)
      else { return nil }
      let children = Mirror(reflecting: items).children
      guard children.count == 1, let only = children.first,
        let inner = edge(in: only.value, depth: depth + 1)
      else { return nil }
      return Edge(view: inner.view, frame: inner.frame.offsetBy(dx: frame.minX, dy: frame.minY))
    default:
      return nil
    }
  }

  /// Reads the items of a list from `at` on: to the end of the list, or to the end of the marker that
  /// was opened last. What lies between the two views of a marker is the marked view
  /// (specs/platforms/ios.md#markers).
  private func read(
    _ run: Run, _ at: inout Int, to end: Int, host: Int, parent: Int, unnamed: inout Int,
    context: Context
  ) throws -> [Node] {
    var nodes: [Node] = []
    while at < end {
      let index = at
      at += 1
      var edge: Edge?
      if let known = run.edges[index], let found = known {
        // Seen while looking ahead for the end of a marker.
        edge = found
      } else if let node = try self.item(
        run.items[index], host: host, parent: parent, unnamed: &unnamed, context: context)
      {
        if let view = node.edge {
          edge = Edge(view: view, frame: node.frame)
          run.edges[index] = .some(edge)
        } else {
          TreeReader.append(node, to: &nodes)
        }
      }
      guard let edge else { continue }
      if edge.view.isStart {
        try marked(
          by: edge, run, &at, to: end, host: host, parent: parent, unnamed: &unnamed,
          context: context, into: &nodes)
      } else {
        // The second view of a marker whose first view is not in this list.
        nodes = closed(nodes, by: edge)
      }
    }
    return nodes
  }

  /// Reads what a marker marks, from the item after its first view on, and adds it to `nodes`.
  private func marked(
    by edge: Edge, _ run: Run, _ at: inout Int, to limit: Int, host: Int, parent: Int,
    unnamed: inout Int,
    context: Context, into nodes: inout [Node]
  ) throws {
    // A marker whose second view is not in this list, or lies after the end of a marker around it,
    // reaches to that end when it hides something, and marks nothing when it does not.
    let found = self.end(of: edge.view.pair, in: run, from: at, before: limit)
    let end = found ?? limit
    let oneView = found != nil && isOneView(run, from: at, to: end)

    var inner = context
    // A marker is not a view: a marker around this one is on the same view when this one holds one.
    inner.unmaskedItself = context.unmaskedItself && oneView
    var blocks = false
    var identifier: String?
    switch edge.view.kind {
    case .block:
      blocks = true
    case .ignore:
      inner.ignore = true
    case .mask:
      inner.mask = true
      inner.unmaskedItself = false
    case .unmask:
      guard found != nil else { return }
      inner.mask = false
      inner.unmaskedItself = oneView
    case .imageUrl:
      guard found != nil else { return }
    case .identifier(let given):
      guard !given.isEmpty else { break }
      if found != nil { identifier = given }
      if options.blockSelector.contains(where: { $0.matches(given) }) { blocks = true }
      // An unmask marker on the same view decides before a selector does.
      if !context.unmaskedItself, options.maskTextSelector.contains(where: { $0.matches(given) }) {
        inner.mask = true
      }
      if options.ignoreSelector.contains(where: { $0.matches(given) }) { inner.ignore = true }
    }

    if blocks {
      // Nothing of a blocked view is read. The pages of recorded web views in it are not recorded either.
      let skipped = found.map { $0 + 1 } ?? limit
      if at < skipped { blockWebViews(in: run.items[at..<skipped]) }
      at = skipped
      guard edge.frame.width > 0, edge.frame.height > 0 else { return }
      let node = Node(id: ids.id(for: edge.view), type: .placeholder, frame: edge.frame)
      node.label = "blocked"
      nodes.append(node)
      return
    }

    let inside = try read(
      run, &at, to: end, host: host, parent: parent, unnamed: &unnamed, context: inner)
    if found != nil { at = end + 1 }
    if case .imageUrl(let url) = edge.view.kind, let address = TreeReader.networkAddress(url),
      let picture = TreeReader.picture(in: inside)
    {
      picture.src = address
      picture.hasNetworkSrc = true
    }
    // What lies over a scrolling view comes with it and does not count.
    let own = inside.filter { !$0.floats }
    if edge.view.kind == .unmask, own.count == 1 {
      // The marker is on an input itself when the input is all it marks.
      let input = own[0].type == .input ? own[0] : own[0].ownInput
      input?.unmaskedItself = true
    }
    guard let identifier else {
      nodes.append(contentsOf: inside)
      return
    }
    // One wireframe takes the identifier itself. More than one are put into a view that has it.
    if own.count == 1 {
      let target = own[0].ownInput ?? own[0]
      if target.identifier == nil { target.identifier = identifier }
      if target.identifier == identifier {
        nodes.append(contentsOf: inside)
        return
      }
    }
    guard !inside.isEmpty else { return }
    let node = Node(id: ids.id(for: edge.view), type: .view, frame: edge.frame)
    node.identifier = identifier
    for child in inside {
      child.frame.origin.x -= edge.frame.minX
      child.frame.origin.y -= edge.frame.minY
    }
    node.children = inside
    nodes.append(node)
  }

  /// What was read before the second view of a marker whose first view is not in the list. A marker
  /// that hides something is taken to reach back to the start of what was read, so that nothing gets
  /// out that it was meant to hide.
  private func closed(_ nodes: [Node], by edge: Edge) -> [Node] {
    func each(_ node: Node, _ change: (Node) -> Void) {
      change(node)
      for child in node.children { each(child, change) }
    }
    var blocks = false
    var masks = false
    var ignores = false
    switch edge.view.kind {
    case .block: blocks = true
    case .mask: masks = true
    case .ignore: ignores = true
    case .unmask, .imageUrl: break
    case .identifier(let given):
      blocks = options.blockSelector.contains { $0.matches(given) }
      masks = options.maskTextSelector.contains { $0.matches(given) }
      ignores = options.ignoreSelector.contains { $0.matches(given) }
    }
    if blocks {
      for node in nodes { each(node) { if let key = $0.webKey { webViews[key] = true } } }
      guard edge.frame.width > 0, edge.frame.height > 0 else { return [] }
      let node = Node(id: ids.id(for: edge.view), type: .placeholder, frame: edge.frame)
      node.label = "blocked"
      return [node]
    }
    for node in nodes {
      each(node) {
        if masks {
          $0.maskDecision = true
          $0.unmaskedItself = false
          if $0.type == .image { $0.src = nil }
        }
        if ignores { $0.ignored = true }
      }
    }
    return nodes
  }
}
