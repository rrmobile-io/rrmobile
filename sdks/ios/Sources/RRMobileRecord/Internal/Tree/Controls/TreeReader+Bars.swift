import UIKit

/// Segmented controls, and the parts of tab bars and search bars.
extension TreeReader {
  /// A segmented control as it says it looks (specs/platforms/ios.md#controls, rule 5). UIKit draws
  /// its track, its lines and its selected segment with stretched pictures, which are left out. Nil
  /// when the app gave the control a background picture of its own, or when its segments are not
  /// where the SDK knows them: the control is then read as any other view.
  func segments(of control: UISegmentedControl, node: Node, context: Context) throws
    -> [Node]?
  {
    guard control.backgroundImage(for: .normal, barMetrics: .default) == nil else { return nil }
    var found: [(view: UIView, frame: CGRect)] = []
    func find(in view: UIView, depth: Int) {
      for sub in view.subviews {
        if UIKitNames.name(of: type(of: sub)) == UIKitNames.segment {
          found.append((sub, sub.convert(sub.bounds, to: control)))
        } else if depth < 3 {
          find(in: sub, depth: depth + 1)
        }
      }
    }
    find(in: control, depth: 0)
    guard !found.isEmpty, found.count == control.numberOfSegments else { return nil }
    // From left to right. `selectedSegmentIndex` counts from the side the reading starts on.
    found.sort { $0.frame.minX < $1.frame.minX }
    var selected: Int?
    if found.indices.contains(control.selectedSegmentIndex) {
      let fromRight = control.effectiveUserInterfaceLayoutDirection == .rightToLeft
      selected =
        fromRight ? found.count - 1 - control.selectedSegmentIndex : control.selectedSegmentIndex
    }

    let traits = context.appearance ?? control.traitCollection
    if node.style.backgroundColor == nil {
      node.style.backgroundColor = Colors.hex(.tertiarySystemFill, in: traits)
    }
    var nodes: [Node] = []
    if TreeReader.keepsLines(control) {
      let height = control.bounds.height * TreeReader.segmentLineHeight
      for place in found.indices.dropFirst() where place != selected && place - 1 != selected {
        let middle = (found[place - 1].frame.maxX + found[place].frame.minX) / 2
        let key = ItemKey(host: node.id, identity: 0, parent: node.id, index: place, kind: "line")
        let line = Node(
          id: ids.id(for: key), type: .view,
          frame: CGRect(
            x: middle - 0.5, y: (control.bounds.height - height) / 2, width: 1, height: height)
        )
        line.style.backgroundColor = Colors.hex(.systemFill, in: traits)
        nodes.append(line)
      }
    }
    if let selected {
      let inset = TreeReader.segmentSelectionInset
      let frame = found[selected].frame.insetBy(dx: inset, dy: inset)
      if frame.width > 0, frame.height > 0 {
        let key = ItemKey(host: node.id, identity: 0, parent: node.id, index: 0, kind: "selection")
        let selection = Node(id: ids.id(for: key), type: .view, frame: frame)
        let standard: UIColor = traits.userInterfaceStyle == .dark ? .systemGray2 : .white
        if control.selectedSegmentTintColor == nil, node.style.backdropBlur != nil {
          // On glass, as a search bar's scope bar is from iOS 26, UIKit shows the selection through a lens.
          selection.style.backgroundColor = Blur.lensTint(dark: traits.userInterfaceStyle == .dark)
        } else {
          selection.style.backgroundColor = Colors.hex(
            control.selectedSegmentTintColor ?? standard, in: traits)
        }
        let radius = min(
          (node.style.borderRadius?.max() ?? 0) - inset, min(frame.width, frame.height) / 2)
        if radius > 0 { selection.style.borderRadius = [radius] }
        nodes.append(selection)
      }
    }
    for segment in found {
      if let inside = try view(segment.view, at: segment.frame.origin, context: context) {
        TreeReader.append(inside, to: &nodes)
      }
    }
    return nodes
  }

  /// How far inside its segment the selected segment is drawn, and how much of the control's height
  /// a line between two segments covers. The SDK's own numbers, compared with the screen.
  static let segmentSelectionInset: CGFloat = 2
  static let segmentLineHeight: CGFloat = 0.54

