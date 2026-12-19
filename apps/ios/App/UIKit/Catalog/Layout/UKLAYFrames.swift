import UIKit

// Rows LAY-09 to LAY-12 of the Layout section: layouts of the app's own made with frames, the
// size and the position of a view, and views that are hidden or see-through.

// MARK: - LAY-09

extension UKLayoutSectionController {
    /// LAY-09: layouts written by hand. Each of these views sets its subviews' frames in
    /// `layoutSubviews()`, with no constraints, as an app's own layout does. The last sample
    /// resizes its subviews by their `autoresizingMask` alone.
    func customLayouts() -> UKElementRow {
        let row = UKElementRow(id: "LAY-09", title: "The Layout protocol")

        row.caption("A flow layout of the row's own: a new row starts when one is full")
        let tags = ["Linen", "Merino wool", "Cotton", "Denim", "Cashmere", "Silk", "Corduroy", "Leather", "Hemp"]
        let flow = UKLAYFlowView(tags.map { UKBlock($0) })
        flow.accessibilityIdentifier = "LAY-09-flow"
        row.add(flow, fullWidth: true)

        row.caption("A layout that puts its views on a circle")
        let radial = UKLAYRadialView((1...8).map { number in
            let label = UKLabel("\(number)", style: .labelMedium, color: UKTheme.onPrimary, lines: 1)
            label.textAlignment = .center
            label.backgroundColor = UKTheme.primary
            label.layer.cornerRadius = 14
            label.clipsToBounds = true
            label.frame.size = CGSize(width: 28, height: 28)
            return label
        })
        radial.accessibilityIdentifier = "LAY-09-radial"
        NSLayoutConstraint.activate([radial.widthAnchor.constraint(equalToConstant: 150), radial.heightAnchor.constraint(equalToConstant: 150)])
        row.add(radial)

        row.caption("The same three blocks move from a row to a column, animated")
        let axis = UKLAYAxisView([UKBlock("A"), UKBlock("B", tone: .accent), UKBlock("C", tone: .strong)])
        axis.accessibilityIdentifier = "LAY-09-any"
        row.add(axis, fullWidth: true)
        let switchButton = ukButton("Lay out as a column", id: "LAY-09-switch") {}
        switchButton.addAction(UIAction { [weak axis, weak switchButton] _ in
            guard let axis else { return }
            axis.vertical.toggle()
            switchButton?.configuration?.title = axis.vertical ? "Lay out as a row" : "Lay out as a column"
            UIView.animate(withDuration: 0.35, delay: 0, usingSpringWithDamping: 0.85, initialSpringVelocity: 0) {
                axis.layoutIfNeeded()
                axis.superview?.layoutIfNeeded()
            }
        }, for: .primaryActionTriggered)
        row.add(switchButton)

        row.caption("autoresizingMask: a bar with a flexible width, a box with a flexible left margin and one with both margins flexible")
        let box = UKLAYResizingBox()
        box.accessibilityIdentifier = "LAY-09-autoresizing"
        row.add(box)
        let wide = box.widthAnchor.constraint(equalTo: row.content.widthAnchor)
        let narrow = box.widthAnchor.constraint(equalTo: row.content.widthAnchor, multiplier: 0.6)
        wide.isActive = true
        let resize = ukButton("Make the box narrower", id: "LAY-09-resize") {}
        resize.addAction(UIAction { [weak resize, weak self] _ in
            let toNarrow = wide.isActive
            wide.isActive = !toNarrow
            narrow.isActive = toNarrow
            resize?.configuration?.title = toNarrow ? "Make the box wider" : "Make the box narrower"
            UIView.animate(withDuration: 0.3) { self?.view.layoutIfNeeded() }
        }, for: .primaryActionTriggered)
        row.add(resize)
        return row
    }
}

