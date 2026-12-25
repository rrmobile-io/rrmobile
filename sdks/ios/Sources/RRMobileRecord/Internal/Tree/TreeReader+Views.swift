import UIKit
import WebKit

/// One UIKit view, with what is inside it.
extension TreeReader {
  func view(_ view: UIView, at origin: CGPoint, context: Context, collapse: Bool = true) throws
    -> Node?
  {
    guard !view.isHidden, view.alpha > 0.01 else { return nil }
    // A view that is blended into what is under it in a way of its own, such as one that cuts a hole,
    // shows nothing of its own.
    guard view.layer.compositingFilter == nil else { return nil }
    // The caret and a selection are not recorded: they end where the text does, and so say how wide a
    // masked text is (specs/platforms/ios.md#inputs, rule 8).
    guard !TreeReader.isCaretOrSelection(view) else { return nil }
    // A view with one side that is turned away shows nothing.
    guard !ReactNative.isTurnedAway(view) else { return nil }
    let size = view.bounds.size
    guard (size.width > 0 && size.height > 0) || ReactNative.showsOutside(view),
      size.width.isFinite, size.height.isFinite,
      origin.x.isFinite, origin.y.isFinite
    else { return nil }
    let hosting = TreeReader.isHostingView(view)
    if context.insideInput, hosting || view is UITextView || view is UITextField { return nil }
    // The text of a search token is the one text read inside an input.
    if context.insideInput, view is UILabel, context.tokens == nil || !TreeReader.isTokenLabel(view)
    {
      return nil
    }

    var context = context
    var unmaskedItself = context.unmaskedItself
    context.unmaskedItself = false
    // A React Native view that was handed out again for another element is a new view (feature spec 010, rule 22).
    let id = ReactNative.tag(of: view).map { ids.id(for: view, tag: $0) } ?? ids.id(for: view)
    let node = Node(id: id, type: .view, frame: CGRect(origin: origin, size: size))

    if !Layers.isApples(type(of: view)) {
      context.insideUIKitPart = false
    } else if Layers.isUIKitPart(view) {
      context.insideUIKitPart = true
    }

    // The markers of a UIKit view are words on the view itself (specs/feature-specs/009-uikit.md, rules 5 to 8).
    let words = UIKitMarkers.words(of: view)
    if words.contains(.block) {
      node.type = .placeholder
      node.label = "blocked"
      blockWebViews(in: view)
      return node
    }
    if words.contains(.ignore) { context.ignore = true }
    if words.contains(.mask) {
      // A view that carries both is masked: the safer of the two.
      context.mask = true
      unmaskedItself = false
    } else if words.contains(.unmask) {
      context.mask = false
      unmaskedItself = true
    }

    let (identifier, otherIdentifier) = TreeReader.identifiers(of: view)
    if let identifier {
      // A selector matches a React Native view when it matches either of its identifiers (feature spec 010, rule 12).
      let both = [identifier] + (otherIdentifier.map { [$0] } ?? [])
      func matched(_ selector: [IdentifierMatcher]) -> Bool {
        selector.contains { matcher in both.contains { matcher.matches($0) } }
      }
      if matched(options.blockSelector) {
        node.type = .placeholder
        node.label = "blocked"
        blockWebViews(in: view)
        return node
      }
      if !unmaskedItself, matched(options.maskTextSelector) { context.mask = true }
      if matched(options.ignoreSelector) { context.ignore = true }
      node.identifier = identifier
      node.otherIdentifier = otherIdentifier
    }

    // A view that a guest's toolkit draws in, such as Flutter's. Nothing inside it says what the
    // toolkit drew: its guest hands that over, and with no guest it is a placeholder (feature spec
    // 012, rules 10 and 20).
    let guest = Guests.shared.guest(of: view)
    if let toolkit = guest?.traits.label ?? Guests.shared.toolkit(of: view) {
      try guestView(view, of: guest, toolkit: toolkit, node: node, context: context)
      return node
    }

    if let webView = view as? WKWebView, WebViewRegistry.shared.isRecorded(webView) {
      // Its pages are recorded (feature 004). The page is drawn where the web view is.
      let key = ObjectIdentifier(webView)
      if webViews[key] == nil { webViews[key] = false }
      node.type = .web
      node.webKey = key
      return node
    }
    if let label = TreeReader.placeholderLabel(for: view) {
      node.type = .placeholder
      node.label = label
      return node
    }

    if context.insideInput, TreeReader.holdsTypedText(view) {
      node.children = try tokens(in: view, context: context)
      return node.children.isEmpty ? nil : node
    }

    layerStyle(of: view, into: node)
    if let wheel = context.wheel, view is UITableViewCell {
      let middle = view.convert(CGPoint(x: view.bounds.midX, y: view.bounds.midY), to: wheel)
      let shown = Double(TreeReader.wheelFade(of: wheel, at: middle.y))
      if shown < 0.999 {
        let opacity = (node.style.opacity ?? 1) * shown
        guard opacity > 0.01 else { return nil }
        node.style.opacity = opacity
      }
    }
    if let control = view as? UIControl, !control.isEnabled { node.disabled = true }
    if let backdrop = Blur.backdrop(of: view) {
      if let part = backdrop.part {
        let blurred = Node(id: ids.id(for: part), type: .view, frame: backdrop.partFrame)
        blurred.style.backdropBlur = backdrop.blur
        node.children = [blurred]
      } else if backdrop.blur > 0 {
        node.style.backdropBlur = backdrop.blur
      }
      if let fade = backdrop.fade {
        node.style.backgroundGradient = fade
      } else if node.style.backgroundColor == nil {
        node.style.backgroundColor = backdrop.tint
      }
      if let corner = backdrop.corner, node.style.borderRadius == nil {
        node.style.borderRadius = [corner]
      }
      if backdrop.leaf { return collapse ? TreeReader.passing(node) : node }
      if backdrop.bar {
        if node.style.borderRadius == nil {
          node.style.borderRadius = [min(size.width, size.height) / 2]
        }
        context.appearance = view.window?.traitCollection
      }
    }

    if hosting {
      if TreeReader.isAppsHostingView(view) { swiftUIHosts.add(view) }
      if let list = try displayList(of: view) {
        dark = view.traitCollection.userInterfaceStyle == .dark
        node.children = try items(of: list, host: id, parent: id, context: context).filter {
          $0.edge == nil
        }
      }
    } else if let label = view as? UILabel {
      if let text = labelText(of: label, node: node, context: context) { return text }
    } else if let field = view as? UITextField {
      try input(field, node: node, context: context)
      // An unmask marker on the field itself unmasks it, a password field too.
      if words.contains(.unmask), !words.contains(.mask) {
        (node.ownInput ?? node).unmaskedItself = true
      }
      return node
    } else if let textView = view as? UITextView {
      if textView.isEditable {
        editor(textView, node: node, context: context)
        return node
      }
      if let string = textView.attributedText, string.length > 0 {
        return try shownText(
          of: textView, string: TreeReader.withLinkLook(string, of: textView), node: node,
          context: context)
      }
    } else if let toggle = view as? UISwitch {
      node.type = .switchControl
      node.checked = toggle.isOn
      node.ignored = context.ignore
      node.style = Style()
      node.children = try switchParts(of: toggle, node: node, context: context)
      return node
    } else if let slider = view as? UISlider {
      node.type = .slider
      node.number = Double(slider.value)
      node.minimum = Double(slider.minimumValue)
      node.maximum = Double(slider.maximumValue)
      node.ignored = context.ignore
      node.style = Style()
      node.children = try sliderParts(of: slider, node: node, context: context)
      return node
    } else if let progress = view as? UIProgressView {
      node.type = .progress
      node.shape = "linear"
      node.number = Double(progress.progress)
      node.children = try progressParts(of: progress, node: node, context: context)
      // A bar that holds nothing is drawn by the replay, which has no use for the bar's own style.
      if node.children.isEmpty { node.style = Style() }
      return node
    } else if let spinner = view as? UIActivityIndicatorView {
      guard spinner.isAnimating || !spinner.hidesWhenStopped else { return nil }
      node.children = spinnerParts(of: spinner, node: node, context: context)
      // A replay turns a round progress that shows no amount. A spinner that stands still is
      // recorded as the picture it shows.
      if spinner.isAnimating || node.children.isEmpty {
        node.type = .progress
        node.shape = "circular"
      }
      if node.children.isEmpty { node.style = Style() }
      return node
    } else if let segmented = view as? UISegmentedControl,
      let parts = try segments(of: segmented, node: node, context: context)
    {
      node.children = parts
      return node
    } else if view is UIControl, UIKitNames.inherits(view, from: UIKitNames.appleButton) {
      appleButton(view, node: node, context: context)
      return node
    } else if let paste = view as? UIPasteControl {
      pasteControl(paste, node: node, context: context)
      return node
    } else if let stepper = view as? UIStepper {
      node.children = try stepperParts(of: stepper, context: context)
      return node
    } else if let well = view as? UIColorWell {
      // The ring around the chosen color is a picture. A ring in the same colors stands for it.
      var inner = context
      inner.leavesPicturesOut = true
      node.children = try children(of: well, context: inner)
      if !TreeReader.ownPictures(in: well).isEmpty {
        node.style.backgroundGradient = TreeReader.colorWellRing
        node.style.borderRadius = [min(size.width, size.height) / 2]
      }
      return node
    } else if UIKitNames.inherits(view, from: UIKitNames.searchBarBackground),
      let bar = TreeReader.searchBar(around: view), bar.backgroundImage == nil
    {
      // The background of a search bar is a picture UIKit makes itself. It is the bar's tint, when
      // the app gave it one, and is left out otherwise (specs/platforms/ios.md#controls, rule 17).
      guard (view as? UIImageView)?.image != nil, bar.searchBarStyle != .minimal,
        let tint = bar.barTintColor,
        let hex = Colors.hex(tint, in: context.appearance ?? view.traitCollection),
        Colors.alpha(of: hex) > 0
      else { return nil }
      node.style.backgroundColor = hex
      return node
    } else if let wheel = view as? UIPickerView {
      var inner = context
      inner.wheel = wheel
      node.children = try children(of: wheel, context: inner)
    } else if let imageView = view as? UIImageView, let image = imageView.image {
      return shownPicture(of: imageView, image: image, node: node, context: context)
    } else if let scroll = view as? UIScrollView, context.wheel == nil {
      let inset = scroll.adjustedContentInset
      let position = CGPoint(
        x: max(0, scroll.contentOffset.x + inset.left),
        y: max(0, scroll.contentOffset.y + inset.top))
      node.scroll = position
      node.contentSize = TreeReader.contentSize(of: scroll)
      // The bars that show how far the view has scrolled lie over its content.
      var bars: [Node] = []
      node.children = try children(
        of: view, context: context, content: CGPoint(x: inset.left, y: inset.top), bars: &bars)
      for bar in bars {
        bar.frame.origin.x -= position.x
        bar.frame.origin.y -= position.y
      }
      let over = keptPlaces.staying(in: node) + bars
      if !over.isEmpty { return TreeReader.held(node, with: over) }
    } else if let paragraph = ReactNative.paragraph(of: view),
      let string = ReactNative.attributedText(of: paragraph)
    {
      // The text of a React Native <Text>, which this content view draws in code: a text, and no
      // drawing (feature spec 010, rules 9 to 11). An empty one shows nothing.
      guard string.length > 0 else { return nil }
      return paragraphText(string, of: paragraph, in: view, node: node, context: context)
    } else if let items = try tabBarItems(of: view, node: node, context: context) {
      node.children = items
    } else {
      try ownContent(of: view, node: node, context: context)
    }
    return collapse ? TreeReader.passing(node) : node
  }

