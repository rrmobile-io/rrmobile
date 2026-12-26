import UIKit

/// The buttons whose look UIKit keeps to itself: Sign in with Apple and Paste.
extension TreeReader {
  /// The Sign in with Apple button as it says it looks (specs/platforms/ios.md#controls, rule 6). It is
  /// one picture, which is not read: its color comes from its style, its title from its accessibility label.
  func appleButton(_ button: UIView, node: Node, context: Context) {
    let traits = context.appearance ?? button.traitCollection
    let style = Reflect.integer(UIKitNames.appleButtonStyle, of: button)
    let black: Bool
    switch style {
    case 2: black = true
    case 0, 1: black = false
    default: black = traits.userInterfaceStyle != .dark
    }
    let size = node.frame.size
    node.style.backgroundColor = black ? "#000000" : "#ffffff"
    if style == 1 {
      node.style.borderWidth = 1
      node.style.borderColor = "#000000"
    }
    let radius = min(TreeReader.appleButtonRadius(button), min(size.width, size.height) / 2)
    if radius > 0 { node.style.borderRadius = [radius] }

    guard let title = button.accessibilityLabel, !title.isEmpty else { return }
    let font = UIFont.systemFont(
      ofSize: (size.height * TreeReader.appleButtonTitleSize * 2).rounded() / 2, weight: .semibold)
    let string = NSAttributedString(
      string: title,
      attributes: [.font: font, .foregroundColor: black ? UIColor.white : UIColor.black])
    let measured = string.size()
    let width = min(measured.width.rounded(.up), size.width)
    let height = min(measured.height.rounded(.up), size.height)
    let key = ItemKey(host: node.id, identity: 0, parent: node.id, index: 0, kind: "title")
    let text = Node(
      id: ids.id(for: key), type: .text,
      frame: CGRect(
        x: ((size.width - width) / 2).rounded(), y: ((size.height - height) / 2).rounded(),
        width: width, height: height)
    )
    text.maskDecision = context.mask
    TextReader.fill(
      text, from: string, lineLimit: 1, rightToLeft: rightToLeft, alignment: .center,
      fit: TextReader.Fit(truncation: .byTruncatingTail), cache: texts
    )
    node.children = [text]
  }

  /// The size of the button's title, as a part of the button's height. The SDK's own number, compared with the screen.
  static let appleButtonTitleSize: CGFloat = 0.36

  /// The button's `cornerRadius`, which is public. The SDK does not link AuthenticationServices, so it asks by name.
  static func appleButtonRadius(_ button: UIView) -> CGFloat {
    guard button.responds(to: NSSelectorFromString("cornerRadius")),
      let radius = button.value(forKey: "cornerRadius") as? NSNumber
    else { return 0 }
    let value = CGFloat(radius.doubleValue)
    return value.isFinite && value > 0 ? value : 0
  }

  /// A paste control as its configuration says it looks (specs/platforms/ios.md#controls, rule 16). The
  /// system draws it in another process, and nothing inside it can be read: its colors and corners come
  /// from its configuration, its title is UIKit's word for Paste, and its picture the symbol it shows.
  func pasteControl(_ control: UIPasteControl, node: Node, context: Context) {
    let traits = context.appearance ?? control.traitCollection
    let configuration = control.configuration
    let size = node.frame.size
    let ink = configuration.baseForegroundColor ?? .white
    if let fill = Colors.hex(
      configuration.baseBackgroundColor ?? control.tintColor ?? .systemBlue, in: traits),
      Colors.alpha(of: fill) > 0
    {
      node.style.backgroundColor = fill
    }
    // The corners of a button with the same style, as parts of its height.
    let radius: CGFloat =
      switch configuration.cornerStyle {
      case .capsule: size.height / 2
      case .large: size.height * 0.25
      case .small: size.height * 0.125
      case .fixed: configuration.cornerRadius
      default: size.height * 0.175
      }
    let corner = min(radius, min(size.width, size.height) / 2)
    if corner > 0 { node.style.borderRadius = [corner] }
    // UIKit dims the view that shows the control while there is nothing it can paste.
    if let slot = control.subviews.first, slot.alpha < 0.999 {
      node.style.opacity = (node.style.opacity ?? 1) * Double(slot.alpha)
    }
    node.children = []

    let font = UIFont.preferredFont(forTextStyle: .body, compatibleWith: traits)
    let icon =
      configuration.displayMode == .labelOnly
      ? nil
      : UIImage(
        systemName: TreeReader.pasteSymbol,
        withConfiguration: UIImage.SymbolConfiguration(font: font, scale: .small))
    let title =
      configuration.displayMode == .iconOnly
      ? nil
      : NSAttributedString(
        string: TreeReader.pasteTitle, attributes: [.font: font, .foregroundColor: ink])
    let measured = title?.size() ?? .zero
    let titleSize = CGSize(
      width: min(measured.width.rounded(.up), size.width),
      height: min(measured.height.rounded(.up), size.height))
    let gap: CGFloat = icon != nil && title != nil ? TreeReader.pasteGap : 0
    let start = ((size.width - (icon?.size.width ?? 0) - gap - titleSize.width) / 2).rounded()
    // The picture stands before the title: on its right from right to left.
    let mirrored = control.effectiveUserInterfaceLayoutDirection == .rightToLeft
    let iconX = mirrored ? start + titleSize.width + gap : start
    let titleX = mirrored ? start : start + (icon?.size.width ?? 0) + gap
    if let icon {
      let picture = part(
        "icon", of: node,
        frame: CGRect(
          x: iconX, y: ((size.height - icon.size.height) / 2).rounded(), width: icon.size.width,
          height: icon.size.height
        ))
      picture.type = .image
      picture.fit = "fill"
      picture.isOneColor = true
      picture.maskDecision = context.mask
      if context.mask != true, let mask = icon.cgImage, let tint = Colors.hex(ink, in: traits) {
        picture.src = self.picture(
          mask: mask, tint: ink.resolvedColor(with: traits).cgColor, tintHex: tint, box: icon.size)
      }
      node.children.append(picture)
    }
    if let title {
      let text = part(
        "title", of: node,
        frame: CGRect(
          x: titleX, y: ((size.height - titleSize.height) / 2).rounded(), width: titleSize.width,
          height: titleSize.height))
      text.type = .text
      text.maskDecision = context.mask
      traits.performAsCurrent {
        TextReader.fill(
          text, from: title, lineLimit: 1, rightToLeft: rightToLeft,
          fit: TextReader.Fit(truncation: .byTruncatingTail), cache: texts)
      }
      node.children.append(text)
    }
  }

  /// The symbol a paste control shows, and the space between it and the title. The SDK's own choice,
  /// compared with the screen on iOS 26.5.
  static let pasteSymbol = "doc.on.clipboard"
  static let pasteGap: CGFloat = 6

  /// UIKit's word for Paste, in the language the app runs in.
  static var pasteTitle: String {
    Bundle(for: UIView.self).localizedString(forKey: "Paste", value: "Paste", table: nil)
  }
}
