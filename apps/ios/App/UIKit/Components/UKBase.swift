import UIKit

/// The base of every screen of the UIKit side: the app's background, the settings button in the
/// navigation bar, and the screen's name for the recorder.
class UKController: UIViewController {
    /// The screen's name for the recorder, such as "uikit/catalog/TXT". Set before the screen shows.
    var screenName: String?
    /// False for a screen that has no settings button, such as the settings themselves.
    var showsSettingsButton = true

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UKTheme.background
        if showsSettingsButton {
            navigationItem.rightBarButtonItem = UKSettingsButton.item(for: self)
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // The screen is named as it starts to come in, so the recording never shows it under its
        // class name while it moves.
        if let screenName { Recording.setScreenName(screenName) }
        // A screen that was covered when right-to-left layout changed takes the new direction now.
        let attribute: UISemanticContentAttribute = UKEnvironment.shared.isRightToLeft ? .forceRightToLeft : .unspecified
        func update(_ view: UIView) {
            if view.semanticContentAttribute == .unspecified || view.semanticContentAttribute == .forceRightToLeft,
               view.semanticContentAttribute != attribute {
                view.semanticContentAttribute = attribute
                view.setNeedsLayout()
            }
            view.subviews.forEach(update)
        }
        update(view)
        if let bar = navigationController?.navigationBar { update(bar) }
    }

    /// Named again once the screen is in, for a swipe back that was given up: this screen stays,
    /// and the other one was named on the way.
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if let screenName { Recording.setScreenName(screenName) }
    }
}

/// The button every screen has in its navigation bar: the settings and SDK panel is one tap away.
enum UKSettingsButton {
    static func item(for controller: UIViewController) -> UIBarButtonItem {
        let item = UIBarButtonItem(
            image: UIImage(systemName: "slider.horizontal.3"),
            primaryAction: UIAction { [weak controller] _ in
                guard let controller else { return }
                UKRouter.shared.presentSettings(from: controller)
            }
        )
        item.accessibilityLabel = "Settings and SDK panel"
        item.accessibilityIdentifier = "APP-settings"
        // A catalog page tints its samples blue; the settings button keeps the app's ink.
        item.tintColor = UKTheme.primary
        return item
    }
}

/// A label in one of the app's text styles (`AppTextStyle`). It grows with the text size,
/// wraps by default, and spaces its letters as the style asks.
class UKLabel: UILabel {
    var style: AppTextStyle {
        didSet { restyle() }
    }

    init(_ text: String? = nil, style: AppTextStyle = .bodyMedium, color: UIColor = UKTheme.onSurface, lines: Int = 0) {
        self.style = style
        super.init(frame: .zero)
        textColor = color
        numberOfLines = lines
        adjustsFontForContentSizeCategory = true
        restyle()
        self.text = text
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    /// Extra space between letters, in points, on top of the style's own. Most styles have none.
    var extraTracking: CGFloat = 0 {
        didSet { applyTracking() }
    }

    override var text: String? {
        didSet { applyTracking() }
    }

    private func restyle() {
        font = style.uiFont
        applyTracking()
    }

    private func applyTracking() {
        let kern = style.tracking + extraTracking
        guard kern != 0, let text = super.text, !text.isEmpty else { return }
        // No font in the attributes: the label's own font applies, and grows with the text size.
        super.attributedText = NSAttributedString(string: text, attributes: [.kern: kern])
    }
}

/// A control that shrinks a little while it is held down, as the home cards and product cards do.
/// A tap sends the primary action, as a button's does: a plain UIControl does not send it.
class UKPressableControl: UIControl {
    override init(frame: CGRect) {
        super.init(frame: frame)
        addAction(UIAction { [weak self] _ in self?.sendActions(for: .primaryActionTriggered) }, for: .touchUpInside)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override var isHighlighted: Bool {
        didSet {
            UIView.animate(withDuration: 0.15, delay: 0, options: [.beginFromCurrentState, .allowUserInteraction]) {
                self.transform = self.isHighlighted ? CGAffineTransform(scaleX: 0.98, y: 0.98) : .identity
                self.alpha = self.isHighlighted ? 0.92 : 1
            }
        }
    }
}

/// Puts space around a view.
final class UKPaddingView: UIView {
    let content: UIView

    init(_ content: UIView, insets: NSDirectionalEdgeInsets) {
        self.content = content
        super.init(frame: .zero)
        content.translatesAutoresizingMaskIntoConstraints = false
        addSubview(content)
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: topAnchor, constant: insets.top),
            content.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -insets.bottom),
            content.leadingAnchor.constraint(equalTo: leadingAnchor, constant: insets.leading),
            content.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -insets.trailing),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

extension UIView {
    /// Pins the view's four edges to another view's, with an inset. Turns off the autoresizing mask.
    func pin(to other: UIView, insets: NSDirectionalEdgeInsets = .zero) {
        translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            topAnchor.constraint(equalTo: other.topAnchor, constant: insets.top),
            bottomAnchor.constraint(equalTo: other.bottomAnchor, constant: -insets.bottom),
            leadingAnchor.constraint(equalTo: other.leadingAnchor, constant: insets.leading),
            trailingAnchor.constraint(equalTo: other.trailingAnchor, constant: -insets.trailing),
        ])
    }

    /// Pins the view's four edges to a layout guide, such as a scroll view's content layout guide.
    func pin(to guide: UILayoutGuide, insets: NSDirectionalEdgeInsets = .zero) {
        translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            topAnchor.constraint(equalTo: guide.topAnchor, constant: insets.top),
            bottomAnchor.constraint(equalTo: guide.bottomAnchor, constant: -insets.bottom),
            leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: insets.leading),
            trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -insets.trailing),
        ])
    }
}

extension UIStackView {
    /// A stack with its subviews, axis, spacing and alignment in one call.
    convenience init(
        _ views: [UIView],
        axis: NSLayoutConstraint.Axis = .vertical,
        spacing: CGFloat = 0,
        alignment: UIStackView.Alignment = .fill,
        distribution: UIStackView.Distribution = .fill
    ) {
        self.init(arrangedSubviews: views)
        self.axis = axis
        self.spacing = spacing
        self.alignment = alignment
        self.distribution = distribution
    }
}