  /// Whether UIKit keeps pictures for the lines between the segments, which it does before iOS 26:
  /// each picture of the track then holds a picture one point wide.
  static func keepsLines(_ control: UISegmentedControl) -> Bool {
    control.subviews.contains { track in
      track is UIImageView && UIKitNames.name(of: type(of: track)) != UIKitNames.segment
        && track.subviews.contains { $0 is UIImageView && $0.bounds.width > 0 }
    }
  }

  /// The color of a one-color picture that UIKit draws through a vibrancy effect, as the tab bar of
  /// iOS 17 and 18 draws the picture of an item that is not chosen (specs/platforms/ios.md#controls,
  /// rule 15). Its tint is white, and the effect turns it into a color UIKit does not say. The SDK
  /// records it in the color of the title beside it, and in a gray of its own where there is none.
  /// Nil for any other picture.
  static func vibrantColor(of imageView: UIImageView) -> UIColor? {
    guard imageView.layer.filters?.isEmpty == false, let holder = imageView.superview,
      let effectView = holder.superview as? UIVisualEffectView, effectView.contentView === holder,
      effectView.effect is UIVibrancyEffect
    else { return nil }
    for case let title as UILabel in holder.subviews {
      if let color = title.textColor { return color }
    }
    return vibrantGray
  }

  /// The SDK's own number, compared with the screen of iOS 17.5 and 18.5 in the light and the dark appearance.
  static let vibrantGray = UIColor(white: 146.0 / 255, alpha: 1)

  /// What the tab bar of iOS 26 shows (specs/platforms/ios.md#controls, rule 14). UIKit keeps every item
  /// twice, as it looks and as it looks when it is chosen, and shows the second copy only through the
  /// lens that lies on the chosen item. The SDK records the lens as a capsule, and every item once:
  /// the chosen copy of an item whose middle is in the lens, and the other copy of every other item.
  /// Nil for any other view, and for a tab bar that is not built this way, which is read as it is.
  func tabBarItems(of view: UIView, node: Node, context: Context) throws -> [Node]? {
    guard UIKitNames.name(of: type(of: view)) == UIKitNames.tabBarGlass else { return nil }
    var lens: UIView?
    var chosen: UIView?
    var plain: UIView?
    for sub in view.subviews {
      let name = NSStringFromClass(type(of: sub))
      if name == UIKitNames.tabBarLens {
        lens = sub
      } else if name.hasSuffix(UIKitNames.tabBarChosenItems) {
        chosen = sub
      } else if name.hasSuffix(UIKitNames.tabBarItems) {
        plain = sub
      }
    }
    guard let lens, let chosen, let plain else { return nil }
    let shown = { (part: UIView) in !part.isHidden && part.alpha > 0.01 }
    let hole = shown(lens) && shown(chosen) ? lens.frame : .null
    var nodes: [Node] = []
    if !hole.isNull, hole.width > 0, hole.height > 0 {
      let pill = part("lens", of: node, frame: hole)
      pill.style.backgroundColor = Blur.lensTint(
        dark: view.window?.traitCollection.userInterfaceStyle == .dark)
      pill.style.borderRadius = [min(hole.width, hole.height) / 2]
      nodes.append(pill)
    }
    for sub in view.subviews where sub !== lens {
      guard sub === chosen || sub === plain else {
        if let other = try self.view(sub, at: sub.frame.origin, context: context) {
          TreeReader.append(other, to: &nodes)
        }
        continue
      }
      guard shown(sub) else { continue }
      for item in sub.subviews
      where hole.contains(sub.convert(item.center, to: view)) == (sub === chosen) {
        let origin = sub.convert(item.frame.origin, to: view)
        if let read = try self.view(item, at: origin, context: context) {
          TreeReader.append(read, to: &nodes)
        }
      }
    }
    return nodes
  }

  /// The search bar a view of UIKit's own lies in.
  static func searchBar(around view: UIView) -> UISearchBar? {
    var current = view.superview
    while let known = current {
      if let bar = known as? UISearchBar { return bar }
      current = known.superview
    }
    return nil
  }
}
