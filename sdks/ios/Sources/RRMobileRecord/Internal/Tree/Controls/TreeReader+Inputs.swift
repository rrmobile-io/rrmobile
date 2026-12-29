import UIKit

/// Inputs.
extension TreeReader {
  /// Reads a text field into `node`. A field that draws a border or a background, or that holds
  /// pictures beside its text, becomes a box that holds those and the input, so that the input's own
  /// box is where the text is.
  func input(_ field: UITextField, node: Node, context: Context) throws {
    // What the field shows besides its value. No text is read inside it, but for the texts of a search
    // field's tokens, which are masked as its value is (specs/platforms/ios.md#inputs, rule 7).
    var inner = context
    inner.insideInput = true
    let kind = TreeReader.inputKind(
      keyboard: field.keyboardType, returnKey: field.returnKeyType,
      search: field is UISearchTextField, multiline: false)
    let tokens = (field as? UISearchTextField)?.tokens.count ?? 0
    if tokens > 0 { inner.tokens = kind }
    let decorations = try children(of: field, context: inner)
    let bounds = field.bounds
    let textBox = field.textRect(forBounds: bounds)
    let fills =
      abs(textBox.minX - bounds.minX) < 0.5 && abs(textBox.minY - bounds.minY) < 0.5
      && abs(textBox.width - bounds.width) < 0.5 && abs(textBox.height - bounds.height) < 0.5

    let input: Node
    if decorations.isEmpty, node.style.isEmpty, fills || textBox.width <= 0 || textBox.height <= 0 {
      input = node
    } else {
      let key = ItemKey(host: node.id, identity: 0, parent: node.id, index: 0, kind: "input")
      input = Node(
        id: ids.id(for: key), type: .input,
        frame: textBox.width > 0 && textBox.height > 0 ? textBox : bounds)
      input.identifier = node.identifier
      input.disabled = node.disabled
      node.identifier = nil
      node.disabled = false
      node.children = decorations + [input]
      node.ownInput = input
    }

    let value = field.text ?? ""
    input.type = .input
    input.value = value
    input.focused = field.isFirstResponder
    input.isPassword = TreeReader.isPassword(
      secure: field.isSecureTextEntry, content: field.textContentType)
    input.inputKind = kind
    TreeReader.readKeys(of: field, into: input)
    input.maskDecision = context.mask
    input.ignored = context.ignore
    if let font = field.font { TextReader.apply(font, to: &input.style) }
    if let color = field.textColor {
      input.style.color = Colors.hex(color, in: field.traitCollection)
    }
    input.style.textAlign = TextReader.side(field.textAlignment, rightToLeft: rightToLeft)

    // A search field that holds tokens shows no placeholder.
    guard value.isEmpty, tokens == 0 else { return }
    var placeholder =
      field.attributedPlaceholder ?? NSAttributedString(string: field.placeholder ?? "")
    guard placeholder.length > 0 else { return }
    // UIKit draws a placeholder with no color of its own in placeholderText, also when it has a
    // font of its own, as React Native's is when the app sets no placeholderTextColor.
    let noFont = placeholder.attribute(.font, at: 0, effectiveRange: nil) == nil
    let noColor = placeholder.attribute(.foregroundColor, at: 0, effectiveRange: nil) == nil
    if noFont || noColor {
      let styled = NSMutableAttributedString(attributedString: placeholder)
      let all = NSRange(location: 0, length: styled.length)
      if noFont, let font = field.font { styled.addAttribute(.font, value: font, range: all) }
      if noColor {
        styled.addAttribute(
          .foregroundColor,
          value: UIColor.placeholderText.resolvedColor(with: field.traitCollection), range: all)
      }
      placeholder = styled
    }
    var box = field.placeholderRect(forBounds: bounds)
    guard box.width > 0, box.height > 0 else { return }
    if input !== node { box = box.offsetBy(dx: -input.frame.minX, dy: -input.frame.minY) }
    let key = ItemKey(host: node.id, identity: 0, parent: node.id, index: 0, kind: "placeholder")
    let text = Node(id: ids.id(for: key), type: .text, frame: box)
    text.maskDecision = context.mask
    TextReader.fill(
      text, from: placeholder, lineLimit: 1, rightToLeft: rightToLeft,
      alignment: field.textAlignment == .natural ? nil : field.textAlignment,
      fit: TextReader.Fit(truncation: .byTruncatingTail), cache: texts
    )
    input.children.append(text)
  }

  /// Reads a text view that can be edited into `node`: an input.
  func editor(_ textView: UITextView, node: Node, context: Context) {
    node.type = .input
    node.value = textView.text ?? ""
    node.focused = textView.isFirstResponder
    node.isPassword = TreeReader.isPassword(
      secure: textView.isSecureTextEntry, content: textView.textContentType)
    node.inputKind = TreeReader.inputKind(
      keyboard: textView.keyboardType, returnKey: textView.returnKeyType, search: false,
      multiline: true)
    TreeReader.readKeys(of: textView, into: node)
    node.maskDecision = context.mask
    node.ignored = context.ignore
    if let font = textView.font { TextReader.apply(font, to: &node.style) }
    if let color = textView.textColor {
      node.style.color = Colors.hex(color, in: textView.traitCollection)
    }
  }

  /// The first row that fits, from the top (specs/platforms/ios.md#inputs).
  static func inputKind(
    keyboard: UIKeyboardType, returnKey: UIReturnKeyType, search: Bool, multiline: Bool
  ) -> InputKind {
    switch keyboard {
    case .emailAddress: return .email
    case .numberPad, .decimalPad, .numbersAndPunctuation, .asciiCapableNumberPad: return .number
    case .phonePad, .namePhonePad: return .tel
    case .URL, .webSearch: return .url
    default: break
    }
    if search || returnKey == .search { return .search }
    return multiline ? .textarea : .text
  }

  /// What the keyboard of an input looks like, where its kind does not say it
  /// (specs/format/wireframes.md#input). A password input says neither.
  private static func readKeys(of input: UITextInputTraits, into node: Node) {
    guard !node.isPassword else { return }
    node.keyboard = keyboard(input.keyboardType ?? .default)
    node.enterKey = enterKey(input.returnKeyType ?? .default)
  }

  /// The keys of a keyboard that has others than those of its input kind. Nil for every other one.
  static func keyboard(_ type: UIKeyboardType) -> String? {
    switch type {
    case .numbersAndPunctuation: return "numbers-and-signs"
    case .namePhonePad: return "text"
    case .webSearch: return "web-search"
    default: return nil
    }
  }

  /// What the return key does. Nil for a plain one.
  static func enterKey(_ type: UIReturnKeyType) -> String? {
    switch type {
    case .done: return "done"
    case .go: return "go"
    case .send: return "send"
    case .next: return "next"
    case .search, .google, .yahoo: return "search"
    case .join: return "join"
    case .route: return "route"
    case .continue: return "continue"
    default: return nil
    }
  }
}
