import UIKit

// Views the rows of the Layout section share, and that the Lists and Progress sections use
// too: a flow layout written by hand, a dashed outline that shows where layout put a view, and
// a box that keeps one layout direction whatever the app's is.

/// Lays its subviews out in rows with frames, starting a new row when one is full: a layout of
/// the app's own, with no constraints between the subviews (row LAY-09).
///
/// It measures each subview with `systemLayoutSizeFitting(_:)` and sets its frame in
/// `layoutSubviews()`. Its height depends on its width, so it reports a new intrinsic height
/// each time a layout pass gives it a new width. Give it a width from outside, such as
/// `UKElementRow.add(_:fullWidth:)`.
final class UKLAYFlowView: UIView {
    var spacing: CGFloat {
        didSet { setNeedsLayout() }
    }

    private var height: CGFloat = 0

    init(_ views: [UIView], spacing: CGFloat = 8) {
        self.spacing = spacing
        super.init(frame: .zero)
        for view in views {
            view.translatesAutoresizingMaskIntoConstraints = true
            addSubview(view)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override var intrinsicContentSize: CGSize {
        CGSize(width: UIView.noIntrinsicMetric, height: height)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let frames = Self.frames(for: subviews.filter { !$0.isHidden }, width: bounds.width, spacing: spacing)
        let rightToLeft = effectiveUserInterfaceLayoutDirection == .rightToLeft
        for (view, frame) in frames {
            var placed = frame
            if rightToLeft { placed.origin.x = bounds.width - frame.maxX }
            view.frame = placed
        }
        let needed = frames.map(\.1.maxY).max() ?? 0
        if abs(needed - height) > 0.5 {
            height = needed
            invalidateIntrinsicContentSize()
        }
    }

    /// The frame of each view, from the leading edge, in rows no wider than `width`.
    static func frames(for views: [UIView], width: CGFloat, spacing: CGFloat) -> [(UIView, CGRect)] {
        guard width > 0 else { return [] }
        var result: [(UIView, CGRect)] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        for view in views {
            var size = view.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
            if size.width > width {
                size = view.systemLayoutSizeFitting(
                    CGSize(width: width, height: 0),
                    withHorizontalFittingPriority: .required,
                    verticalFittingPriority: .fittingSizeLevel
                )
            }
            if x > 0, x + size.width > width {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            result.append((view, CGRect(x: x, y: y, width: size.width, height: size.height)))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return result
    }
}

/// Draws a dashed line around a view's layout frame, so a sample can show where layout put a
/// view when that differs from where the view is drawn. The line is a `CAShapeLayer` above the
/// content.
final class UKLAYOutlined: UIView {
    private let dash = CAShapeLayer()

    init(_ content: UIView, insets: NSDirectionalEdgeInsets = .zero) {
        super.init(frame: .zero)
        addSubview(content)
        content.pin(to: self, insets: insets)
        dash.fillColor = nil
        dash.lineWidth = 1
        dash.lineDashPattern = [4, 3]
        dash.zPosition = 10
        layer.addSublayer(dash)
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: UKLAYOutlined, _: UITraitCollection) in
            view.setNeedsLayout()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        dash.frame = bounds
        dash.path = UIBezierPath(rect: bounds.insetBy(dx: 0.5, dy: 0.5)).cgPath
        dash.strokeColor = UKTheme.outline.resolvedColor(with: traitCollection).cgColor
    }
}

/// A box that keeps one layout direction, whatever the app's is: a sample that shows a row
/// forced left to right, right to left or in the playback direction.
///
/// The app turns right-to-left layout on and off by setting `semanticContentAttribute` on every
/// view in the window. The box gives its own attribute back to itself and to every view inside
/// it each time it lays out, so the sample keeps its direction through those changes.
final class UKLAYDirectionBox: UIView {
    private let fixed: UISemanticContentAttribute

    init(_ content: UIView, direction: UISemanticContentAttribute) {
        fixed = direction
        super.init(frame: .zero)
        super.semanticContentAttribute = direction
        addSubview(content)
        content.pin(to: self)
        applyToContent()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override var semanticContentAttribute: UISemanticContentAttribute {
        get { fixed }
        set {
            super.semanticContentAttribute = fixed
            setNeedsLayout()
        }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        applyToContent()
    }

    override func layoutSubviews() {
        applyToContent()
        super.layoutSubviews()
    }

    private func applyToContent() {
        func apply(_ view: UIView) {
            if view is UKLAYDirectionBox { return }
            if view.semanticContentAttribute != fixed {
                view.semanticContentAttribute = fixed
                view.setNeedsLayout()
            }
            view.subviews.forEach(apply)
        }
        subviews.forEach(apply)
    }
}

/// A line of text and a control on its trailing side, such as a switch. The control keeps its
/// size; the text wraps in the width that is left.
final class UKLAYControlRow: UIStackView {
    init(_ text: String, style: AppTextStyle = .bodyMedium, control: UIView) {
        super.init(frame: .zero)
        axis = .horizontal
        spacing = 12
        alignment = .center
        let label = UKLabel(text, style: style, color: UKTheme.onSurface)
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        control.setContentCompressionResistancePriority(.required, for: .horizontal)
        control.setContentHuggingPriority(.required, for: .horizontal)
        addArrangedSubview(label)
        addArrangedSubview(control)
    }

    @available(*, unavailable)
    required init(coder: NSCoder) { fatalError("Not used from a storyboard") }
}
