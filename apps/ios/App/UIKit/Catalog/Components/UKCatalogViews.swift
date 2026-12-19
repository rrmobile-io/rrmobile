import UIKit

/// One catalog row: its ID, a title, an optional note, and the samples. The ID, such as TXT-01,
/// is the row's accessibility identifier.
///
/// Samples go in `content`, a column that keeps each sample's own width and puts it at the
/// leading edge. `add(_:fullWidth:)` stretches a sample to the row's width instead.
final class UKElementRow: UIView {
    let id: String
    let content = UIStackView([], spacing: 4, alignment: .leading)

    init(id: String, title: String, note: String? = nil) {
        self.id = id
        super.init(frame: .zero)
        accessibilityIdentifier = id

        let chip = UKCodeChip(id)
        chip.setContentHuggingPriority(.required, for: .horizontal)
        chip.setContentCompressionResistancePriority(.required, for: .horizontal)
        let titleLabel = UKLabel(title, style: .titleMedium)
        let header = UIStackView([chip, titleLabel], axis: .horizontal, spacing: 12, alignment: .firstBaseline)
        let column = UIStackView([header], spacing: 0, alignment: .fill)
        if let note {
            let noteLabel = UKLabel(note, style: .bodySmall, color: UKTheme.onSurfaceVariant)
            column.addArrangedSubview(noteLabel)
            column.setCustomSpacing(4, after: header)
        }
        column.setCustomSpacing(12, after: column.arrangedSubviews.last!)
        column.addArrangedSubview(content)
        addSubview(column)
        column.pin(to: self, insets: NSDirectionalEdgeInsets(top: 16, leading: 0, bottom: 16, trailing: 0))

        let divider = UIView()
        divider.backgroundColor = .separator
        divider.translatesAutoresizingMaskIntoConstraints = false
        addSubview(divider)
        NSLayoutConstraint.activate([
            divider.leadingAnchor.constraint(equalTo: leadingAnchor),
            divider.trailingAnchor.constraint(equalTo: trailingAnchor),
            divider.bottomAnchor.constraint(equalTo: bottomAnchor),
            divider.heightAnchor.constraint(equalToConstant: 1 / UIScreen.main.scale),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    /// Adds a sample under the ones before it. A full-width sample takes the row's width.
    @discardableResult
    func add(_ view: UIView, fullWidth: Bool = false) -> Self {
        content.addArrangedSubview(view)
        if fullWidth {
            view.widthAnchor.constraint(equalTo: content.widthAnchor).isActive = true
        }
        return self
    }

    /// Adds a quiet caption that says which variant the next sample shows.
    @discardableResult
    func caption(_ text: String) -> Self {
        add(UKCaption(text), fullWidth: true)
    }
}

/// The small label that shows a section code or an element ID.
final class UKCodeChip: UIView {
    init(_ code: String) {
        super.init(frame: .zero)
        backgroundColor = UKTheme.primary
        layer.cornerRadius = Radius.extraSmall
        layer.cornerCurve = .continuous
        let label = UILabel()
        label.text = code
        label.font = UIFontMetrics(forTextStyle: .caption2).scaledFont(
            for: .monospacedSystemFont(ofSize: UIFont.preferredFont(forTextStyle: .caption2, compatibleWith: UITraitCollection(preferredContentSizeCategory: .large)).pointSize, weight: .medium)
        )
        label.adjustsFontForContentSizeCategory = true
        label.textColor = UKTheme.onPrimary
        // The chip is as wide as its code, whatever the stack around it offers.
        label.setContentHuggingPriority(.required, for: .horizontal)
        label.setContentCompressionResistancePriority(.required, for: .horizontal)
        addSubview(label)
        label.pin(to: self, insets: NSDirectionalEdgeInsets(top: 3, leading: 8, bottom: 3, trailing: 8))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override var forFirstBaselineLayout: UIView { subviews.first ?? self }
    override var forLastBaselineLayout: UIView { subviews.first ?? self }
}

/// A quiet caption above a sample, saying which variant it shows.
final class UKCaption: UIView {
    init(_ text: String) {
        super.init(frame: .zero)
        let label = UKLabel(text, style: .labelSmall, color: UKTheme.onSurfaceVariant)
        addSubview(label)
        label.pin(to: self, insets: NSDirectionalEdgeInsets(top: 8, leading: 0, bottom: 2, trailing: 0))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// A line under a sample that reports what the sample did: a value, a count, the last action.
final class UKReadout: UILabel {
    init(_ text: String = "") {
        super.init(frame: .zero)
        self.text = text
        font = UIFontMetrics(forTextStyle: .footnote).scaledFont(for: .monospacedSystemFont(ofSize: 13, weight: .regular))
        adjustsFontForContentSizeCategory = true
        textColor = UKTheme.onSurfaceVariant
        numberOfLines = 0
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// Stands in for a sample that needs a newer iOS than the one the app runs on.
final class UKNeedsNewerSystem: UIView {
    init(version: String) {
        super.init(frame: .zero)
        let icon = UIImageView(image: UIImage(systemName: "exclamationmark.triangle"))
        icon.tintColor = UKTheme.onSurfaceVariant
        icon.setContentHuggingPriority(.required, for: .horizontal)
        let label = UKLabel("Needs iOS \(version) or newer. This phone runs iOS \(UIDevice.current.systemVersion).", style: .bodySmall, color: UKTheme.onSurfaceVariant)
        let row = UIStackView([icon, label], axis: .horizontal, spacing: 6, alignment: .firstBaseline)
        addSubview(row)
        row.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// The row that opens a screen of its own: one of the section's `demos`, by its ID.
final class UKDemoLink: UKPressableControl {
    private let demoID: String

    init(_ title: String, id: String) {
        demoID = id
        super.init(frame: .zero)
        accessibilityIdentifier = id
        isAccessibilityElement = true
        accessibilityLabel = title
        accessibilityTraits = .button
        backgroundColor = UKTheme.surfaceContainer
        layer.cornerRadius = Radius.small
        layer.cornerCurve = .continuous
        let label = UKLabel(title, style: .bodyLarge)
        let chevron = UIImageView(image: UIImage(systemName: "chevron.forward", withConfiguration: UIImage.SymbolConfiguration(textStyle: .footnote).applying(UIImage.SymbolConfiguration(weight: .semibold))))
        chevron.tintColor = UKTheme.onSurfaceVariant
        chevron.setContentHuggingPriority(.required, for: .horizontal)
        let row = UIStackView([label, chevron], axis: .horizontal, spacing: 8, alignment: .center)
        row.isUserInteractionEnabled = false
        addSubview(row)
        row.pin(to: self, insets: NSDirectionalEdgeInsets(top: 14, leading: 16, bottom: 14, trailing: 16))
        addAction(UIAction { [weak self] _ in self?.open() }, for: .primaryActionTriggered)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func open() {
        var responder: UIResponder? = self
        while let next = responder?.next {
            if let controller = next as? UIViewController, let navigation = controller.navigationController {
                navigation.pushViewController(UKCatalogDemos.controller(for: demoID), animated: true)
                return
            }
            responder = next
        }
    }
}

/// A button that presents a screen over the whole window: a row that needs the whole window,
/// such as a tab bar or a split view. The screen closes itself with `UKCloseButton`.
final class UKCoverButton: UIButton {
    init(_ title: String, id: String, make: @escaping () -> UIViewController) {
        super.init(frame: .zero)
        var configuration = UIButton.Configuration.bordered()
        configuration.title = title
        self.configuration = configuration
        accessibilityIdentifier = id
        addAction(UIAction { [weak self] _ in
            guard let self, let presenter = self.window?.rootViewController else { return }
            let cover = make()
            cover.modalPresentationStyle = .fullScreen
            var top = presenter
            while let presented = top.presentedViewController { top = presented }
            top.present(cover, animated: true)
        }, for: .primaryActionTriggered)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// The close button of a screen a `UKCoverButton` presented, for its navigation bar.
enum UKCloseButton {
    static func item(for controller: UIViewController) -> UIBarButtonItem {
        let item = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [weak controller] _ in
            var root = controller
            while let parent = root?.parent { root = parent }
            (root?.presentingViewController ?? root)?.dismiss(animated: true)
        })
        item.accessibilityIdentifier = "COVER-close"
        return item
    }
}

/// A table or a collection inside a catalog row. It takes the height of its content and does not
/// scroll; the page scrolls instead.
final class UKEmbedded: UIView {
    let scrollView: UIScrollView
    private var height: NSLayoutConstraint!
    private var observation: NSKeyValueObservation?

    init(_ scrollView: UIScrollView, minimumHeight: CGFloat = 44) {
        self.scrollView = scrollView
        super.init(frame: .zero)
        backgroundColor = UKTheme.surfaceContainerLow
        layer.cornerRadius = Radius.medium
        layer.cornerCurve = .continuous
        clipsToBounds = true
        scrollView.isScrollEnabled = false
        scrollView.backgroundColor = .clear
        addSubview(scrollView)
        scrollView.pin(to: self)
        height = heightAnchor.constraint(equalToConstant: minimumHeight)
        height.priority = .defaultHigh
        height.isActive = true
        observation = scrollView.observe(\.contentSize, options: [.new]) { [weak self] scrollView, _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                let new = max(minimumHeight, scrollView.contentSize.height + scrollView.adjustedContentInset.top + scrollView.adjustedContentInset.bottom)
                if abs(self.height.constant - new) > 0.5 { self.height.constant = new }
            }
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// A scroll view of a fixed height inside a catalog row, which keeps its own scrolling.
/// Drag inside the box to scroll it, and outside it to scroll the page.
final class UKScrollBox: UIView {
    let scrollView: UIScrollView

    init(_ scrollView: UIScrollView = UIScrollView(), height: CGFloat) {
        self.scrollView = scrollView
        super.init(frame: .zero)
        backgroundColor = UKTheme.surfaceContainerLow
        layer.cornerRadius = Radius.medium
        layer.cornerCurve = .continuous
        clipsToBounds = true
        addSubview(scrollView)
        scrollView.pin(to: self)
        heightAnchor.constraint(equalToConstant: height).isActive = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// A colored box with a short label: the thing the layout and scrolling samples move around.
final class UKBlock: UIView {
    enum Tone {
        case plain, accent, strong
    }

    let label: UKLabel

    init(_ text: String, tone: Tone = .plain) {
        let foreground: UIColor
        switch tone {
        case .plain: foreground = UKTheme.onSurface
        case .accent: foreground = UKTheme.onAccentContainer
        case .strong: foreground = UKTheme.onPrimary
        }
        label = UKLabel(text, style: .labelMedium, color: foreground, lines: 1)
        super.init(frame: .zero)
        switch tone {
        case .plain: backgroundColor = UKTheme.surfaceContainerHighest
        case .accent: backgroundColor = UKTheme.accentContainer
        case .strong: backgroundColor = UKTheme.primary
        }
        layer.cornerRadius = Radius.extraSmall
        layer.cornerCurve = .continuous
        addSubview(label)
        label.pin(to: self, insets: NSDirectionalEdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// Puts a sample on a quiet full-width band, so the space it leaves empty can be seen.
/// Add it to a row with `fullWidth: true`.
final class UKStage: UIView {
    init(_ content: UIView, alignment: UIStackView.Alignment = .leading) {
        super.init(frame: .zero)
        backgroundColor = UKTheme.surfaceContainerLow
        layer.cornerRadius = Radius.small
        layer.cornerCurve = .continuous
        let holder = UIStackView([content], spacing: 0, alignment: alignment)
        addSubview(holder)
        holder.pin(to: self, insets: NSDirectionalEdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// A button of the catalog in one of UIKit's styles, with an action: the commonest sample.
func ukButton(_ title: String, style: UIButton.Configuration = .bordered(), id: String? = nil, action: @escaping () -> Void) -> UIButton {
    var configuration = style
    configuration.title = title
    let button = UIButton(configuration: configuration, primaryAction: UIAction { _ in action() })
    button.accessibilityIdentifier = id
    return button
}
