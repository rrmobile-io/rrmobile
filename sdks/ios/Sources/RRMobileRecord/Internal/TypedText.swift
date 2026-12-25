import UIKit

/// What is typed in a text field, and what is around it that would say how wide the text is
/// (specs/platforms/ios.md#inputs, rules 2, 7 and 8).
extension TreeReader {
  /// True for a caret, and for what shows a selection: its highlight and its handles. UIKit's own have
  /// these public protocols, and so do those of an app that draws its own.
  static func isCaretOrSelection(_ view: UIView) -> Bool {
    view is UITextCursorView || view is UITextSelectionHighlightView
      || view is UITextSelectionHandleView
      || UIKitNames.besideCaret.contains(NSStringFromClass(type(of: view)))
  }

  /// True for the view a text field shows what was typed in: a scrolling view while it is typed in.
  static func holdsTypedText(_ view: UIView) -> Bool {
    view.superview is UITextField
      && (view is UIScrollView || UIKitNames.inherits(view, from: UIKitNames.typedText))
  }

  /// The tokens of a search field, the one thing read in the view that holds what was typed. That view
  /// is as wide as the text and scrolls with it, so neither is recorded, and once it has scrolled its
  /// tokens are left out: their places would say how far (specs/platforms/ios.md#inputs, rule 8).
  func tokens(in holder: UIView, context: Context) throws -> [Node] {
    guard context.tokens != nil, holder.bounds.origin == .zero else { return [] }
    var found: [Node] = []
    func look(in parent: UIView) throws {
      for child in parent.subviews {
        if UIKitNames.inherits(child, from: UIKitNames.searchToken) {
          let place = child.convert(child.bounds.origin, to: holder)
          if holder.bounds.intersects(CGRect(origin: place, size: child.bounds.size)),
            let node = try view(child, at: place, context: context)
          {
            found.append(node)
          }
        } else {
          try look(in: child)
        }
      }
    }
    try look(in: holder)
    return found
  }

  /// True for the label that shows the text of a search token.
  static func isTokenLabel(_ view: UIView) -> Bool {
    guard let holder = view.superview else { return false }
    return UIKitNames.inherits(holder, from: UIKitNames.searchToken)
  }

  static func isPassword(secure: Bool, content: UITextContentType?) -> Bool {
    secure || content == .password || content == .newPassword
  }
}