/// Puts its views at equal steps on a circle, starting at the top.
final class UKLAYRadialView: UIView {
    init(_ views: [UIView]) {
        super.init(frame: .zero)
        views.forEach(addSubview)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        let radius = min(bounds.width, bounds.height) / 2 - 16
        let direction: CGFloat = effectiveUserInterfaceLayoutDirection == .rightToLeft ? -1 : 1
        for (index, view) in subviews.enumerated() {
            let angle = Double(index) / Double(subviews.count) * 2 * .pi - .pi / 2
            view.center = CGPoint(x: bounds.midX + direction * radius * cos(angle), y: bounds.midY + radius * sin(angle))
        }
    }
}

/// Lays its views out in a row or in a column with frames. Changing `vertical` inside an
/// animation block moves them.
final class UKLAYAxisView: UIView {
    var vertical = false {
        didSet {
            setNeedsLayout()
            invalidateIntrinsicContentSize()
        }
    }

    private let spacing: CGFloat = 8

    init(_ views: [UIView]) {
        super.init(frame: .zero)
        views.forEach(addSubview)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private var sizes: [CGSize] {
        subviews.map { $0.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize) }
    }

    override var intrinsicContentSize: CGSize {
        let sizes = sizes
        let gaps = spacing * CGFloat(max(sizes.count - 1, 0))
        if vertical {
            return CGSize(width: UIView.noIntrinsicMetric, height: sizes.map(\.height).reduce(0, +) + gaps)
        }
        return CGSize(width: UIView.noIntrinsicMetric, height: sizes.map(\.height).max() ?? 0)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let rightToLeft = effectiveUserInterfaceLayoutDirection == .rightToLeft
        var x: CGFloat = 0
        var y: CGFloat = 0
        for (view, size) in zip(subviews, sizes) {
            view.frame = CGRect(x: rightToLeft ? bounds.width - x - size.width : x, y: y, width: size.width, height: size.height)
            if vertical { y += size.height + spacing } else { x += size.width + spacing }
        }
    }
}

