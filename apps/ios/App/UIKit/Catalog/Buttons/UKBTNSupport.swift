import UIKit

// What the rows of the Buttons section share: a layout that wraps buttons onto new lines, a
// count that a button's action can change, and a dashed outline that follows the theme.

/// Views laid out in lines, from the leading edge, wrapping onto a new line when the next one
/// does not fit: as SwiftUI's flow layout of the SwiftUI catalog does. Add it to a row with
/// `fullWidth: true`; its height follows its lines.
final class UKBTNFlow: UIView {
    private let spacing: CGFloat
    private var height: CGFloat = 0

    init(_ views: [UIView], spacing: CGFloat = 8) {
        self.spacing = spacing
        super.init(frame: .zero)
        views.forEach(addSubview)
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (view: UKBTNFlow, _: UITraitCollection) in
            view.setNeedsLayout()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override var intrinsicContentSize: CGSize {
        CGSize(width: UIView.noIntrinsicMetric, height: height)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let width = bounds.width
        guard width > 0 else { return }
        var x: CGFloat = 0
        var y: CGFloat = 0
        var lineHeight: CGFloat = 0
        var frames: [CGRect] = []
        for view in subviews {
            var size = view.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
            size.width = min(ceil(size.width), width)
            size.height = ceil(size.height)
            if x > 0, x + size.width > width {
                x = 0
                y += lineHeight + spacing
                lineHeight = 0
            }
            frames.append(CGRect(origin: CGPoint(x: x, y: y), size: size))
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
        let rightToLeft = effectiveUserInterfaceLayoutDirection == .rightToLeft
        for (view, frame) in zip(subviews, frames) {
            view.frame = rightToLeft ? CGRect(x: width - frame.maxX, y: frame.minY, width: frame.width, height: frame.height) : frame
        }
        let total = frames.isEmpty ? 0 : y + lineHeight
        if abs(total - height) > 0.5 {
            height = total
            invalidateIntrinsicContentSize()
        }
    }
}

/// A count that an action's closure can change: a closure cannot change a variable it captured.
final class UKBTNCount {
    var value = 0
}

enum UKBTNStyles {
    /// A button in a configuration with a title, an identifier and an action.
    static func button(_ title: String?, _ configuration: UIButton.Configuration, symbol: String? = nil, id: String? = nil, action: @escaping () -> Void) -> UIButton {
        var configuration = configuration
        configuration.title = title
        if let symbol { configuration.image = UIImage(systemName: symbol) }
        let button = UIButton(configuration: configuration, primaryAction: UIAction { _ in action() })
        button.accessibilityIdentifier = id
        return button
    }

    /// A label in a system text style that grows with the text size, for a sample's name.
    static func name(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        return label
    }
}
