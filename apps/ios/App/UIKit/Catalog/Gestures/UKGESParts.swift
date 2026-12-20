import UIKit

/// A filled box with an outline that takes gestures of its own. The whole box counts, not only
/// what is drawn in it. It mirrors `GesturePad` of the SwiftUI side.
///
/// A box that takes drags keeps the page still: a drag that starts in it belongs to the sample,
/// not to the page. UIKit asks the view a touch landed on before a gesture of a view around it
/// begins, and the box says no to the page's scrolling. The samples in such a box take no
/// touches themselves, so the touch lands on the box.
class UKGESPad: UIView {
    let takesDrags: Bool

    init(height: CGFloat = 96, takesDrags: Bool = false) {
        self.takesDrags = takesDrags
        super.init(frame: .zero)
        backgroundColor = UKTheme.surfaceContainerHigh
        layer.cornerRadius = Radius.small
        layer.cornerCurve = .continuous
        clipsToBounds = true
        gfxBorder(UKTheme.outlineVariant, width: 1)
        translatesAutoresizingMaskIntoConstraints = false
        // The box grows past its height only when the words in it need more room, at a large text size.
        let fixed = heightAnchor.constraint(equalToConstant: height)
        fixed.priority = .defaultHigh
        fixed.isActive = true
        heightAnchor.constraint(greaterThanOrEqualToConstant: height).isActive = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        if takesDrags, UKGESDelegate.isPageScroll(gestureRecognizer, outside: self) {
            return false
        }
        return super.gestureRecognizerShouldBegin(gestureRecognizer)
    }

    /// Puts words in the middle of the box. They take no touches.
    @discardableResult
    func label(_ text: String) -> UKLabel {
        let label = UKLabel(text, style: .labelMedium, color: UKTheme.onSurfaceVariant)
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: centerXAnchor),
            label.centerYAnchor.constraint(equalTo: centerYAnchor),
            label.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 12),
            label.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -12),
            label.topAnchor.constraint(greaterThanOrEqualTo: topAnchor, constant: 8),
            label.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor, constant: -8),
        ])
        return label
    }
}

/// The delegate of the recognizers of these rows. It makes the page's scrolling wait for a
/// recognizer that claims drags, and answers the other questions UIKit asks with closures.
final class UKGESDelegate: NSObject, UIGestureRecognizerDelegate {
    /// Whether the page's scrolling waits for the recognizer to fail.
    var claimsDrags = true
    /// Whether the recognizer may run together with any other.
    var simultaneous: (UIGestureRecognizer, UIGestureRecognizer) -> Bool = { _, _ in false }
    /// Whether the recognizer must wait for another one to fail.
    var waitsFor: (UIGestureRecognizer, UIGestureRecognizer) -> Bool = { _, _ in false }
    /// Whether the recognizer may begin, such as only when the touch starts on the sample.
    var shouldBegin: (UIGestureRecognizer) -> Bool = { _ in true }

    /// True for the pan of a scroll view that `view` is inside, such as the page's.
    static func isPageScroll(_ recognizer: UIGestureRecognizer, outside view: UIView) -> Bool {
        guard let scrollView = recognizer.view as? UIScrollView else { return false }
        return recognizer === scrollView.panGestureRecognizer && view.isDescendant(of: scrollView)
    }

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        shouldBegin(gestureRecognizer)
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
        guard claimsDrags, let view = gestureRecognizer.view else { return false }
        return Self.isPageScroll(other, outside: view)
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRequireFailureOf other: UIGestureRecognizer) -> Bool {
        waitsFor(gestureRecognizer, other)
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        simultaneous(gestureRecognizer, other)
    }
}

extension UIGestureRecognizer {
    /// Gives the recognizer a delegate, kept for as long as the recognizer is.
    func gesHold(_ delegate: UKGESDelegate) {
        self.delegate = delegate
        // A recognizer does not keep its delegate.
        objc_setAssociatedObject(self, &UKGESDelegate.holdKey, delegate, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }
}

extension UKGESDelegate {
    /// The key under which a recognizer keeps its delegate: the address of this value.
    fileprivate static var holdKey: UInt8 = 0
}

/// The target of a recognizer's action: a closure, kept for as long as the recognizer is. The
/// closure is given the recognizer, so it needs to hold neither the recognizer nor its view.
final class UKGESHandler: NSObject {
    private let handle: (UIGestureRecognizer) -> Void
    fileprivate static var key: UInt8 = 0

    private init(_ handle: @escaping (UIGestureRecognizer) -> Void) {
        self.handle = handle
    }

    @objc private func fire(_ recognizer: UIGestureRecognizer) {
        handle(recognizer)
    }

    /// Adds `handle` as the recognizer's action, and returns the recognizer.
    @discardableResult
    static func on<Recognizer: UIGestureRecognizer>(_ recognizer: Recognizer, _ handle: @escaping (Recognizer) -> Void) -> Recognizer {
        let handler = UKGESHandler { recognizer in
            if let recognizer = recognizer as? Recognizer { handle(recognizer) }
        }
        recognizer.addTarget(handler, action: #selector(fire(_:)))
        objc_setAssociatedObject(recognizer, &key, handler, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        return recognizer
    }
}
