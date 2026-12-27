import UIKit

/// Turns the views react-native-svg keeps for the shapes of one `<Svg>` into a drawing's paths, as the
/// library would draw them (feature spec 010, rules 35 to 37). Every path is placed in the space of
/// the `<Svg>`'s box, so the drawing's own space is that box.
struct SvgDrawing {
  /// The paths are longer than the option `maxDrawingLength`.
  struct TooLong: Error {}

  /// Where a view is drawn, and what the views around it hand down.
  private struct Place {
    /// The `<Svg>` the view is in, which knows gradients, clips and templates by their names.
    var svg: UIView
    /// How large that `<Svg>` is in its own units: what a percentage is a part of.
    var canvas: CGSize
    var matrix: CGAffineTransform
    var opacity: CGFloat = 1
    /// The view and those around it that hand their colors down, from the outside in.
    var chain: [NSObject] = []
    var depth = 0
  }

  private let traits: UITraitCollection
  private let longest: Int
  private var length = 0

  init(traits: UITraitCollection, longest: Int) {
    self.traits = traits
    self.longest = longest
  }

  /// The `vector` of an `<Svg>`.
  mutating func vector(of svg: UIView) throws -> JSONValue {
    let size = svg.bounds.size
    let place = try self.place(in: svg, size: size, around: .identity)
    let children = try self.children(of: svg, at: place)
    return [
      "width": .number(r2(size.width)), "height": .number(r2(size.height)),
      "children": .array(children),
    ]
  }

  private func place(in svg: UIView, size: CGSize, around: CGAffineTransform) throws -> Place {
    var canvas = size
    if try SvgNode.text("align", of: svg) != nil {
      canvas = CGSize(
        width: try SvgNode.number("vbWidth", of: svg),
        height: try SvgNode.number("vbHeight", of: svg))
    }
    let own = try SvgNode.transform("viewBoxTransform", of: svg)
    return Place(svg: svg, canvas: canvas, matrix: own.concatenating(around))
  }

  private mutating func children(of view: UIView, at place: Place) throws -> [JSONValue] {
    var out: [JSONValue] = []
    for inner in view.subviews { out += try drawn(inner, at: place) }
    return out
  }

  /// What one view of the library draws, or nothing for a view that is not the library's.
  private mutating func drawn(_ view: UIView, at around: Place) throws -> [JSONValue] {
    guard let kind = SvgNode.kind(of: view), kind != .leftOut, kind != .symbol, kind != .text
    else { return [] }
    guard around.depth < 64 else { throw SvgNode.Unreadable() }
    var place = around
    place.depth += 1
    if kind == .svg { return try inner(view, at: place) }

    if try SvgNode.text("display", of: view) == "none" { return [] }
    if let mask = try SvgNode.text("mask", of: view),
      try SvgNode.defined("Mask", mask, in: place.svg) != nil
    {
      throw SvgNode.Unreadable()
    }
    if let filter = try SvgNode.text("filter", of: view),
      try SvgNode.defined("Filter", filter, in: place.svg) != nil
    {
      return []
    }
    place.opacity *= try SvgNode.number("opacity", of: view)
    guard place.opacity > 0 else { return [] }
    place.matrix = try SvgNode.transform("matrix", of: view).concatenating(place.matrix)
    place.chain.append(view)

    if kind == .use {
      let x = try SvgNode.length(try SvgNode.object("x", of: view), of: place.canvas.width) ?? 0
      let y = try SvgNode.length(try SvgNode.object("y", of: view), of: place.canvas.height) ?? 0
      place.matrix = place.matrix.translatedBy(x: x, y: y)
    }
    let clip = try self.clip(of: view, at: place)
    let shown: [JSONValue]
    switch kind {
    case .group: shown = try children(of: view, at: place)
    case .use: shown = try used(by: view, at: place)
    default: shown = try shape(view, at: place)
    }
    guard let clip, !shown.isEmpty else { return shown }
    var group = clip
    group["children"] = .array(shown)
    return [.object(group)]
  }

  /// An `<Svg>` inside another, which cuts off what it holds at its box.
  private mutating func inner(_ svg: UIView, at around: Place) throws -> [JSONValue] {
    let size = CGSize(
      width: try SvgNode.length(try SvgNode.object("bbWidth", of: svg), of: around.canvas.width)
        ?? around.canvas.width,
      height: try SvgNode.length(try SvgNode.object("bbHeight", of: svg), of: around.canvas.height)
        ?? around.canvas.height)
    var place = try self.place(in: svg, size: size, around: around.matrix)
    place.opacity = around.opacity
    place.depth = around.depth
    place.chain = around.chain
    let shown = try children(of: svg, at: place)
    guard !shown.isEmpty else { return [] }
    let box = CGPath(rect: CGRect(origin: .zero, size: size), transform: nil)
    guard let data = try self.data(of: box, through: around.matrix) else { return [] }
    return [["type": "group", "clip": .string(data), "children": .array(shown)]]
  }

