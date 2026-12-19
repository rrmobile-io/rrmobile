import Kingfisher
import UIKit

// Small views and helpers that the sections Navigation and bars, Overlays, Theme and conditions
// and SDK controls share. They are candidates for the shared catalog components.

/// Lays its subviews out from the leading edge, in lines, and starts a new line when the next
/// one does not fit: the UIKit counterpart of the SwiftUI catalog's `FlowLayout`. Add it to a
/// row with `fullWidth: true`. A subview wider than the row is given the row's width.
final class UKOVLFlowRow: UIView {
    private let spacing: CGFloat
    private var lastWidth: CGFloat = 0

    init(_ views: [UIView], spacing: CGFloat = 8) {
        self.spacing = spacing
        super.init(frame: .zero)
        views.forEach(addSubview)
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (self: Self, _: UITraitCollection) in
            self.invalidateIntrinsicContentSize()
            self.setNeedsLayout()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func add(_ view: UIView) {
        addSubview(view)
        invalidateIntrinsicContentSize()
        setNeedsLayout()
    }

    override var intrinsicContentSize: CGSize {
        CGSize(width: UIView.noIntrinsicMetric, height: arrange(width: bounds.width, apply: false))
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        _ = arrange(width: bounds.width, apply: true)
        if bounds.width != lastWidth {
            lastWidth = bounds.width
            invalidateIntrinsicContentSize()
        }
    }

    /// Places the visible subviews in lines and returns the height they take.
    private func arrange(width: CGFloat, apply: Bool) -> CGFloat {
        guard width > 0 else { return 0 }
        let rightToLeft = effectiveUserInterfaceLayoutDirection == .rightToLeft
        var x: CGFloat = 0
        var y: CGFloat = 0
        var lineHeight: CGFloat = 0
        for view in subviews where !view.isHidden {
            var size = view.systemLayoutSizeFitting(
                CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
                withHorizontalFittingPriority: .fittingSizeLevel,
                verticalFittingPriority: .fittingSizeLevel
            )
            if size.width > width {
                if let button = view as? UIButton {
                    // A button's own size does not wrap its title; sizeThatFits does.
                    size.height = button.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude)).height
                } else {
                    size = view.systemLayoutSizeFitting(
                        CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
                        withHorizontalFittingPriority: .required,
                        verticalFittingPriority: .fittingSizeLevel
                    )
                }
                size.width = width
            }
            if x > 0, x + size.width > width {
                x = 0
                y += lineHeight + spacing
                lineHeight = 0
            }
            if apply {
                view.translatesAutoresizingMaskIntoConstraints = true
                let originX = rightToLeft ? width - x - size.width : x
                view.frame = CGRect(x: originX, y: y, width: size.width, height: size.height)
            }
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
        return y + lineHeight
    }
}

/// A quiet rounded box with padding around its content, as the SwiftUI rows draw with
/// `.padding(12).background(Theme.surfaceContainerLow, in: RoundedRectangle(...))`.
final class UKOVLBox: UIView {
    init(_ content: UIView, padding: CGFloat = 12, color: UIColor = UKTheme.surfaceContainerLow, radius: CGFloat = Radius.small) {
        super.init(frame: .zero)
        backgroundColor = color
        layer.cornerRadius = radius
        layer.cornerCurve = .continuous
        addSubview(content)
        content.pin(to: self, insets: NSDirectionalEdgeInsets(top: padding, leading: padding, bottom: padding, trailing: padding))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// A network picture of the demo shop, loaded with Kingfisher, on the shop's quiet background.
/// It tells the recorder the address it was loaded from; the recorder reads no pixels.
final class UKOVLRemoteImageView: UIImageView {
    init(_ url: URL, contentMode: UIView.ContentMode = .scaleAspectFill) {
        super.init(frame: .zero)
        self.contentMode = contentMode
        backgroundColor = UKTheme.surfaceContainerHigh
        clipsToBounds = true
        kf.setImage(with: url, options: [.transition(.fade(0.2))])
        recordingImageURL(url)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

extension UIViewController {
    /// What a sheet, cover, popover or alert that a catalog row presents needs: the catalog's
    /// blue tint. The window gives it the theme, the text size and the layout direction, but
    /// its tint is the app's ink, which the system draws white on in the dark theme.
    @discardableResult
    func ukOVLPresentedInCatalog() -> Self {
        view.tintColor = .systemBlue
        return self
    }

    /// Presents a controller over the top of whatever this screen shows, with the catalog's tint.
    func ukOVLPresent(_ controller: UIViewController, animated: Bool = true, completion: (() -> Void)? = nil) {
        controller.ukOVLPresentedInCatalog()
        var top: UIViewController = self
        while let presented = top.presentedViewController, !presented.isBeingDismissed { top = presented }
        top.present(controller, animated: animated, completion: completion)
    }
}

extension UIView {
    /// The view controller this view belongs to, found through the responder chain.
    var ukOVLController: UIViewController? {
        var responder: UIResponder? = next
        while let current = responder {
            if let controller = current as? UIViewController { return controller }
            responder = current.next
        }
        return nil
    }
}

/// A switch with a title before it, as a SwiftUI `Toggle` draws it.
final class UKOVLToggleRow: UIView {
    let toggle = UISwitch()
    let label: UKLabel

    init(_ title: String, isOn: Bool, id: String? = nil, changed: @escaping (Bool) -> Void) {
        label = UKLabel(title, style: .bodyLarge)
        super.init(frame: .zero)
        toggle.isOn = isOn
        toggle.accessibilityIdentifier = id
        toggle.setContentHuggingPriority(.required, for: .horizontal)
        toggle.setContentCompressionResistancePriority(.required, for: .horizontal)
        toggle.addAction(UIAction { [weak toggle] _ in changed(toggle?.isOn ?? false) }, for: .valueChanged)
        let row = UIStackView([label, toggle], axis: .horizontal, spacing: 12, alignment: .center)
        addSubview(row)
        row.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

extension UIStackView {
    /// Lays the stack out as a column at the accessibility text sizes, where a title and a
    /// control side by side leave no room for either, as a table cell does. Returns the stack.
    @discardableResult
    func ukOVLStacksAtAccessibilitySizes() -> Self {
        let rowAlignment = alignment
        let rowSpacing = spacing
        let arrange = { (stack: UIStackView) in
            let large = stack.traitCollection.preferredContentSizeCategory.isAccessibilityCategory
            stack.axis = large ? .vertical : .horizontal
            stack.alignment = large ? .leading : rowAlignment
            stack.spacing = large ? 4 : rowSpacing
        }
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (stack: UIStackView, _: UITraitCollection) in
            arrange(stack)
        }
        arrange(self)
        return self
    }
}
