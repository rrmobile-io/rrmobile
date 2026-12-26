import UIKit

/// Pictures, those among the letters of a text too.
extension TreeReader {
  /// The picture an image view shows. Nil for one that a control's reader records.
  func shownPicture(of imageView: UIImageView, image: UIImage, node: Node, context: Context)
    -> Node?
  {
    let size = imageView.bounds.size
    node.type = .image
    switch imageView.contentMode {
    case .scaleToFill, .redraw: node.fit = "fill"
    case .scaleAspectFill: node.fit = "cover"
    default: break
    }
    let template =
      image.renderingMode == .alwaysTemplate
      || (image.renderingMode == .automatic && image.isSymbolImage)
    if context.leavesPicturesOut, !template { return nil }
    node.isOneColor = template
    node.maskDecision = context.mask
    let traits = context.appearance ?? imageView.traitCollection
    let color = TreeReader.vibrantColor(of: imageView) ?? imageView.tintColor ?? .label
    if template, context.mask != true, let mask = image.cgImage,
      let tint = Colors.hex(color, in: traits)
    {
      node.src = picture(
        mask: mask, tint: color.resolvedColor(with: traits).cgColor, tintHex: tint, box: size)
    }
    // The image URL marker of a UIKit image view goes to any picture but a small one in one color,
    // which has its pixels: a tinted picture larger than an icon has its URL (specs/feature-specs/009-uikit.md, rule 11).
    // A picture of expo-image's has the address of its source (feature spec 010, rule 27).
    if node.src == nil, !(template && fitsIcon(size)),
      let address = UIKitMarkers.imageUrl(of: imageView).flatMap(TreeReader.networkAddress)
        ?? ReactNative.expoImageUrl(of: imageView)
    {
      node.src = address
      node.hasNetworkSrc = true
    }
    return node
  }

  /// The pictures a text holds among its letters as text attachments, each in an inline box on its
  /// U+FFFC character (specs/platforms/ios.md#text, rule 19). A picture in one color, such as a
  /// symbol, is drawn in the color of the text around it; any other picture is an empty image box.
  func inlineBoxes(in shown: NSAttributedString, context: Context, traits: UITraitCollection)
    -> [InlineBox]?
  {
    var boxes: [InlineBox] = []
    let characters = shown.string as NSString
    shown.enumerateAttribute(.attachment, in: NSRange(location: 0, length: shown.length)) {
      value, range, _ in
      guard let attachment = value as? NSTextAttachment else { return }
      for offset in range.location..<NSMaxRange(range)
      where characters.character(at: offset) == 0xFFFC {
        var size = attachment.bounds.size
        var oneColor = false
        var mask: CGImage?
        var tint: (color: CGColor, hex: String)?
        if let image = attachment.image {
          if size.width <= 0 || size.height <= 0 { size = image.size }
          oneColor =
            image.renderingMode == .alwaysTemplate
            || (image.renderingMode == .automatic && image.isSymbolImage)
          mask = image.cgImage
          // A symbol is drawn in the color of the letters around it.
          let color =
            (shown.attribute(.foregroundColor, at: offset, effectiveRange: nil) as? UIColor)
            ?? .label
          if let hex = Colors.hex(color, in: traits) {
            tint = (color.resolvedColor(with: traits).cgColor, hex)
          }
        } else if let graphics = Reflect.child(attachment, "graphicsImage") {
          // SwiftUI's own attachment holds the picture as SwiftUI's image items do.
          let scale = Reflect.child(graphics, "scale") as? CGFloat ?? 0
          if size.width <= 0 || size.height <= 0, scale > 0,
            let pixels = Reflect.child(graphics, "unrotatedPixelSize") as? CGSize
          {
            size = CGSize(width: pixels.width / scale, height: pixels.height / scale)
          }
          if let resolved = Colors.resolved(Reflect.child(graphics, "maskColor")) {
            oneColor = true
            let tone = DrawnText.tinted(
              DrawnText.Tone(
                red: CGFloat(resolved.red), green: CGFloat(resolved.green),
                blue: CGFloat(resolved.blue), alpha: CGFloat(resolved.opacity)),
              by: context.filters, dark: dark
            )
            tint = (
              CGColor(srgbRed: tone.red, green: tone.green, blue: tone.blue, alpha: tone.alpha),
              tone.hex
            )
            mask = Reflect.child(graphics, "contents").flatMap {
              TreeReader.cgImage(Reflect.enumCase($0).payload)
            }
          }
        }
        guard size.width > 0, size.height > 0, size.width.isFinite, size.height.isFinite else {
          continue
        }
        let picture = Node(
          id: ids.id(for: attachment), type: .image, frame: CGRect(origin: .zero, size: size))
        picture.fit = "fill"
        picture.maskDecision = context.mask
        picture.isOneColor = oneColor
        if oneColor, context.mask != true, let mask, let tint {
          picture.src = self.picture(mask: mask, tint: tint.color, tintHex: tint.hex, box: size)
        }
        // A picture that hangs below the baseline as far as the letters do sits on their bottom.
        let font = shown.attribute(.font, at: offset, effectiveRange: nil) as? UIFont
        let low =
          font.map { attachment.bounds.minY < 0 && abs(attachment.bounds.minY - $0.descender) < 1 }
          ?? false
        boxes.append(
          InlineBox(
            offset: offset, size: size, verticalAlign: low ? "textBottom" : nil, children: [picture]
          ))
      }
    }
    return boxes.isEmpty ? nil : boxes
  }