/// A box whose three subviews follow its size by their autoresizing masks alone. The frames
/// are set once, for a box 300 points wide; UIKit moves and stretches them when the box's
/// width changes. Autoresizing does not mirror: the box on the right stays on the right in a
/// right-to-left layout.
final class UKLAYResizingBox: UIView {
    init() {
        super.init(frame: CGRect(x: 0, y: 0, width: 300, height: 104))
        backgroundColor = UKTheme.surfaceContainerLow
        layer.cornerRadius = Radius.small
        layer.cornerCurve = .continuous
        clipsToBounds = true
        let bar = UKBlock("flexibleWidth")
        bar.frame = CGRect(x: 8, y: 8, width: 284, height: 36)
        bar.autoresizingMask = [.flexibleWidth]
        let right = UKBlock("left margin", tone: .accent)
        right.frame = CGRect(x: 172, y: 52, width: 120, height: 44)
        right.autoresizingMask = [.flexibleLeftMargin]
        let middle = UKBlock("both", tone: .strong)
        middle.frame = CGRect(x: 56, y: 52, width: 64, height: 44)
        middle.autoresizingMask = [.flexibleLeftMargin, .flexibleRightMargin]
        for view in [bar, right, middle] {
            view.translatesAutoresizingMaskIntoConstraints = true
            view.label.adjustsFontSizeToFitWidth = true
            view.label.minimumScaleFactor = 0.5
            addSubview(view)
        }
        heightAnchor.constraint(equalToConstant: 104).isActive = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

// MARK: - LAY-10

extension UKLayoutSectionController {
    /// LAY-10: how big a view is. Width and height constraints, limits, a size the view asks for
    /// itself (`intrinsicContentSize`), and the hugging and compression resistance that settle
    /// which view gives way.
    func sizeModifiers() -> UKElementRow {
        let row = UKElementRow(id: "LAY-10", title: "Size modifiers")

        row.caption("Width and height constraints: 120 by 44")
        let fixed = sampleText("120 × 44")
        fixed.textAlignment = .center
        fixed.backgroundColor = UKTheme.surfaceContainerHighest
        NSLayoutConstraint.activate([fixed.widthAnchor.constraint(equalToConstant: 120), fixed.heightAnchor.constraint(equalToConstant: 44)])
        row.add(fixed)

        row.caption("Limits: at least 80 points wide, at most 200")
        for (text, color) in [("Hi", UKTheme.surfaceContainerHighest), ("A much longer label that would be wider than 200 points", UKTheme.accentContainer)] {
            let label = sampleText(text)
            label.numberOfLines = 1
            let box = UKPaddingView(label, insets: NSDirectionalEdgeInsets(top: 6, leading: 8, bottom: 6, trailing: 8))
            box.backgroundColor = color
            NSLayoutConstraint.activate([
                box.widthAnchor.constraint(greaterThanOrEqualToConstant: 80),
                box.widthAnchor.constraint(lessThanOrEqualToConstant: 200),
            ])
            row.add(box)
        }

        row.caption("intrinsicContentSize: a view that asks for 140 by 32 by itself")
        let ideal = UKLAYIdealView()
        ideal.backgroundColor = UKTheme.primary
        ideal.accessibilityIdentifier = "LAY-10-intrinsic"
        row.add(ideal)

        row.caption("A one-line label pinned by its leading edge only: it runs past its 160-point box")
        let long = sampleText("This sentence does not wrap or shrink.")
        long.numberOfLines = 1
        let holder = UIView()
        holder.addSubview(long)
        long.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            long.leadingAnchor.constraint(equalTo: holder.leadingAnchor),
            long.topAnchor.constraint(equalTo: holder.topAnchor),
            long.bottomAnchor.constraint(equalTo: holder.bottomAnchor),
            holder.widthAnchor.constraint(equalToConstant: 160),
        ])
        row.add(UKLAYOutlined(holder))

        row.caption("16 to 9 fitted into 140 points, and the same shape filling a square of 79")
        let fit = UKSRFGradientView([UKTheme.accent, UKTheme.primary], diagonal: true)
        NSLayoutConstraint.activate([
            fit.widthAnchor.constraint(equalToConstant: 140),
            fit.heightAnchor.constraint(equalTo: fit.widthAnchor, multiplier: 9.0 / 16.0),
        ])
        let square = UIView()
        square.clipsToBounds = true
        let fill = UKSRFGradientView([UKTheme.accent, UKTheme.primary], diagonal: true)
        fill.translatesAutoresizingMaskIntoConstraints = false
        square.addSubview(fill)
        NSLayoutConstraint.activate([
            square.widthAnchor.constraint(equalToConstant: 79),
            square.heightAnchor.constraint(equalToConstant: 79),
            fill.heightAnchor.constraint(equalTo: square.heightAnchor),
            fill.widthAnchor.constraint(equalTo: fill.heightAnchor, multiplier: 16.0 / 9.0),
            fill.centerXAnchor.constraint(equalTo: square.centerXAnchor),
            fill.centerYAnchor.constraint(equalTo: square.centerYAnchor),
        ])
        row.add(UIStackView([fit, UKLAYOutlined(square)], axis: .horizontal, spacing: 12, alignment: .center))

        row.caption("Hugging: the label that hugs harder keeps its size, the other one stretches")
        // One line each: a label that wraps takes the width it was given as its own.
        let hugs = sampleText("Hugs")
        hugs.numberOfLines = 1
        hugs.backgroundColor = UKTheme.accentContainer
        hugs.setContentHuggingPriority(.defaultHigh, for: .horizontal)
        let stretches = sampleText("Stretches")
        stretches.numberOfLines = 1
        stretches.backgroundColor = UKTheme.surfaceContainerHighest
        stretches.setContentHuggingPriority(.defaultLow, for: .horizontal)
        row.add(UIStackView([hugs, stretches], axis: .horizontal, spacing: 8), fullWidth: true)

        row.caption("Each card a third of the scroll view's width")
        let scroll = UKSCRSidewaysScrollView()
        scroll.showsHorizontalScrollIndicator = false
        scroll.accessibilityIdentifier = "LAY-10-relative"
        let cards = UIStackView([], axis: .horizontal, spacing: 8)
        scroll.addSubview(cards)
        cards.pin(to: scroll.contentLayoutGuide)
        cards.heightAnchor.constraint(equalTo: scroll.frameLayoutGuide.heightAnchor).isActive = true
        for number in 1...9 {
            let card = sampleText("\(number)")
            card.textAlignment = .center
            card.backgroundColor = UKTheme.surfaceContainerHighest
            card.layer.cornerRadius = Radius.extraSmall
            card.clipsToBounds = true
            cards.addArrangedSubview(card)
            card.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, multiplier: 1.0 / 3.0, constant: -16.0 / 3.0).isActive = true
        }
        let box = UKScrollBox(scroll, height: 44)
        box.backgroundColor = .clear
        row.add(box, fullWidth: true)
        return row
    }

    private func sampleText(_ text: String) -> UKLabel {
        UKLabel(text, style: .bodyMedium, color: UKTheme.onSurface)
    }
}

