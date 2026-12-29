import UIKit

/// What a recording says about the keyboard on the screen: when it opens and closes, how high it is
/// and which language it types in. The keyboard itself is never read.
extension Recorder {
  /// Reports the keyboard when it opens, closes, or changes height or language
  /// (specs/format/events.md#plugin). Main thread only.
  func observeKeyboard(of recording: Session) {
    let center = NotificationCenter.default
    let moved: (Notification) -> Void = { [weak self, weak recording] notification in
      guard let self, let recording, self.isActive(recording), !recording.inBackground else {
        return
      }
      var height: CGFloat = 0
      if notification.name != UIResponder.keyboardWillHideNotification,
        let frame = (notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?
          .cgRectValue,
        let window = TreeReader.windows()?.key
      {
        height = max(0, WindowPlace.height(coveredBy: frame, of: window))
        if !height.isFinite { height = 0 }
      }
      self.reportKeyboard(height: height, to: recording)
    }
    for name in [
      UIResponder.keyboardWillShowNotification, UIResponder.keyboardWillChangeFrameNotification,
      UIResponder.keyboardWillHideNotification,
    ] {
      recording.observers.append(
        center.addObserver(forName: name, object: nil, queue: .main, using: moved))
    }
    recording.observers.append(
      center.addObserver(
        forName: UITextInputMode.currentInputModeDidChangeNotification, object: nil, queue: .main
      ) { [weak self, weak recording] _ in
        guard let self, let recording, self.isActive(recording), !recording.inBackground else {
          return
        }
        self.reportKeyboard(height: recording.keyboardHeight, to: recording)
      })
  }

  private func reportKeyboard(height: CGFloat, to recording: Session) {
    let language =
      height > 0
      ? KeyboardLanguage.next(
        after: recording.keyboardLanguage, mode: KeyboardLanguage.ofFocusedView())
      : nil
    guard
      abs(height - recording.keyboardHeight) >= 0.5 || language != recording.keyboardLanguage
    else { return }
    recording.keyboardHeight = height
    recording.keyboardLanguage = language
    var payload: [String: JSONValue] = [
      "visible": .bool(height > 0), "height": .number(r1(height)),
    ]
    if let language { payload["language"] = .string(language) }
    addPlugin("rrmobile/keyboard@1", .object(payload), to: recording)
  }
}

/// The language the keyboard types in, as iOS gives it (feature spec 017, rules 26 to 32).
enum KeyboardLanguage {
  /// What iOS calls the language of the view that has the focus. Main thread only.
  static func ofFocusedView() -> String? {
    for window in TreeReader.windows()?.all.reversed() ?? [] {
      if let view = focused(in: window) { return view.textInputMode?.primaryLanguage }
    }
    return nil
  }

  /// The language to record. The emoji page and dictation are names iOS gives in the place of a
  /// language: the one before them stays.
  static func next(after last: String?, mode: String?) -> String? {
    guard let mode else { return nil }
    if mode == "emoji" || mode == "dictation" { return last }
    return isLanguage(mode) ? mode : nil
  }

  /// Whether a text is a language tag, such as `ar`, `fr-FR` or `zh-Hans`.
  static func isLanguage(_ tag: String) -> Bool {
    let parts = tag.split(separator: "-", omittingEmptySubsequences: false)
    guard let first = parts.first, (2...3).contains(first.count),
      first.allSatisfy({ $0.isASCII && $0.isLetter })
    else { return false }
    return parts.dropFirst().allSatisfy {
      (1...8).contains($0.count) && $0.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber) }
    }
  }

  private static func focused(in view: UIView) -> UIView? {
    if view.isFirstResponder { return view }
    for child in view.subviews {
      if let found = focused(in: child) { return found }
    }
    return nil
  }
}