  /// The largest `inlineIconSize` that is used, in points.
  static let largestIcon = 1024

  func picture(mask: CGImage, tint: CGColor, tintHex: String, box: CGSize) -> String? {
    guard fitsIcon(box) else { return nil }
    let limit = CGFloat(min(options.inlineIconSize, TreeReader.largestIcon))
    return pictures.dataURL(
      mask: mask, tint: tint, tintHex: tintHex, maxPixels: Int((limit * screenScale).rounded(.up)),
      longest: options.maxInlineIconLength)
  }

  /// Whether a one-color picture drawn in this box is small enough to be recorded with its pixels
  /// (specs/feature-specs/005-small-one-color-pictures.md). A picture larger than the limit is longer
  /// than the format allows whatever the option says.
  private func fitsIcon(_ box: CGSize) -> Bool {
    let limit = CGFloat(min(options.inlineIconSize, TreeReader.largestIcon))
    return limit > 0 && box.width <= limit + 0.01 && box.height <= limit + 0.01
  }

  /// The address of a network picture as it is recorded, or nil for anything that is none: only an
  /// `http` or `https` URL with a host. A `data:` URL would put pixels into the recording.
  static func networkAddress(_ text: String) -> String? {
    guard let parts = URLComponents(string: text), let scheme = parts.scheme?.lowercased(),
      scheme == "http" || scheme == "https",
      let host = parts.host, !host.isEmpty
    else { return nil }
    return text
  }

  /// The picture an image URL marker is on: the one picture in full color among what it marks. A
  /// shape and a picture drawn in one color, as an icon is, are none: an app shows them in place of a
  /// network picture while it loads or when it failed. Nil when there is no such picture, or more than one.
  static func picture(in nodes: [Node]) -> Node? {
    var found: [Node] = []
    func collect(_ node: Node) {
      if node.type == .image, !node.isOneColor, node.vector == nil, node.src == nil {
        found.append(node)
      }
      for child in node.children { collect(child) }
    }
    nodes.forEach(collect)
    return found.count == 1 ? found[0] : nil
  }

  static func cgImage(_ value: Any?) -> CGImage? {
    guard let value, let inner = Reflect.unwrap(value) else { return nil }
    let object = inner as AnyObject
    guard CFGetTypeID(object) == CGImage.typeID else { return nil }
    return (object as! CGImage)
  }
}