  /// What a `<Use>` points to, in the colors the `<Use>` hands down.
  private mutating func used(by use: UIView, at place: Place) throws -> [JSONValue] {
    guard let name = try SvgNode.text("href", of: use),
      let template = try SvgNode.defined("Template", name, in: place.svg) as? UIView
    else { return [] }
    guard SvgNode.kind(of: template) == .symbol else { return try drawn(template, at: place) }
    let size = CGSize(
      width: try SvgNode.length(
        try SvgNode.object("usewidth", of: use), of: place.canvas.width) ?? 0,
      height: try SvgNode.length(
        try SvgNode.object("useheight", of: use), of: place.canvas.height) ?? 0)
    var place = place
    if let fit = try SvgNode.fit(of: template, into: size) {
      guard size.width > 0, size.height > 0 else { return [] }
      place.matrix = fit.concatenating(place.matrix)
    }
    place.chain.append(template)
    return try children(of: template, at: place)
  }

  // MARK: Clips

  /// The clip of a view, as a group with nothing in it yet.
  private mutating func clip(of view: UIView, at place: Place) throws -> [String: JSONValue]? {
    guard let name = try SvgNode.text("clipPath", of: view),
      let outline = try SvgNode.path("getClipPath", of: view)
    else { return nil }
    // The outline of a clip made of letters would say what the text is (rule 36).
    guard let clip = try SvgNode.defined("ClipPath", name, in: place.svg) as? UIView,
      try !holdsText(clip, in: place.svg, depth: 0)
    else { throw SvgNode.Unreadable() }
    // An outline with nothing in it cuts everything off.
    let data = try self.data(of: outline, through: place.matrix) ?? "M0 0Z"
    var group: [String: JSONValue] = ["type": "group", "clip": .string(data)]
    if try SvgNode.number("clipRule", of: view) == 0 { group["clipRule"] = "evenodd" }
    return group
  }

  private func holdsText(_ view: UIView, in svg: UIView, depth: Int) throws -> Bool {
    guard depth < 64 else { throw SvgNode.Unreadable() }
    switch SvgNode.kind(of: view) {
    case .text: return true
    case .use:
      guard let name = try SvgNode.text("href", of: view),
        let template = try SvgNode.defined("Template", name, in: svg) as? UIView
      else { return false }
      return try holdsText(template, in: svg, depth: depth + 1)
    default:
      return try view.subviews.contains { try holdsText($0, in: svg, depth: depth + 1) }
    }
  }

  // MARK: Shapes

  /// The view whose value of `name` a shape is drawn with: the shape itself when its `propList` names
  /// it, else the nearest view around it whose list does, else the shape, with what it starts with.
  private func owner(of name: String, at place: Place) throws -> NSObject {
    for node in place.chain.reversed() {
      if let own = try SvgNode.object("propList", of: node) as? [String], own.contains(name) {
        return node
      }
    }
    guard let shape = place.chain.last else { throw SvgNode.Unreadable() }
    return shape
  }

  private func object(_ name: String, at place: Place) throws -> NSObject? {
    try SvgNode.object(name, of: try owner(of: name, at: place))
  }

  private func number(_ name: String, at place: Place) throws -> CGFloat {
    try SvgNode.number(name, of: try owner(of: name, at: place))
  }

  /// A fill or an outline as the format writes it, or nil when it shows nothing.
  private func paint(_ name: String, at place: Place) throws -> String? {
    let color = try SvgNode.color(of: try object(name, at: place), in: place.svg) {
      // `currentColor`: the nearest color around the shape.
      for node in place.chain.reversed() {
        if let color = try SvgNode.object("color", of: node) as? UIColor { return color }
      }
      return try SvgNode.object("color", of: place.svg) as? UIColor
    }
    guard let color else { return nil }
    let opacity = try number(name + "Opacity", at: place) * place.opacity
    let hex = Colors.hex(color.resolvedColor(with: traits).cgColor, opacity: opacity)
    return hex.flatMap { Colors.alpha(of: $0) > 0 ? $0 : nil }
  }

