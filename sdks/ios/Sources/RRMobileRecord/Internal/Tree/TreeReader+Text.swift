import UIKit

/// The texts of UIKit views and of React Native.
extension TreeReader {
  /// The text a label shows. Nil for a label with no text.
  func labelText(of label: UILabel, node: Node, context: Context) -> Node? {
    let size = label.bounds.size
    var string = label.attributedText ?? NSAttributedString(string: label.text ?? "")
    if string.length > 0 {
      node.type = .text
      node.maskDecision = context.mask
      // The text of a search token: the input's kind says how it is masked.
      if context.insideInput { node.inputKind = context.tokens }
      // Some labels of UIKit's own keep beside the string what it is drawn with: a segment's
      // title its color, and from iOS 26 a tab's title and a badge their font as well.
      // A color that stands for the tint, as a chosen tab's title has, is the label's own tint:
      // inside a bar the colors are read in the window's appearance, which has another tint.
      let color = label.textColor.map {
        $0.isEqual(UIColor.tintColor) ? label.tintColor ?? $0 : $0
      }
      let beside: [(NSAttributedString.Key, Any?)] = [
        (.foregroundColor, color), (.font, label.font),
      ]
      for (key, value) in beside {
        guard let value else { continue }
        var bare: [NSRange] = []
        string.enumerateAttribute(key, in: NSRange(location: 0, length: string.length)) {
          found, range, _ in
          if found == nil { bare.append(range) }
        }
        if !bare.isEmpty {
          let whole = NSMutableAttributedString(attributedString: string)
          for range in bare { whole.addAttribute(key, value: value, range: range) }
          string = whole
        }
      }
      var fit = TextReader.Fit(truncation: label.lineBreakMode)
      // A label that shrinks its one line to fit draws it as wide as itself. A text that fits by
      // shrinking is shown whole; one that stops at its smallest scale may still be cut.
      if label.adjustsFontSizeToFitWidth, label.numberOfLines == 1,
        let scale = TextReader.fittingScale(
          string, width: size.width, least: label.minimumScaleFactor)
      {
        string = TextReader.scaled(string, by: scale)
        if scale > label.minimumScaleFactor + 0.001 { fit.cut = false }
      }
      // A color with a light and a dark value is read as it is in the label's own appearance.
      let traits = context.appearance ?? label.traitCollection
      traits.performAsCurrent {
        let shown = TextReader.fill(
          node, from: string, lineLimit: label.numberOfLines == 0 ? nil : label.numberOfLines,
          rightToLeft: rightToLeft,
          alignment: label.textAlignment == .natural ? nil : label.textAlignment,
          fit: fit, cache: texts, middle: true
        )
        if let shown { node.inline = inlineBoxes(in: shown, context: context, traits: traits) }
      }
      return node
    }
    return nil
  }

  /// True for a text whose lines are lower than its letters, such as a large text on a small line
  /// height: its letters reach above its first line and below its last.
  static func lettersLeaveLines(_ text: Node) -> Bool {
    guard let lineHeight = text.style.lineHeight, lineHeight > 0, let size = text.style.fontSize
    else { return false }
    return lineHeight < size
  }