  /// The identifier of a view that selectors and keywords are matched against, and for a React Native
  /// view its second one: its `accessibilityIdentifier`, which is its `testID` and what the SDK's own
  /// identifier marker sets, then its `nativeID` (specs/platforms/ios.md#identifiers, feature spec 010,
  /// rules 15 and 16). The second is nil when the view has one identifier, or two that are equal.
  static func identifiers(of view: UIView) -> (String?, String?) {
    var identifier = view.accessibilityIdentifier.flatMap { $0.isEmpty ? nil : $0 }
    // UIKit gives the view of a symbol the symbol's name. That is not an identifier of the developer's.
    if let image = (view as? UIImageView)?.image, image.accessibilityIdentifier == identifier {
      identifier = nil
    }
    // SwiftUI gives some of its UIKit views the name of a class of its own.
    if identifier?.hasPrefix("_Tt") == true { identifier = nil }
    guard let nativeId = ReactNative.nativeId(of: view), nativeId != identifier else {
      return (identifier, nil)
    }
    guard let identifier else { return (nativeId, nil) }
    return (identifier, nativeId)
  }

  /// A view that shows content with no structure is a placeholder, labelled by its class.
  static func placeholderLabel(for view: UIView) -> String? {
    var current: AnyClass? = type(of: view)
    while let known = current, known != UIView.self {
      switch NSStringFromClass(known) {
      case "WKWebView": return "web"
      case "MKMapView", "GMSMapView": return "map"
      case "PKCanvasView": return "drawing"
      default: current = known.superclass()
      }
    }
    for layer in [view.layer] + (view.layer.sublayers ?? []) {
      switch NSStringFromClass(type(of: layer)) {
      case "AVPlayerLayer": return "video"
      case "AVCaptureVideoPreviewLayer": return "camera"
      default: break
      }
    }
    return nil
  }
}