  private mutating func shape(_ view: UIView, at place: Place) throws -> [JSONValue] {
    guard let path = try SvgNode.path("path", of: view), !path.isEmpty else { return [] }
    let fill = try paint("fill", at: place)
    var out: [JSONValue] = []
    var filled: [String: JSONValue]?
    if let fill, let data = try data(of: path, through: place.matrix) {
      var item: [String: JSONValue] = ["type": "path", "d": .string(data), "fill": .string(fill)]
      if try number("fillRule", at: place) == 0 { item["fillRule"] = "evenodd" }
      filled = item
    }
    let outline = try self.outline(of: path, at: place)
    if let filled, let outline, outline.item["d"] == filled["d"], outline.transform == nil {
      // One path, filled and outlined.
      length -= outline.length
      out = [.object(filled.merging(outline.item) { own, _ in own })]
    } else {
      if let filled { out.append(.object(filled)) }
      if let outline {
        out.append(
          outline.transform.map {
            ["type": "group", "transform": $0, "children": [.object(outline.item)]]
          } ?? .object(outline.item))
      }
    }
    return out
  }

  private struct Outline {
    var item: [String: JSONValue]
    /// What stretches the outline, for one that is not as wide in every direction.
    var transform: JSONValue?
    var length: Int
  }

  private mutating func outline(of path: CGPath, at place: Place) throws -> Outline? {
    guard let color = try paint("stroke", at: place) else { return nil }
    let whole = hypot(place.canvas.width, place.canvas.height) / 2.0.squareRoot()
    var width = try SvgNode.length(try object("strokeWidth", at: place), of: whole) ?? 1
    guard width > 0 else { return nil }
    var matrix = place.matrix
    var path = path
    // An outline that keeps its width however the shape is scaled.
    if try number("vectorEffect", at: place) == 1 {
      path = path.copy(using: &matrix) ?? path
      matrix = .identity
    }
    path = try dashed(path, whole: whole, at: place)

    // A path that is turned and scaled alike keeps an outline as wide all around. One that is
    // stretched does not: its outline is stretched with it.
    let scale = abs(matrix.a * matrix.d - matrix.b * matrix.c).squareRoot()
    guard scale > 0 else { return nil }
    let near = scale * 0.001
    let even =
      (abs(matrix.a - matrix.d) < near && abs(matrix.b + matrix.c) < near)
      || (abs(matrix.a + matrix.d) < near && abs(matrix.b - matrix.c) < near)
    width *= scale
    let through = even ? matrix : CGAffineTransform(scaleX: scale, y: scale)
    let before = length
    guard let data = try self.data(of: path, through: through) else { return nil }
    var item: [String: JSONValue] = ["type": "path", "d": .string(data), "stroke": .string(color)]
    if r2(width) != 1 { item["strokeWidth"] = .number(r2(width)) }
    switch try number("strokeLinecap", at: place) {
    case 1: item["lineCap"] = "round"
    case 2: item["lineCap"] = "square"
    default: break
    }
    switch try number("strokeLinejoin", at: place) {
    case 1: item["lineJoin"] = "round"
    case 2: item["lineJoin"] = "bevel"
    // The library leaves the limit at what Core Graphics starts with.
    default: item["miterLimit"] = 10
    }
    var transform: JSONValue?
    if !even {
      func part(_ value: CGFloat) -> JSONValue {
        .number((value / scale * 10_000).rounded() / 10_000)
      }
      transform = [
        part(matrix.a), part(matrix.b), part(matrix.c), part(matrix.d),
        .number(r2(matrix.tx)), .number(r2(matrix.ty)),
      ]
    }
    return Outline(item: item, transform: transform, length: length - before)
  }

  /// The path cut into its dashes, or as it is when it has none.
  private func dashed(_ path: CGPath, whole: CGFloat, at place: Place) throws -> CGPath {
    guard let list = try object("strokeDasharray", at: place) as? [Any], !list.isEmpty else {
      return path
    }
    let dashes = try list.map { try SvgNode.length($0, of: whole) ?? 0 }
    let all = dashes.reduce(0, +)
    guard dashes.allSatisfy({ $0 >= 0 }), all > 0 else { return path }
    // Dashes too short to be recorded one by one would take long to make.
    let box = path.boundingBoxOfPath
    guard (box.width + box.height) / all < CGFloat(longest) else { return path }
    return path.copy(
      dashingWithPhase: try number("strokeDashoffset", at: place), lengths: dashes)
  }

  /// Path data in the space of the drawing, or nil when there is nothing in the path.
  private mutating func data(of path: CGPath, through matrix: CGAffineTransform) throws -> String? {
    var matrix = matrix
    // A path cut into dashes of which none shows is not empty to Core Graphics, but has no box.
    guard !path.isEmpty, !path.boundingBoxOfPath.isNull, let placed = path.copy(using: &matrix)
    else { return nil }
    guard let data = Pictures.pathData(placed, longest: longest) else { throw TooLong() }
    length += data.utf8.count
    guard length <= longest else { throw TooLong() }
    return data
  }
}