/// A view that asks for a size of its own, 140 by 32, as a label asks for the size of its text.
final class UKLAYIdealView: UIView {
    override var intrinsicContentSize: CGSize {
        CGSize(width: 140, height: 32)
    }
}

// MARK: - LAY-11

extension UKLayoutSectionController {
    /// LAY-11: where a view is. The same offset is made three ways: by the frame, by the center
    /// and by a transform. Only the transform leaves the view's frame where layout put it, which
    /// the recorder must take into account.
    func positionModifiers() -> UKElementRow {
        let row = UKElementRow(id: "LAY-11", title: "Position modifiers")

        row.caption("Insets: 16 on all edges, 24 on the leading edge, and -6, which draws the block past its box")
        row.add(UIStackView([
            UKLAYOutlined(UKBlock("16"), insets: NSDirectionalEdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16)),
            UKLAYOutlined(UKBlock("leading"), insets: NSDirectionalEdgeInsets(top: 0, leading: 24, bottom: 0, trailing: 0)),
            UKLAYOutlined(UKBlock("-6"), insets: NSDirectionalEdgeInsets(top: -6, leading: -6, bottom: -6, trailing: -6)),
        ], axis: .horizontal, spacing: 16, alignment: .center))

        row.caption("20 points along and 10 down, three ways. The dashed box is where the block was put first.")
        for (mode, id) in [(UKLAYOffsetSample.Mode.transform, "LAY-11-offset"), (.frame, "LAY-11-frame"), (.center, "LAY-11-center")] {
            let sample = UKLAYOffsetSample(mode)
            sample.accessibilityIdentifier = id
            row.add(sample, fullWidth: true)
        }

        row.caption("center: the block's center is put at x 90, y 28 of the band")
        let band = UKLAYPositionBand()
        band.accessibilityIdentifier = "LAY-11-position"
        row.add(band, fullWidth: true)

        row.caption("layer.zPosition: the first block is drawn above the second, though it comes first")
        let first = UKBlock("zPosition 1", tone: .strong)
        first.layer.zPosition = 1
        row.add(UIStackView([first, UKBlock("zPosition 0", tone: .accent)], axis: .horizontal, spacing: -14))

        row.caption("A constraint's constant: the second block starts 24 points further in")
        let column = UIView()
        let a = UKBlock("A row")
        let b = UKBlock("A row with a constant", tone: .accent)
        for block in [a, b] {
            block.translatesAutoresizingMaskIntoConstraints = false
            column.addSubview(block)
            block.trailingAnchor.constraint(lessThanOrEqualTo: column.trailingAnchor).isActive = true
        }
        NSLayoutConstraint.activate([
            a.topAnchor.constraint(equalTo: column.topAnchor),
            a.leadingAnchor.constraint(equalTo: column.leadingAnchor),
            b.topAnchor.constraint(equalTo: a.bottomAnchor, constant: 4),
            b.leadingAnchor.constraint(equalTo: column.leadingAnchor, constant: 24),
            b.bottomAnchor.constraint(equalTo: column.bottomAnchor),
        ])
        row.add(UKLAYOutlined(column))
        return row
    }
}

