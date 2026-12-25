import UIKit

/// Controls that hold what they show.
extension TreeReader {
  /// UIKit's own pictures in a control: the visible image views whose picture is no symbol and has no
  /// one color, with their boxes in the control.
  static func ownPictures(in control: UIView) -> [CGRect] {
    var found: [CGRect] = []
    func look(_ view: UIView) {
      for sub in view.subviews where !sub.isHidden && sub.alpha > 0.01 {
        if let picture = sub as? UIImageView, let image = picture.image, sub.bounds.width > 0,
          sub.bounds.height > 0,
          !(image.renderingMode == .alwaysTemplate
            || (image.renderingMode == .automatic && image.isSymbolImage))
        {
          found.append(sub.convert(sub.bounds, to: control))
        }
        look(sub)
      }
    }
    look(control)
    return found
  }

  /// The parts of a control that the SDK adds for a picture of UIKit's.
  func part(_ kind: String, _ index: Int = 0, of node: Node, frame: CGRect) -> Node {
    Node(
      id: ids.id(
        for: ItemKey(host: node.id, identity: 0, parent: node.id, index: index, kind: kind)),
      type: .view, frame: frame)
  }

  /// What a switch shows (specs/platforms/ios.md#controls, rule 7): its track is views with colors,
  /// which are read as they are. Its thumb is a view from iOS 26 and a picture before, which a white
  /// circle stands for.
  func switchParts(of toggle: UISwitch, node: Node, context: Context) throws -> [Node] {
    var inner = context
    inner.leavesPicturesOut = true
    var nodes = try children(of: toggle, context: inner)
    // The picture of the thumb is larger than the switch: it holds the thumb's shadow.
    let height = toggle.bounds.height
    guard
      let picture = TreeReader.ownPictures(in: toggle).filter({ $0.height >= height }).max(by: {
        $0.width < $1.width
      })
    else { return nodes }
    let side = height - 2 * TreeReader.thumbInset
    guard side > 0 else { return nodes }
    let thumb = part(
      "thumb", of: node,
      frame: CGRect(x: picture.midX - side / 2, y: TreeReader.thumbInset, width: side, height: side)
    )
    thumb.style.backgroundColor = Colors.hex(
      toggle.thumbTintColor ?? .white, in: context.appearance ?? toggle.traitCollection)
    thumb.style.borderRadius = [side / 2]
    thumb.style.shadow = TreeReader.thumbShadow
    if let element = toggle.subviews.first, element.alpha < 1 {
      thumb.style.opacity = Double(element.alpha)
    }
    nodes.append(thumb)
    return nodes
  }

  /// What a slider shows (specs/platforms/ios.md#controls, rule 8). From iOS 26 it is views with
  /// colors, which are read as they are. Before, its track and its thumb are pictures, and the SDK
  /// records what the slider says of them: where its track and its thumb are, and its colors.
  func sliderParts(of slider: UISlider, node: Node, context: Context) throws -> [Node] {
    guard !TreeReader.ownPictures(in: slider).isEmpty else {
      return try children(of: slider, context: context)
    }
    let traits = context.appearance ?? slider.traitCollection
    let bounds = slider.bounds
    let trackBox = slider.trackRect(forBounds: bounds)
    let thumbBox = slider.thumbRect(forBounds: bounds, trackRect: trackBox, value: slider.value)
    guard trackBox.width > 0, trackBox.height > 0, thumbBox.width > 0, thumbBox.height > 0 else {
      return []
    }
    // UIKit dims a slider that is not enabled.
    let opacity: Double? = slider.subviews.first.flatMap { $0.alpha < 1 ? Double($0.alpha) : nil }

    let track = part("track", of: node, frame: trackBox)
    track.style.backgroundColor = Colors.hex(
      slider.maximumTrackTintColor ?? .systemFill, in: traits)
    track.style.borderRadius = [trackBox.height / 2]
    let fromRight = slider.effectiveUserInterfaceLayoutDirection == .rightToLeft
    let filledBox =
      fromRight
      ? CGRect(
        x: thumbBox.midX, y: trackBox.minY, width: max(0, trackBox.maxX - thumbBox.midX),
        height: trackBox.height)
      : CGRect(
        x: trackBox.minX, y: trackBox.minY, width: max(0, thumbBox.midX - trackBox.minX),
        height: trackBox.height)
    let filled = part("filled", of: node, frame: filledBox)
    filled.style.backgroundColor = Colors.hex(
      slider.minimumTrackTintColor ?? slider.tintColor, in: traits)
    filled.style.borderRadius = [trackBox.height / 2]
    let side = min(thumbBox.width, thumbBox.height) - 2 * TreeReader.sliderThumbInset
    let thumb = part(
      "thumb", of: node,
      frame: CGRect(
        x: thumbBox.midX - side / 2, y: thumbBox.midY - side / 2, width: side, height: side))
    thumb.style.backgroundColor = Colors.hex(slider.thumbTintColor ?? .white, in: traits)
    thumb.style.borderRadius = [side / 2]
    thumb.style.shadow = TreeReader.thumbShadow
    var nodes = [track]
    if filledBox.width > 0 { nodes.append(filled) }
    if side > 0 { nodes.append(thumb) }
    if let opacity {
      for node in nodes { node.style.opacity = opacity }
    }
    return nodes
  }

