import UIKit

/// What is inside a view, and how it joins the wireframe around it.
extension TreeReader {
  /// What a view with no reader of its own shows.
  func ownContent(of view: UIView, node: Node, context: Context) throws {
    // The shapes of react-native-svg, which the library's own views hold (feature spec 010, rule 34).
    if svgContent(of: view, node: node, traits: context.appearance ?? view.traitCollection) {
      return
    }
    // A view of its own: what its layer draws, its drawing in code, and the layers the app added
    // among its subviews (specs/feature-specs/009-uikit.md, rules 12 to 21).
    try ownLayer(of: view, node: node, context: context)
    if node.children.isEmpty, let mask = view.layer.mask, TreeReader.holdsNothing(view.layer),
      let letters = letters(
        of: mask, filling: node, box: view.bounds, context: context,
        traits: context.appearance ?? view.traitCollection)
    {
      // A view cut to the letters of a text (specs/feature-specs/009-uikit.md, rule 15).
      node.children = [letters]
    } else {
      node.children += try children(
        of: view, context: context, layers: Layers.isApps(view) && !context.insideUIKitPart)
    }
    // A React Native <Text> cuts what it draws at its box, where a text that fits shows nothing
    // of it: only a text that was cut short, or one whose letters are taller than its lines, is
    // recorded as cut (feature spec 010, rule 9). The replay lays the text out again, and a
    // line of it may come out a little wider.
    if node.style.clip, ReactNative.isParagraph(view), node.style.borderRadius == nil,
      !node.children.contains(where: {
        $0.type != .text || $0.wholeText != nil || $0.style.clip
          || TreeReader.lettersLeaveLines($0)
      })
    {
      node.style.clip = false
    }
    // The identifiers of a React Native <Text> are its text's, on which a keyword masks it
    // (specs/platforms/ios.md#identifiers, rule 7).
    if node.identifier != nil, ReactNative.isParagraph(view),
      node.children.contains(where: { $0.type == .text && $0.identifier == node.identifier })
    {
      node.identifier = nil
      node.otherIdentifier = nil
    }
  }

  /// What a view's own layer draws, when its class is one the app chose (`layerClass`), and a
  /// placeholder for what the view draws in code. They lie behind the view's subviews
  /// (specs/feature-specs/009-uikit.md, rules 14, 18 and 19).
  private func ownLayer(of view: UIView, node: Node, context: Context) throws {
    let layer = view.layer
    let traits = context.appearance ?? view.traitCollection
    let apps = Layers.isApps(view) && !context.insideUIKitPart
    var draws = apps && Layers.drawsItself(view)
    if apps, let gradient = LibraryGradient.read(layer) {
      // A library's gradient, whose layer draws it in code (feature spec 010, rule 32).
      node.style.backgroundGradient = gradient
      return
    }
    switch Layers.kind(of: layer, contents: apps && !draws) {
    case .drawing:
      draws = true
    case .gradient:
      gradient(of: layer as! CAGradientLayer, into: node, traits: traits)
    case .shape:
      if let shape = shape(of: layer as! CAShapeLayer, id: node.id, traits: traits) {
        node.children.append(shape)
      }
    case .text:
      if let text = text(of: layer as! CATextLayer, id: node.id, context: context, traits: traits) {
        node.children.append(text)
      }
    case .picture:
      if let picture = picture(of: layer, id: node.id, context: context) {
        node.children.append(picture)
      }
    case .video, .camera:
      let player = part("player", of: node, frame: CGRect(origin: .zero, size: view.bounds.size))
      player.type = .placeholder
      player.label = Layers.kind(of: layer) == .video ? "video" : "camera"
      node.children.append(player)
    default:
      break
    }
    if draws {
      let drawing = part("drawing", of: node, frame: CGRect(origin: .zero, size: view.bounds.size))
      drawing.type = .placeholder
      drawing.label = "drawing"
      node.children.append(drawing)
    }
  }

  func children(
    of view: UIView, context: Context, content: CGPoint? = nil, layers: Bool = false
  ) throws -> [Node] {
    if layers, let sublayers = view.layer.sublayers,
      sublayers.count != view.subviews.count || sublayers.contains(where: { $0.zPosition != 0 })
    {
      return try childrenAndLayers(of: view, sublayers: sublayers, context: context)
    }
    var bars: [Node] = []
    let nodes = try children(of: view, context: context, content: content, bars: &bars)
    return nodes + bars
  }