/// A block moved 20 points along and 10 down from where it was first put, by one of three
/// means. The dashed box stays where the block was put.
final class UKLAYOffsetSample: UIView {
    enum Mode {
        case transform, frame, center

        var name: String {
            switch self {
            case .transform: "transform"
            case .frame: "frame"
            case .center: "center"
            }
        }
    }

    private let mode: Mode
    private let block: UKBlock
    private let outline = CAShapeLayer()

    init(_ mode: Mode) {
        self.mode = mode
        block = UKBlock(mode.name, tone: .accent)
        super.init(frame: .zero)
        block.translatesAutoresizingMaskIntoConstraints = true
        addSubview(block)
        outline.fillColor = nil
        outline.lineWidth = 1
        outline.lineDashPattern = [4, 3]
        outline.zPosition = 10
        layer.addSublayer(outline)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private var blockSize: CGSize {
        block.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
    }

    override var intrinsicContentSize: CGSize {
        CGSize(width: UIView.noIntrinsicMetric, height: blockSize.height + 14)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let size = blockSize
        let rightToLeft = effectiveUserInterfaceLayoutDirection == .rightToLeft
        let placed = CGRect(x: rightToLeft ? bounds.width - size.width : 0, y: 0, width: size.width, height: size.height)
        let along: CGFloat = rightToLeft ? -20 : 20
        outline.frame = bounds
        outline.path = UIBezierPath(rect: placed.insetBy(dx: 0.5, dy: 0.5)).cgPath
        outline.strokeColor = UKTheme.outline.resolvedColor(with: traitCollection).cgColor
        block.transform = .identity
        switch mode {
        case .transform:
            block.frame = placed
            block.transform = CGAffineTransform(translationX: along, y: 10)
        case .frame:
            block.frame = placed.offsetBy(dx: along, dy: 10)
        case .center:
            block.bounds = CGRect(origin: .zero, size: size)
            block.center = CGPoint(x: placed.midX + along, y: placed.midY + 10)
        }
        if abs(bounds.height - (size.height + 14)) > 0.5 { invalidateIntrinsicContentSize() }
    }
}

/// A band 72 points high whose block is put by its center at x 90, y 28, measured from the
/// leading edge.
final class UKLAYPositionBand: UIView {
    private let block = UKBlock("center", tone: .accent)

    init() {
        super.init(frame: .zero)
        backgroundColor = UKTheme.surfaceContainerLow
        layer.cornerRadius = Radius.small
        layer.cornerCurve = .continuous
        block.translatesAutoresizingMaskIntoConstraints = true
        addSubview(block)
        heightAnchor.constraint(equalToConstant: 72).isActive = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        block.bounds = CGRect(origin: .zero, size: block.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize))
        let x: CGFloat = effectiveUserInterfaceLayoutDirection == .rightToLeft ? bounds.width - 90 : 90
        block.center = CGPoint(x: x, y: 28)
    }
}

// MARK: - LAY-12

extension UKLayoutSectionController {
    /// LAY-12: views that are not seen. A hidden view in a stack view gives up its space; outside
    /// a stack it keeps it. A view with an alpha under 0.01 takes no touches; at 0.01 it still
    /// does, though nobody can see it. The recorder must keep each one apart.
    func hiddenViews() -> UKElementRow {
        let row = UKElementRow(
            id: "LAY-12",
            title: "hidden",
            note: "Tap where B is. A hidden view and a view with an alpha of 0 take no taps; at an alpha of 0.01 B still takes them."
        )
        let modes = ["Shown", "isHidden", "alpha 0", "alpha 0.01", "Removed"]
        let picker = UISegmentedControl(items: modes)
        picker.selectedSegmentIndex = 0
        picker.accessibilityIdentifier = "LAY-12-mode"
        row.add(picker, fullWidth: true)

        row.caption("In a stack view")
        let inStack = UKLAYHiddenSample(inStack: true)
        row.add(inStack, fullWidth: true)
        row.caption("Outside a stack view: B is held by constraints to A and C")
        let outside = UKLAYHiddenSample(inStack: false)
        row.add(outside, fullWidth: true)
        picker.addAction(UIAction { [weak picker] _ in
            let mode = picker?.selectedSegmentIndex ?? 0
            inStack.mode = mode
            outside.mode = mode
        }, for: .valueChanged)
        return row
    }
}

