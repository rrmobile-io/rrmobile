import UIKit

/// A short message at the bottom of a screen, with at most one action such as Undo. UIKit has no
/// snackbar, so the shop draws its own (catalog row OVL-10), as the SwiftUI shop does.
///
/// A screen keeps one host and puts it just above whatever sits at its bottom, such as a bar
/// with a button. A new message replaces the one showing, and each goes when its time is up or
/// its action is tapped.
final class UKShopSnackbar: UIView {
    private let card = UIView()
    private let message = UKLabel(style: .bodyMedium, color: UKTheme.inverseOnSurface)
    private let action = UIButton(type: .system)
    private var notice: ShopNotice?
    private var hideTask: Task<Void, Never>?

    init() {
        super.init(frame: .zero)
        isHidden = true
        card.backgroundColor = UKTheme.inverseSurface
        UKShopStyle.round(card, Radius.small)
        card.layer.shadowOffset = CGSize(width: 0, height: 4)
        card.layer.shadowRadius = 8
        card.layer.shadowOpacity = 0.2
        card.accessibilityIdentifier = "SHOP-snackbar"

        var configuration = UIButton.Configuration.plain()
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 4, leading: 4, bottom: 4, trailing: 4)
        let font = UKShopStyle.font(.labelLarge, for: traitCollection)
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
            var attributes = attributes
            attributes.font = font
            attributes.foregroundColor = UKTheme.accentOnInverse
            return attributes
        }
        action.configuration = configuration
        action.accessibilityIdentifier = "SHOP-snackbar-action"
        action.setContentHuggingPriority(.required, for: .horizontal)
        action.setContentCompressionResistancePriority(.required, for: .horizontal)
        action.addAction(UIAction { [weak self] _ in
            self?.notice?.action?()
            self?.hide()
        }, for: .primaryActionTriggered)

        let row = UIStackView([message, action], axis: .horizontal, spacing: 12, alignment: .center)
        card.addSubview(row)
        row.pin(to: card, insets: NSDirectionalEdgeInsets(top: 14, leading: 16, bottom: 14, trailing: 16))
        addSubview(card)
        card.pin(to: self, insets: NSDirectionalEdgeInsets(top: 0, leading: 16, bottom: 12, trailing: 16))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    /// Puts the snackbar in `view`, with its bottom on `bottom`: the top of a bar, or the bottom
    /// of the safe area.
    func attach(to view: UIView, above bottom: NSLayoutYAxisAnchor) {
        translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(self)
        NSLayoutConstraint.activate([
            leadingAnchor.constraint(equalTo: view.leadingAnchor),
            trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
        move(above: bottom)
    }

    /// Puts the snackbar's bottom on another line, as when the bar below it goes away.
    func move(above bottom: NSLayoutYAxisAnchor) {
        bottomConstraint?.isActive = false
        bottomConstraint = bottomAnchor.constraint(equalTo: bottom)
        bottomConstraint?.isActive = true
    }

    private var bottomConstraint: NSLayoutConstraint?

    /// Shows `notice` until its time is up.
    func show(_ notice: ShopNotice) {
        self.notice = notice
        message.text = notice.message
        if let title = notice.actionTitle {
            action.configuration?.title = title
            action.isHidden = false
        } else {
            action.isHidden = true
        }
        superview?.bringSubviewToFront(self)
        if isHidden {
            isHidden = false
            transform = CGAffineTransform(translationX: 0, y: 40)
            alpha = 0
            UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.85, initialSpringVelocity: 0) {
                self.transform = .identity
                self.alpha = 1
            }
        }
        UIAccessibility.post(notification: .announcement, argument: notice.message)
        hideTask?.cancel()
        let id = notice.id
        let seconds = notice.seconds
        hideTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled, self?.notice?.id == id else { return }
            self?.hide()
        }
    }

    func hide() {
        hideTask?.cancel()
        notice = nil
        guard !isHidden else { return }
        UIView.animate(withDuration: 0.25, animations: {
            self.transform = CGAffineTransform(translationX: 0, y: 40)
            self.alpha = 0
        }, completion: { _ in
            if self.notice == nil { self.isHidden = true }
        })
    }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        // Only the card takes touches; the margins around it let them through.
        card.frame.contains(point)
    }
}