  /// The subviews of a view and the layers the app added among them, in the order Core Animation
  /// draws them (specs/feature-specs/009-uikit.md, rules 3 and 12).
  private func childrenAndLayers(of view: UIView, sublayers: [CALayer], context: Context) throws
    -> [Node]
  {
    var nodes: [Node] = []
    let bounds = view.bounds.origin
    let traits = context.appearance ?? view.traitCollection
    // React Native adds a layer for each box shadow, the last of the list first.
    var shadowLayers = 0
    for sublayer in TreeReader.drawOrder(sublayers) {
      let origin = TreeReader.origin(of: sublayer, in: bounds)
      if let sub = sublayer.delegate as? UIView, sub.layer === sublayer {
        guard sub.superview === view, let node = try self.view(sub, at: origin, context: context)
        else { continue }
        TreeReader.append(node, to: &nodes)
      } else if ReactNative.isBoxShadowLayer(sublayer, of: view), let box = view.drawnBox {
        // The box the React Native SDK gave says what shadow this layer draws (feature spec 010, rule 25).
        let index = box.shadows.count - 1 - shadowLayers
        shadowLayers += 1
        if index >= 0,
          let shadow = shadow(
            box.shadows[index], of: box, layer: sublayer, view: view, traits: traits)
        {
          nodes.append(shadow)
        }
        continue
      } else if ReactNative.isDrawnByBox(sublayer, of: view) {
        // The box the React Native SDK gave says what these layers draw (feature spec 010, rule 20).
        if sublayer.zPosition == ReactNativeNames.outlineLayerZ, let box = view.drawnBox,
          let outline = outline(of: box, layer: sublayer, view: view, traits: traits)
        {
          nodes.append(outline)
        } else if sublayer.zPosition == ReactNativeNames.borderLayerZ, let box = view.drawnBox,
          let sides = sides(of: box, layer: sublayer, view: view, traits: traits)
        {
          nodes.append(sides)
        }
        continue
      } else if ReactNative.isBorderLayer(sublayer, of: view) {
        // React Native's picture of a border that is not the same all around is no image (feature spec 010, rule 20).
        continue
      } else if let node = layer(sublayer, at: origin, context: context, traits: traits) {
        nodes.append(node)
      }
    }
    return nodes
  }

  /// The same, with the scroll bars of a scrolling view apart.
  func children(
    of view: UIView, context: Context, content: CGPoint?, bars: inout [Node],
    except: (UIView) -> Bool = { _ in false }
  ) throws -> [Node] {
    var nodes: [Node] = []
    let bounds = view.bounds.origin
    for sub in view.subviews where !except(sub) {
      let anchor = sub.layer.anchorPoint
      var origin = CGPoint(
        x: sub.center.x - sub.bounds.width * anchor.x,
        y: sub.center.y - sub.bounds.height * anchor.y)
      if let content {
        // In a scrolling view the subviews are placed in its content.
        origin.x += content.x
        origin.y += content.y
      } else {
        origin.x -= bounds.x
        origin.y -= bounds.y
      }
      guard let node = try self.view(sub, at: origin, context: context) else { continue }
      if content != nil, UIKitNames.inherits(sub, from: UIKitNames.scrollBar) {
        TreeReader.append(node, to: &bars)
      } else {
        TreeReader.append(node, to: &nodes)
      }
    }
    return nodes
  }

  /// How far a scrolling view's content reaches from where its scroll position is counted: the
  /// content, and the room the insets keep at both ends (specs/format/wireframes.md#scrolling, rule 5).
  static func contentSize(of scroll: UIScrollView) -> CGSize? {
    let inset = scroll.adjustedContentInset
    let size = CGSize(
      width: max(scroll.contentSize.width, 0) + inset.left + inset.right,
      height: max(scroll.contentSize.height, 0) + inset.top + inset.bottom
    )
    guard size.width.isFinite, size.height.isFinite, size.width > 0, size.height > 0 else {
      return nil
    }
    return size
  }

  /// A scrolling view and what lies over it. The view that holds them is no wireframe: the scrolling
  /// view keeps its parent whether or not something lies over it.
  static func held(_ scrolling: Node, with over: [Node]) -> Node {
    let holder = Node(id: scrolling.id, type: .view, frame: scrolling.frame)
    scrolling.frame.origin = .zero
    for node in over { node.floats = true }
    holder.children = [scrolling] + over
    holder.passes = true
    return holder
  }

  /// A UIKit view that draws nothing itself is no wireframe, whatever it holds: what it holds is
  /// recorded in the view around it. UIKit moves a screen between such views while it comes and goes,
  /// and holds one or two screens in one. A screen whose wireframe changed its parent each time would
  /// be removed and added again.
  static func passing(_ node: Node) -> Node? {
    guard node.type == .view, node.scroll == nil, node.identifier == nil, !node.disabled,
      node.style.isEmpty
    else { return node }
    if node.children.isEmpty { return nil }
    node.passes = true
    return node
  }

  /// Adds a wireframe to the children of the one around it, or what it holds when it is none itself.
  static func append(_ node: Node, to nodes: inout [Node]) {
    guard node.passes else { return nodes.append(node) }
    for child in node.children {
      child.frame.origin.x += node.frame.minX
      child.frame.origin.y += node.frame.minY
      nodes.append(child)
    }
  }

  /// An effect of SwiftUI's that changes nothing is left out when it holds nothing, and gives its place
  /// to its child when it holds one (specs/format/wireframes.md#what-is-recorded).
  static func simplify(_ node: Node) -> Node? {
    guard node.type == .view, node.scroll == nil, node.identifier == nil, !node.disabled,
      node.style.isEmpty
    else { return node }
    if node.children.isEmpty { return nil }
    if node.children.count > 1, node.children.filter({ !$0.floats }).count == 1 {
      // A scrolling view and what lies over it. They are handed to the view around this one, so that
      // the scrolling view has the same parent with and without them.
      node.passes = true
      return node
    }
    guard node.children.count == 1 else { return node }
    let child = node.children[0]
    child.frame.origin.x += node.frame.minX
    child.frame.origin.y += node.frame.minY
    return child
  }
}