  /// The text of a React Native paragraph, read from its `attributedText` and laid out again in the
  /// box its content view draws it in: inside the paragraph's padding, as large as React Native laid
  /// it out (feature spec 010, rule 9). React Native keeps the number of lines and how a text is cut
  /// short where they cannot be read: the box holds only the lines React Native showed, and a text
  /// that does not fit is cut at its end with an ellipsis, as React Native cuts it unless told otherwise.
  /// A view inside the text keeps its room among the letters, and is read as one of the paragraph's
  /// subviews (rule 10).
  func paragraphText(
    _ string: NSAttributedString, of paragraph: UIView, in textView: UIView, node: Node,
    context: Context
  ) -> Node {
    let box =
      ReactNative.drawingFrame(of: textView) ?? CGRect(origin: .zero, size: textView.bounds.size)
    node.type = .text
    node.frame = CGRect(
      x: node.frame.minX + box.minX, y: node.frame.minY + box.minY, width: box.width,
      height: box.height)
    node.maskDecision = context.mask
    // A keyword masks the text when it is a word of one of the paragraph's identifiers (rules 11 and 12).
    let (identifier, otherIdentifier) = TreeReader.identifiers(of: paragraph)
    if node.identifier == nil, let identifier {
      node.identifier = identifier
      node.otherIdentifier = otherIdentifier
    }
    let traits = context.appearance ?? textView.traitCollection
    // What the React Native SDK read of the paragraph, where an app has it: the lines the text may
    // take, where it is cut short, and whether it shrinks to fit.
    let told = paragraph.drawnParagraph
    let lineLimit = told.flatMap { $0.lineLimit > 0 ? $0.lineLimit : nil }
    traits.performAsCurrent {
      var string = string
      var fit = TextReader.Fit(truncation: told?.truncation ?? .byTruncatingTail)
      if let told, told.shrinksToFit {
        var largest: CGFloat = 0
        string.enumerateAttribute(.font, in: NSRange(location: 0, length: string.length)) {
          value, _, _ in
          if let font = value as? UIFont { largest = max(largest, font.pointSize) }
        }
        // React Native's smallest size: the one the app set, or its scale of the largest font, and never under 4 points.
        let leastSize = told.minimumFontSize ?? max((told.minimumFontScale ?? 0) * largest, 4)
        if let scale = texts.fittingScale(
          string, size: box.size, lineLimit: lineLimit, leastSize: leastSize)
        {
          string = TextReader.scaled(string, by: scale, fontsOnly: true, leastSize: leastSize)
          // A text that fits by shrinking is shown whole.
          if scale * largest > leastSize + 0.01 { fit.cut = false }
        }
      }
      let shown = TextReader.fill(
        node, from: string, lineLimit: lineLimit, rightToLeft: rightToLeft, fit: fit, cache: texts)
      if let shown { node.inline = ReactNative.inlineRoom(in: shown) }
    }
    return node
  }