  /// What a stepper shows (specs/platforms/ios.md#controls, rule 9). From iOS 26 UIKit draws it with
  /// SwiftUI, which is read as any display list. Before, its background and the line between its two
  /// buttons are stretched pictures, and the SDK records them as it does for a segmented control.
  func stepperParts(of stepper: UIStepper, context: Context) throws -> [Node] {
    let pictures = TreeReader.ownPictures(in: stepper)
    var inner = context
    inner.leavesPicturesOut = true
    let nodes = try children(of: stepper, context: inner)
    guard !pictures.isEmpty, let element = stepper.subviews.first,
      let box = nodes.first(where: { $0.id == ids.id(for: element) })
    else { return nodes }
    let traits = context.appearance ?? stepper.traitCollection
    box.style.backgroundColor = Colors.hex(.tertiarySystemFill, in: traits)
    // The line is the one picture that is one point wide.
    if let between = pictures.first(where: {
      $0.width <= 1.5 && $0.minX > 0 && $0.maxX < stepper.bounds.width
    }) {
      let height = element.bounds.height * TreeReader.segmentLineHeight
      let line = part(
        "line", of: box,
        frame: CGRect(
          x: between.midX - 0.5, y: (element.bounds.height - height) / 2, width: 1, height: height))
      line.style.backgroundColor = Colors.hex(.systemFill, in: traits)
      box.children.insert(line, at: 0)
    }
    return nodes
  }

  /// What a progress bar shows (specs/platforms/ios.md#controls, rule 12). Its track and the part of it
  /// that is filled are stretched pictures. The SDK leaves them out, and records a view where each one
  /// is, in the colors the bar says. Empty for a bar with a picture of the app's own: the replay draws it.
  func progressParts(of progress: UIProgressView, node: Node, context: Context) throws
    -> [Node]
  {
    guard progress.trackImage == nil, progress.progressImage == nil else { return [] }
    // The track comes first. The filled part is not shown while there is no progress.
    let pictures = TreeReader.ownPictures(in: progress)
    guard let trackBox = pictures.first, trackBox.width > 0, trackBox.height > 0 else {
      var inner = context
      inner.leavesPicturesOut = true
      return try children(of: progress, context: inner)
    }
    let traits = context.appearance ?? progress.traitCollection
    // The bar style has square ends.
    let round = progress.progressViewStyle != .bar
    let track = part("track", of: node, frame: trackBox)
    track.style.backgroundColor = Colors.hex(progress.trackTintColor ?? .systemFill, in: traits)
    if round { track.style.borderRadius = [trackBox.height / 2] }
    var nodes = [track]
    if pictures.count > 1, pictures[1].width > 0, pictures[1].height > 0 {
      let filled = part("filled", of: node, frame: pictures[1])
      filled.style.backgroundColor = Colors.hex(
        progress.progressTintColor ?? progress.tintColor, in: traits)
      if round { filled.style.borderRadius = [min(pictures[1].width, pictures[1].height) / 2] }
      nodes.append(filled)
    }
    return nodes
  }

  /// How far inside a switch its thumb is, and how far inside the box a slider gives its thumb.
  /// The shadow under a thumb. The SDK's own numbers, compared with the screen.
  static let thumbInset: CGFloat = 2
  static let sliderThumbInset: CGFloat = 1.5
  static let thumbShadow = Shadow(color: "#00000026", offsetX: 0, offsetY: 3, blur: 8)

  /// The ring of a color well. The well's own ring goes around through all colors, and the format has
  /// no gradient that goes around: this one runs from the left to the right through the colors of
  /// the ring's upper half, as the screen showed them.
  static let colorWellRing = Gradient(
    linear: true,
    stops: [
      GradientStop(offset: 0, color: "#4de889"), GradientStop(offset: 0.25, color: "#aae449"),
      GradientStop(offset: 0.5, color: "#e3e349"), GradientStop(offset: 0.75, color: "#e8bd4a"),
      GradientStop(offset: 1, color: "#e84f49"),
    ],
    from: CGPoint(x: 0, y: 0.5), to: CGPoint(x: 1, y: 0.5)
  )

  /// How much of a row a wheel shows at a height: the wheel lays a layer over its rows that keeps
  /// of them only as much as the layer is opaque, less towards the top and the bottom.
  static func wheelFade(of wheel: UIPickerView, at y: CGFloat) -> CGFloat {
    guard let fade = fadeLayer(in: wheel.layer, depth: 0), let colors = fade.colors,
      colors.count >= 2
    else { return 1 }
    let box = fade.convert(fade.bounds, to: wheel.layer)
    guard box.height > 0 else { return 1 }
    let alphas = colors.map { color -> CGFloat in
      // A layer's colors are typed as anything. The cast is checked by the line before it.
      guard CFGetTypeID(color as CFTypeRef) == CGColor.typeID else { return 1 }
      return (color as! CGColor).alpha
    }
    let places =
      fade.locations?.map { CGFloat(truncating: $0) }
      ?? alphas.indices.map { CGFloat($0) / CGFloat(alphas.count - 1) }
    guard places.count == alphas.count else { return 1 }
    let at = min(max((y - box.minY) / box.height, 0), 1)
    guard let next = places.firstIndex(where: { $0 >= at }) else { return alphas[alphas.count - 1] }
    guard next > 0, places[next] > places[next - 1] else { return alphas[next] }
    let part = (at - places[next - 1]) / (places[next] - places[next - 1])
    return alphas[next - 1] + (alphas[next] - alphas[next - 1]) * part
  }

  /// The layer a wheel fades its rows with: a gradient that is laid over them with a filter.
  private static func fadeLayer(in layer: CALayer, depth: Int) -> CAGradientLayer? {
    for sub in layer.sublayers ?? [] {
      if let gradient = sub as? CAGradientLayer, gradient.compositingFilter != nil {
        return gradient
      }
      if depth < 2, let found = fadeLayer(in: sub, depth: depth + 1) { return found }
    }
    return nil
  }
}