/// Blocks A, B and C, and a readout of what B is and how many taps it took. The mode is the
/// index of the row's segmented control.
final class UKLAYHiddenSample: UIView {
    private let inStack: Bool
    private let a = UKBlock("A")
    private let b = UKBlock("B takes taps", tone: .accent)
    private let c = UKBlock("C", tone: .strong)
    private let band = UIView()
    private let stack = UIStackView([], axis: .horizontal, spacing: 8)
    private let readout = UKReadout()
    private var taps = 0
    private var bConstraints: [NSLayoutConstraint] = []

    var mode = 0 {
        didSet { apply() }
    }

    init(inStack: Bool) {
        self.inStack = inStack
        super.init(frame: .zero)
        b.accessibilityIdentifier = inStack ? "LAY-12-b" : "LAY-12-b-outside"
        b.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped)))
        band.backgroundColor = UKTheme.surfaceContainerLow
        band.layer.cornerRadius = Radius.small
        if inStack {
            [a, b, c].forEach(stack.addArrangedSubview)
            band.addSubview(stack)
            stack.pin(to: band, insets: NSDirectionalEdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
        } else {
            for block in [a, c] {
                block.translatesAutoresizingMaskIntoConstraints = false
                band.addSubview(block)
            }
            // C follows A at a lower priority, for when B is gone.
            let fallback = c.leadingAnchor.constraint(equalTo: a.trailingAnchor, constant: 8)
            fallback.priority = .defaultLow
            NSLayoutConstraint.activate([
                a.leadingAnchor.constraint(equalTo: band.leadingAnchor, constant: 8),
                a.topAnchor.constraint(equalTo: band.topAnchor, constant: 8),
                a.bottomAnchor.constraint(equalTo: band.bottomAnchor, constant: -8),
                c.centerYAnchor.constraint(equalTo: a.centerYAnchor),
                fallback,
            ])
        }
        let column = UIStackView([band, readout], spacing: 6)
        addSubview(column)
        column.pin(to: self)
        apply()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    @objc private func tapped() {
        taps += 1
        apply()
    }

    private func apply() {
        b.isHidden = mode == 1
        b.alpha = mode == 2 ? 0 : mode == 3 ? 0.01 : 1
        if mode == 4 {
            b.removeFromSuperview()
        } else if b.superview == nil {
            if inStack {
                stack.insertArrangedSubview(b, at: 1)
            } else {
                b.translatesAutoresizingMaskIntoConstraints = false
                band.addSubview(b)
                bConstraints = [
                    b.leadingAnchor.constraint(equalTo: a.trailingAnchor, constant: 8),
                    c.leadingAnchor.constraint(equalTo: b.trailingAnchor, constant: 8),
                    b.centerYAnchor.constraint(equalTo: a.centerYAnchor),
                ]
                NSLayoutConstraint.activate(bConstraints)
            }
        }
        let explanation: String
        switch mode {
        case 1: explanation = inStack ? "not drawn, no space in the stack, no taps" : "not drawn, space kept, no taps"
        case 2: explanation = "see-through, space kept, no taps"
        case 3: explanation = "almost see-through, space kept, takes taps"
        case 4: explanation = "not in the tree"
        default: explanation = "drawn"
        }
        readout.text = "\(explanation) · taps on B: \(taps)"
    }
}