  /// A text view that shows text is a view that scrolls. Its text lies inside the insets of its text
  /// container, and the views the app put in the text view lie over the text
  /// (specs/feature-specs/009-uikit.md, rules 26 to 29).
  func shownText(
    of textView: UITextView, string full: NSAttributedString, node: Node, context: Context
  ) throws -> Node {
    let inset = textView.adjustedContentInset
    let content = CGPoint(x: inset.left, y: inset.top)
    let position = CGPoint(
      x: max(0, textView.contentOffset.x + inset.left),
      y: max(0, textView.contentOffset.y + inset.top))
    node.scroll = position
    node.contentSize = TreeReader.contentSize(of: textView)
    let container = textView.textContainer
    let margins = textView.textContainerInset
    let padding = container.lineFragmentPadding
    var string = full
    // A text container that is one of several shows its own part of the text (rule 28). Only a text
    // view on TextKit 1 can have several. Asking one on TextKit 2 for its layout manager would move
    // it to TextKit 1.
    if textView.textLayoutManager == nil {
      let layout = textView.layoutManager
      if layout.textContainers.count > 1 {
        let characters = layout.characterRange(
          forGlyphRange: layout.glyphRange(for: container), actualGlyphRange: nil)
        guard characters.location != NSNotFound, NSMaxRange(characters) <= full.length else {
          return node
        }
        string = full.attributedSubstring(from: characters)
      }
    }
    let given = container.size.width
    let width =
      given > 0 && given.isFinite ? given : textView.bounds.width - margins.left - margins.right
    var height =
      max(textView.contentSize.height, textView.bounds.height) - margins.top - margins.bottom
    if container.size.height > 0, container.size.height.isFinite {
      height = min(height, container.size.height)
    }
    let origin = CGPoint(x: content.x + margins.left, y: content.y + margins.top)
    let traits = context.appearance ?? textView.traitCollection
    let limit = container.maximumNumberOfLines
    if string.length > 0, width > 2 * padding {
      if container.exclusionPaths.isEmpty {
        // Rule 26: the box the lines are laid out in, inside the inset and the padding of each line.
        let text = part(
          "text", of: node,
          frame: CGRect(
            x: origin.x + padding, y: origin.y, width: width - 2 * padding, height: max(0, height)))
        text.type = .text
        text.maskDecision = context.mask
        // A text view scrolls what does not fit its height. It cuts the text only at a number of lines.
        let fit = TextReader.Fit(truncation: container.lineBreakMode, cutsAtHeight: false)
        traits.performAsCurrent {
          let shown = TextReader.fill(
            text, from: string, lineLimit: limit == 0 ? nil : limit, rightToLeft: rightToLeft,
            fit: fit, cache: texts)
          if let shown { text.inline = inlineBoxes(in: shown, context: context, traits: traits) }
          TextReader.addLeading(to: text, of: string)
        }
        node.children.append(text)
      } else {
        // Rule 27: text that flows around the container's exclusion paths is a text for each run of
        // lines that begin and end in the same places.
        for (index, block) in TextReader.blocks(of: string, width: width, like: container)
          .enumerated()
        {
          let text = part(
            "text", index, of: node, frame: block.frame.offsetBy(dx: origin.x, dy: origin.y))
          text.type = .text
          text.maskDecision = context.mask
          let paragraph =
            string.attribute(.paragraphStyle, at: block.range.location, effectiveRange: nil)
            as? NSParagraphStyle
          let side = paragraph.map { TextReader.side($0.alignment, rightToLeft: rightToLeft) }
          traits.performAsCurrent {
            let shown = string.attributedSubstring(from: block.range)
            TextReader.fill(
              text, shown: shown, lineBreaks: block.lineBreaks, side: side, rightToLeft: rightToLeft
            )
            text.inline = inlineBoxes(in: shown, context: context, traits: traits)
            TextReader.addLeading(to: text, of: shown)
          }
          node.children.append(text)
        }
      }
    }
    // The views the app put in the text view lie over its text. UIKit's own views inside it, which
    // draw the text and the selection, are left out.
    var bars: [Node] = []
    node.children += try children(
      of: textView, context: context, content: content, bars: &bars,
      except: TreeReader.isTextViewsOwn)
    for bar in bars {
      bar.frame.origin.x -= position.x
      bar.frame.origin.y -= position.y
    }
    return bars.isEmpty ? node : TreeReader.held(node, with: bars)
  }

  /// A text view draws its links in its own link attributes, and in its tint color where those name
  /// none, whatever the string says (specs/platforms/ios.md#text, rule 18).
  static func withLinkLook(_ string: NSAttributedString, of textView: UITextView)
    -> NSAttributedString
  {
    var links: [NSRange] = []
    string.enumerateAttribute(.link, in: NSRange(location: 0, length: string.length)) {
      value, range, _ in
      if value != nil { links.append(range) }
    }
    guard !links.isEmpty else { return string }
    var look = textView.linkTextAttributes ?? [:]
    if look[.foregroundColor] == nil, let tint = textView.tintColor {
      look[.foregroundColor] = tint
    }
    guard !look.isEmpty else { return string }
    let out = NSMutableAttributedString(attributedString: string)
    for range in links { out.addAttributes(look, range: range) }
    return out
  }

  /// True for a view UIKit puts inside a text view to draw its text, its selection and the like. A
  /// scroll bar is not one of them.
  static func isTextViewsOwn(_ view: UIView) -> Bool {
    let viewClass: AnyClass = type(of: view)
    guard viewClass != UIView.self, Layers.isApples(viewClass),
      !UIKitNames.inherits(view, from: UIKitNames.scrollBar)
    else { return false }
    let name = NSStringFromClass(viewClass)
    return name.hasPrefix("_") || name.hasPrefix("UIText")
  }
}
