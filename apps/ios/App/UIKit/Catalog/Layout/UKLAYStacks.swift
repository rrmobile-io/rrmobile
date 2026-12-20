import UIKit

// Rows LAY-01 to LAY-08 of the Layout section: views on top of each other, views that read
// their own size, stack views, a grid of constraints, and space made by layout guides.

// MARK: - LAY-01

extension UKLayoutSectionController {
    /// LAY-01: views that overlap. The order of a view's subviews decides which is drawn on
    /// top, unless a layer's `zPosition` says otherwise: the recorder must follow both.
    func stacking() -> UKElementRow {
        let row = UKElementRow(id: "LAY-01", title: "ZStack, overlay, background")

        row.caption("Three squares added in order, pinned top leading, center and bottom trailing")
        let corners = UIStackView([], axis: .horizontal, spacing: 12)
        for placement in 0..<3 {
            let box = UIView()
            for (side, color) in [(88.0, UKTheme.surfaceContainerHighest), (60, UKTheme.accentContainer), (32, UKTheme.primary)] {
                let square = UIView()
                square.backgroundColor = color
                square.layer.cornerRadius = Radius.extraSmall
                square.layer.cornerCurve = .continuous
                square.translatesAutoresizingMaskIntoConstraints = false
                box.addSubview(square)
                NSLayoutConstraint.activate([
                    square.widthAnchor.constraint(equalToConstant: side),
                    square.heightAnchor.constraint(equalToConstant: side),
                ])
                switch placement {
                case 0:
                    square.topAnchor.constraint(equalTo: box.topAnchor).isActive = true
                    square.leadingAnchor.constraint(equalTo: box.leadingAnchor).isActive = true
                case 1:
                    square.centerXAnchor.constraint(equalTo: box.centerXAnchor).isActive = true
                    square.centerYAnchor.constraint(equalTo: box.centerYAnchor).isActive = true
                default:
                    square.bottomAnchor.constraint(equalTo: box.bottomAnchor).isActive = true
                    square.trailingAnchor.constraint(equalTo: box.trailingAnchor).isActive = true
                }
            }
            NSLayoutConstraint.activate([
                box.widthAnchor.constraint(equalToConstant: 88),
                box.heightAnchor.constraint(equalToConstant: 88),
            ])
            corners.addArrangedSubview(box)
        }
        row.add(corners)

        row.caption("Views that share pixels: each is half see-through")
        let circles = UIView()
        for (offset, color) in [(-24.0, UKTheme.accent), (0, UKTheme.primary), (24, UIColor.systemBlue)] {
            let circle = UIView()
            circle.backgroundColor = color.withAlphaComponent(0.5)
            circle.layer.cornerRadius = 32
            circle.translatesAutoresizingMaskIntoConstraints = false
            circles.addSubview(circle)
            NSLayoutConstraint.activate([
                circle.widthAnchor.constraint(equalToConstant: 64),
                circle.heightAnchor.constraint(equalToConstant: 64),
                circle.centerXAnchor.constraint(equalTo: circles.centerXAnchor, constant: offset),
                circle.centerYAnchor.constraint(equalTo: circles.centerYAnchor),
            ])
        }
        NSLayoutConstraint.activate([
            circles.widthAnchor.constraint(equalToConstant: 112),
            circles.heightAnchor.constraint(equalToConstant: 64),
        ])
        row.add(circles)

        row.caption("A dot added after a box, on its top trailing corner, so it is drawn above it")
        let saved = UKBlock("Saved items")
        let dot = UIView()
        dot.backgroundColor = UKTheme.accent
        dot.layer.cornerRadius = 7
        dot.translatesAutoresizingMaskIntoConstraints = false
        saved.addSubview(dot)
        NSLayoutConstraint.activate([
            dot.widthAnchor.constraint(equalToConstant: 14),
            dot.heightAnchor.constraint(equalToConstant: 14),
            dot.centerXAnchor.constraint(equalTo: saved.trailingAnchor, constant: -2),
            dot.centerYAnchor.constraint(equalTo: saved.topAnchor, constant: 2),
        ])
        row.add(UKPaddingView(saved, insets: NSDirectionalEdgeInsets(top: 6, leading: 0, bottom: 0, trailing: 8)))

        row.caption("A gradient view behind a label, at the label's size")
        let gradient = UKSRFGradientView([UKTheme.accent, UKTheme.primary])
        let text = UKLabel("Text on a gradient", style: .labelLarge, color: UKTheme.onAccent)
        gradient.addSubview(text)
        text.pin(to: gradient, insets: NSDirectionalEdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
        row.add(gradient)

        row.caption("The order of the subviews, changed by the buttons, and a zPosition that draws a view above the order")
        row.add(UKLAYOrderSample(), fullWidth: true)
        return row
    }
}

/// Three overlapping cards and the buttons that reorder them. The readout lists the subviews
/// from back to front, as the view tree holds them.
final class UKLAYOrderSample: UIView {
    private let stage = UIView()
    private let cards: [UKBlock]
    private let readout = UKReadout()
    private let zSwitch = UISwitch()

    init() {
        cards = [UKBlock("A", tone: .strong), UKBlock("B", tone: .accent), UKBlock("C")]
        super.init(frame: .zero)
        stage.accessibilityIdentifier = "LAY-01-order"
        for (index, card) in cards.enumerated() {
            card.accessibilityIdentifier = "LAY-01-\(card.label.text ?? "")"
            card.translatesAutoresizingMaskIntoConstraints = false
            stage.addSubview(card)
            NSLayoutConstraint.activate([
                card.widthAnchor.constraint(equalToConstant: 120),
                card.heightAnchor.constraint(equalToConstant: 56),
                card.leadingAnchor.constraint(equalTo: stage.leadingAnchor, constant: CGFloat(index) * 36),
                card.topAnchor.constraint(equalTo: stage.topAnchor, constant: CGFloat(index) * 18),
            ])
        }
        stage.heightAnchor.constraint(equalToConstant: 56 + 36).isActive = true

        let buttons = UKLAYFlowView([
            ukButton("A to the front", id: "LAY-01-front") { [weak self] in self?.reorder { $0.bringSubviewToFront($1) } },
            ukButton("A to the back", id: "LAY-01-back") { [weak self] in self?.reorder { $0.sendSubviewToBack($1) } },
            ukButton("A between B and C", id: "LAY-01-between") { [weak self] in
                self?.reorder { stage, a in
                    guard let self else { return }
                    stage.insertSubview(a, aboveSubview: self.cards[1])
                }
            },
        ])
        zSwitch.accessibilityIdentifier = "LAY-01-z"
        zSwitch.addAction(UIAction { [weak self] _ in self?.reorder { _, _ in } }, for: .valueChanged)
        let zRow = UKLAYControlRow("zPosition 1 on A", control: zSwitch)
        let column = UIStackView([stage, buttons, zRow, readout], spacing: 8, alignment: .fill)
        column.setCustomSpacing(12, after: stage)
        addSubview(column)
        column.pin(to: self)
        update()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func reorder(_ change: (UIView, UIView) -> Void) {
        change(stage, cards[0])
        update()
    }

    private func update() {
        cards[0].layer.zPosition = zSwitch.isOn ? 1 : 0
        let order = stage.subviews.compactMap { ($0 as? UKBlock)?.label.text }.joined(separator: ", ")
        readout.text = "subviews, back to front: \(order) · zPosition of A: \(zSwitch.isOn ? 1 : 0)"
    }
}

// MARK: - LAY-02

extension UKLayoutSectionController {
    /// LAY-02: views that read their own size. UIKit has no geometry reader: a view learns its
    /// size in `layoutSubviews()` and lays its content out from it, as these do.
    func sizeDependent() -> UKElementRow {
        let row = UKElementRow(id: "LAY-02", title: "GeometryReader, ViewThatFits")

        row.caption("layoutSubviews: the sample reads its own width and draws a bar half as wide")
        let reader = UKLAYWidthReader()
        reader.accessibilityIdentifier = "LAY-02-geometry"
        row.add(reader, fullWidth: true)

        row.caption("The first of three versions that fits the width the slider gives")
        let slider = UISlider()
        slider.minimumValue = 40
        slider.maximumValue = 320
        slider.value = 300
        slider.accessibilityIdentifier = "LAY-02-width"
        row.add(slider, fullWidth: true)
        let fits = UKLAYFitsView()
        fits.accessibilityIdentifier = "LAY-02-fits"
        let fitsBox = UKLAYOutlined(fits)
        let width = fitsBox.widthAnchor.constraint(equalToConstant: 300)
        width.priority = .defaultHigh
        width.isActive = true
        row.add(fitsBox)
        fitsBox.widthAnchor.constraint(lessThanOrEqualTo: row.content.widthAnchor).isActive = true
        let offered = UKReadout("offered: 300 pt")
        row.add(offered)

        row.caption("A row of three blocks that becomes a column when the same width is too narrow for it")
        let rowOrColumn = UKLAYRowOrColumn([UKBlock("Linen"), UKBlock("Merino wool", tone: .accent), UKBlock("Cotton", tone: .strong)])
        rowOrColumn.accessibilityIdentifier = "LAY-02-row-or-column"
        let columnBox = UKLAYOutlined(rowOrColumn)
        let columnWidth = columnBox.widthAnchor.constraint(equalToConstant: 300)
        columnWidth.priority = .defaultHigh
        columnWidth.isActive = true
        row.add(columnBox)
        columnBox.widthAnchor.constraint(lessThanOrEqualTo: row.content.widthAnchor).isActive = true

        slider.addAction(UIAction { [weak slider] _ in
            let value = CGFloat((slider?.value ?? 300).rounded())
            width.constant = value
            columnWidth.constant = value
            offered.text = "offered: \(Int(value)) pt"
        }, for: .valueChanged)

        row.caption("The size classes of the window")
        let classes = UKReadout()
        func describe(_ sizeClass: UIUserInterfaceSizeClass) -> String {
            switch sizeClass {
            case .compact: "compact"
            case .regular: "regular"
            default: "unspecified"
            }
        }
        let showClasses: (UKReadout) -> Void = { label in
            label.text = "horizontal: \(describe(label.traitCollection.horizontalSizeClass)) · vertical: \(describe(label.traitCollection.verticalSizeClass))"
        }
        showClasses(classes)
        classes.registerForTraitChanges([UITraitHorizontalSizeClass.self, UITraitVerticalSizeClass.self]) { (label: UKReadout, _: UITraitCollection) in
            showClasses(label)
        }
        row.add(classes)
        return row
    }
}

/// Reads its own width in `layoutSubviews()`, says it, and draws a bar half as wide.
final class UKLAYWidthReader: UIView {
    private let readout = UKReadout()
    private let bar = UIView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        bar.backgroundColor = UKTheme.accent
        addSubview(readout)
        addSubview(bar)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override var intrinsicContentSize: CGSize {
        CGSize(width: UIView.noIntrinsicMetric, height: readout.intrinsicContentSize.height + 14)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        readout.text = "width: \(Int(bounds.width)) pt"
        let height = readout.intrinsicContentSize.height
        readout.frame = CGRect(x: 0, y: 0, width: bounds.width, height: height)
        let barWidth = bounds.width / 2
        let x = effectiveUserInterfaceLayoutDirection == .rightToLeft ? bounds.width - barWidth : 0
        bar.frame = CGRect(x: x, y: height + 6, width: barWidth, height: 8)
        bar.layer.cornerRadius = 4
        if abs(bounds.height - (height + 14)) > 0.5 { invalidateIntrinsicContentSize() }
    }
}

/// Shows the first of three versions of a label that fits its width: a long text, a short one
/// and a symbol alone. It measures each one in `layoutSubviews()`.
final class UKLAYFitsView: UIView {
    private let versions: [UIView]

    override init(frame: CGRect) {
        func version(_ text: String?) -> UIView {
            let image = UIImageView(image: UIImage(systemName: "shippingbox"))
            image.tintColor = UKTheme.onSurface
            image.setContentHuggingPriority(.required, for: .horizontal)
            guard let text else { return image }
            let label = UKLabel(text, style: .bodyMedium, color: UKTheme.onSurface, lines: 1)
            return UIStackView([image, label], axis: .horizontal, spacing: 6, alignment: .center)
        }
        versions = [version("Free delivery on orders over $100"), version("Free delivery"), version(nil)]
        super.init(frame: frame)
        clipsToBounds = true
        versions.forEach(addSubview)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override var intrinsicContentSize: CGSize {
        CGSize(width: UIView.noIntrinsicMetric, height: 36)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let sizes = versions.map { $0.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize) }
        let chosen = sizes.firstIndex { $0.width <= bounds.width } ?? versions.count - 1
        for (index, view) in versions.enumerated() {
            view.isHidden = index != chosen
            let size = sizes[index]
            let x = effectiveUserInterfaceLayoutDirection == .rightToLeft ? bounds.width - size.width : 0
            view.frame = CGRect(x: x, y: (bounds.height - size.height) / 2, width: size.width, height: size.height)
        }
    }
}

/// Lays its views out in a row when they fit side by side, and in a column when they do not.
final class UKLAYRowOrColumn: UIView {
    private var height: CGFloat = 0
    private let spacing: CGFloat = 8

    init(_ views: [UIView]) {
        super.init(frame: .zero)
        views.forEach(addSubview)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override var intrinsicContentSize: CGSize {
        CGSize(width: UIView.noIntrinsicMetric, height: height)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let sizes = subviews.map { $0.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize) }
        let rowWidth = sizes.map(\.width).reduce(0, +) + spacing * CGFloat(sizes.count - 1)
        let asRow = rowWidth <= bounds.width
        let rightToLeft = effectiveUserInterfaceLayoutDirection == .rightToLeft
        var x: CGFloat = 0
        var y: CGFloat = 0
        for (view, size) in zip(subviews, sizes) {
            let width = min(size.width, bounds.width)
            view.frame = CGRect(x: rightToLeft ? bounds.width - x - width : x, y: y, width: width, height: size.height)
            if asRow { x += width + spacing } else { y += size.height + spacing }
        }
        let needed = asRow ? (sizes.map(\.height).max() ?? 0) : y - spacing
        if abs(needed - height) > 0.5 {
            height = needed
            invalidateIntrinsicContentSize()
        }
    }
}

// MARK: - LAY-03

extension UKLayoutSectionController {
    /// LAY-03: stack views. A `UIStackView` turns its distribution, alignment and spacing into
    /// constraints; the recorder sees only the frames they give.
    func stacks() -> UKElementRow {
        let row = UKElementRow(id: "LAY-03", title: "VStack, HStack")

        row.caption("spacing of 0, 8 and 24, and setCustomSpacing of 24 after the first block")
        let spacings = UIStackView([], spacing: 8, alignment: .leading)
        for spacing in [0.0, 8, 24] {
            spacings.addArrangedSubview(UIStackView(abc(), axis: .horizontal, spacing: spacing))
        }
        let custom = UIStackView(abc(), axis: .horizontal, spacing: 8)
        custom.setCustomSpacing(24, after: custom.arrangedSubviews[0])
        spacings.addArrangedSubview(custom)
        row.add(spacings)

        row.caption("Every distribution, with blocks of three widths")
        let distributions: [(String, UIStackView.Distribution)] = [
            ("fill", .fill), ("fillEqually", .fillEqually), ("fillProportionally", .fillProportionally),
            ("equalSpacing", .equalSpacing), ("equalCentering", .equalCentering),
        ]
        for (name, distribution) in distributions {
            let blocks = [UKBlock("A"), UKBlock("BB", tone: .accent), UKBlock("CCCC", tone: .strong)]
            // In fill, the block with the lowest hugging priority takes the extra space.
            blocks[0].setContentHuggingPriority(.defaultLow - 1, for: .horizontal)
            let stack = UIStackView(blocks, axis: .horizontal, spacing: 8, distribution: distribution)
            let caption = UKLabel(name, style: .labelSmall, color: UKTheme.onSurfaceVariant)
            row.add(UKStage(UIStackView([caption, stack], spacing: 4), alignment: .fill), fullWidth: true)
        }

        row.caption("alignment in a row: top, center, bottom, firstBaseline and lastBaseline")
        let rowAlignments: [(String, UIStackView.Alignment)] = [
            ("top", .top), ("center", .center), ("bottom", .bottom), ("firstBaseline", .firstBaseline), ("lastBaseline", .lastBaseline),
        ]
        row.add(UKLAYFlowView(rowAlignments.map { name, alignment in
            let big = UILabel()
            big.text = "Ag"
            big.font = .preferredFont(forTextStyle: .title1)
            big.adjustsFontForContentSizeCategory = true
            let small = UILabel()
            small.text = "ag\nag"
            small.numberOfLines = 2
            small.font = .preferredFont(forTextStyle: .caption1)
            small.adjustsFontForContentSizeCategory = true
            let bar = UIView()
            bar.backgroundColor = UKTheme.accent
            NSLayoutConstraint.activate([
                bar.widthAnchor.constraint(equalToConstant: 8),
                bar.heightAnchor.constraint(equalToConstant: 20),
            ])
            let stack = UIStackView([big, small, bar], axis: .horizontal, spacing: 4, alignment: alignment)
            return UIStackView([UKLAYOutlined(stack), UKLabel(name, style: .labelSmall, color: UKTheme.onSurfaceVariant)], spacing: 4, alignment: .center)
        }, spacing: 12), fullWidth: true)

        row.caption("alignment in a column: leading, center, trailing and fill")
        let columnAlignments: [(String, UIStackView.Alignment)] = [("leading", .leading), ("center", .center), ("trailing", .trailing), ("fill", .fill)]
        row.add(UKLAYFlowView(columnAlignments.map { name, alignment in
            UKLAYOutlined(UIStackView([UKBlock(name), UKBlock("B", tone: .accent)], spacing: 4, alignment: alignment))
        }, spacing: 12), fullWidth: true)

        row.caption("isLayoutMarginsRelativeArrangement: the same row inside margins of 16")
        let plain = UIStackView(abc(), axis: .horizontal, spacing: 8)
        let inset = UIStackView(abc(), axis: .horizontal, spacing: 8)
        inset.isLayoutMarginsRelativeArrangement = true
        inset.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16)
        row.add(UIStackView([UKLAYOutlined(plain), UKLAYOutlined(inset)], axis: .horizontal, spacing: 16, alignment: .center))

        row.caption("A view with low hugging between two blocks pushes them to the ends")
        let gap = UIView()
        gap.setContentHuggingPriority(.init(1), for: .horizontal)
        row.add(UKStage(UIStackView([UKBlock("Start"), gap, UKBlock("End", tone: .accent)], axis: .horizontal), alignment: .fill), fullWidth: true)

        row.caption("Compression resistance: the price keeps its width and the name gives way")
        let name = UKLabel("A product name that is too long for the space it has", style: .bodyMedium, color: UKTheme.onSurface, lines: 1)
        name.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let price = UILabel()
        price.text = "$129.00"
        price.font = UIFontMetrics(forTextStyle: .subheadline).scaledFont(for: .monospacedDigitSystemFont(ofSize: 15, weight: .regular))
        price.adjustsFontForContentSizeCategory = true
        price.textColor = UKTheme.onSurface
        price.setContentCompressionResistancePriority(.required, for: .horizontal)
        price.setContentHuggingPriority(.required, for: .horizontal)
        row.add(UIStackView([name, price], axis: .horizontal, spacing: 8), fullWidth: true)
        return row
    }

    private func abc() -> [UIView] {
        [UKBlock("A"), UKBlock("B", tone: .accent), UKBlock("C", tone: .strong)]
    }
}

// MARK: - LAY-07

extension UKLayoutSectionController {
    /// LAY-07: a grid. UIKit has no grid view: this one is three layout guides of equal widths
    /// for the columns, one guide for each row, and constraints that pin each cell to its row
    /// and column. Only the cells are in the view tree.
    func grids() -> UKElementRow {
        let row = UKElementRow(id: "LAY-07", title: "Grid, GridRow")
        row.caption("Three columns of equal widths; the numbers pinned to the trailing edge of their column")
        let grid = UIView()
        grid.accessibilityIdentifier = "LAY-07-grid"

        func text(_ value: String, style: AppTextStyle = .bodyMedium, color: UIColor = UKTheme.onSurface, monospaced: Bool = false) -> UILabel {
            let label = UKLabel(value, style: style, color: color)
            if monospaced {
                label.font = UIFontMetrics(forTextStyle: .subheadline).scaledFont(for: .monospacedDigitSystemFont(ofSize: 15, weight: .regular))
            }
            return label
        }
        enum Place { case leading, trailing, center, span }
        let divider = UIView()
        divider.backgroundColor = .separator
        divider.heightAnchor.constraint(equalToConstant: 1 / UIScreen.main.scale).isActive = true
        let dot = UIView()
        dot.backgroundColor = UKTheme.accent
        dot.layer.cornerRadius = 5
        NSLayoutConstraint.activate([dot.widthAnchor.constraint(equalToConstant: 10), dot.heightAnchor.constraint(equalToConstant: 10)])
        let rows: [[(UIView, Place)]] = [
            [(text("Size", style: .labelLarge), .leading), (text("Chest", style: .labelLarge), .trailing), (text("Length", style: .labelLarge), .trailing)],
            [(divider, .span)],
            [(text("S"), .leading), (text("92 cm", monospaced: true), .trailing), (text("68 cm", monospaced: true), .trailing)],
            [(text("M"), .leading), (text("100 cm", monospaced: true), .trailing), (text("70 cm", monospaced: true), .trailing)],
            [(text("L"), .leading), (text("108 cm", monospaced: true), .trailing), (text("72 cm", monospaced: true), .trailing)],
            [(text("This cell spans all three columns", color: UKTheme.onSurfaceVariant), .span)],
            [(text("XL"), .leading), (dot, .center), (text("sold out"), .leading)],
        ]

        let columns = (0..<3).map { _ in UILayoutGuide() }
        columns.forEach(grid.addLayoutGuide)
        var constraints: [NSLayoutConstraint] = [
            columns[0].leadingAnchor.constraint(equalTo: grid.leadingAnchor, constant: 12),
            columns[2].trailingAnchor.constraint(equalTo: grid.trailingAnchor, constant: -12),
        ]
        for index in 1..<3 {
            constraints.append(columns[index].leadingAnchor.constraint(equalTo: columns[index - 1].trailingAnchor, constant: 24))
            constraints.append(columns[index].widthAnchor.constraint(equalTo: columns[0].widthAnchor))
        }
        var previous: UILayoutGuide?
        for cells in rows {
            let line = UILayoutGuide()
            grid.addLayoutGuide(line)
            constraints.append(line.topAnchor.constraint(equalTo: previous?.bottomAnchor ?? grid.topAnchor, constant: previous == nil ? 12 : 8))
            let shrink = line.heightAnchor.constraint(equalToConstant: 0)
            shrink.priority = .defaultLow
            constraints.append(shrink)
            for (column, (cell, place)) in cells.enumerated() {
                cell.translatesAutoresizingMaskIntoConstraints = false
                grid.addSubview(cell)
                let guide = columns[column]
                if place == .center {
                    constraints.append(cell.centerYAnchor.constraint(equalTo: line.centerYAnchor))
                } else {
                    constraints.append(cell.topAnchor.constraint(equalTo: line.topAnchor))
                }
                constraints.append(line.bottomAnchor.constraint(greaterThanOrEqualTo: cell.bottomAnchor))
                switch place {
                case .leading:
                    constraints.append(cell.leadingAnchor.constraint(equalTo: guide.leadingAnchor))
                    constraints.append(cell.trailingAnchor.constraint(lessThanOrEqualTo: guide.trailingAnchor))
                case .trailing:
                    constraints.append(cell.trailingAnchor.constraint(equalTo: guide.trailingAnchor))
                    constraints.append(cell.leadingAnchor.constraint(greaterThanOrEqualTo: guide.leadingAnchor))
                case .center:
                    constraints.append(cell.centerXAnchor.constraint(equalTo: guide.centerXAnchor))
                case .span:
                    constraints.append(cell.leadingAnchor.constraint(equalTo: columns[0].leadingAnchor))
                    constraints.append(cell.trailingAnchor.constraint(equalTo: columns[2].trailingAnchor))
                }
            }
            previous = line
        }
        if let previous {
            constraints.append(previous.bottomAnchor.constraint(equalTo: grid.bottomAnchor, constant: -12))
        }
        NSLayoutConstraint.activate(constraints)
        row.add(UKLAYOutlined(grid), fullWidth: true)
        return row
    }
}

// MARK: - LAY-08

extension UKLayoutSectionController {
    /// LAY-08: empty space. A `UILayoutGuide` takes part in layout like a view but is not a view:
    /// it is never drawn and never in the view tree the recorder reads.
    func spacers() -> UKElementRow {
        let row = UKElementRow(id: "LAY-08", title: "Spacer, EmptyView")

        row.caption("A layout guide between two blocks takes all the space")
        row.add(guided { a, guide, b, box in
            [guide.leadingAnchor.constraint(equalTo: a.trailingAnchor), guide.trailingAnchor.constraint(equalTo: b.leadingAnchor),
             b.trailingAnchor.constraint(equalTo: box.trailingAnchor)]
        }, fullWidth: true)

        row.caption("A layout guide 40 points wide")
        row.add(guided { a, guide, b, box in
            [guide.leadingAnchor.constraint(equalTo: a.trailingAnchor), guide.widthAnchor.constraint(equalToConstant: 40),
             b.leadingAnchor.constraint(equalTo: guide.trailingAnchor), b.trailingAnchor.constraint(lessThanOrEqualTo: box.trailingAnchor)]
        }, fullWidth: true)

        row.caption("Three guides of equal widths spread the blocks out evenly")
        let even = UIView()
        let blocks = [UKBlock("A"), UKBlock("B", tone: .accent), UKBlock("C", tone: .strong)]
        let guides = (0..<4).map { _ in UILayoutGuide() }
        guides.forEach(even.addLayoutGuide)
        var constraints: [NSLayoutConstraint] = [guides[0].leadingAnchor.constraint(equalTo: even.leadingAnchor), guides[3].trailingAnchor.constraint(equalTo: even.trailingAnchor)]
        for (index, block) in blocks.enumerated() {
            block.translatesAutoresizingMaskIntoConstraints = false
            even.addSubview(block)
            constraints += [
                block.leadingAnchor.constraint(equalTo: guides[index].trailingAnchor),
                block.trailingAnchor.constraint(equalTo: guides[index + 1].leadingAnchor),
                block.topAnchor.constraint(equalTo: even.topAnchor),
                block.bottomAnchor.constraint(equalTo: even.bottomAnchor),
                guides[index + 1].widthAnchor.constraint(equalTo: guides[0].widthAnchor),
            ]
        }
        NSLayoutConstraint.activate(constraints)
        row.add(UKStage(even, alignment: .fill), fullWidth: true)

        row.caption("A view of zero size between two blocks: in the tree, but draws nothing and takes no space")
        let empty = UIView()
        empty.accessibilityIdentifier = "LAY-08-empty"
        NSLayoutConstraint.activate([empty.widthAnchor.constraint(equalToConstant: 0), empty.heightAnchor.constraint(equalToConstant: 0)])
        row.add(UKStage(UIStackView([UKBlock("A"), empty, UKBlock("B", tone: .accent)], axis: .horizontal, alignment: .center)), fullWidth: true)

        row.caption("A clear view 40 points wide: draws nothing and takes 40 points")
        let clear = UIView()
        clear.accessibilityIdentifier = "LAY-08-clear"
        NSLayoutConstraint.activate([clear.widthAnchor.constraint(equalToConstant: 40), clear.heightAnchor.constraint(equalToConstant: 1)])
        row.add(UKStage(UIStackView([UKBlock("A"), clear, UKBlock("B", tone: .accent)], axis: .horizontal, alignment: .center)), fullWidth: true)
        return row
    }

    /// Two blocks and one layout guide in a band, placed by the constraints `place` returns.
    private func guided(_ place: (UIView, UILayoutGuide, UIView, UIView) -> [NSLayoutConstraint]) -> UIView {
        let box = UIView()
        let a = UKBlock("A")
        let b = UKBlock("B", tone: .accent)
        let guide = UILayoutGuide()
        box.addLayoutGuide(guide)
        for block in [a, b] {
            block.translatesAutoresizingMaskIntoConstraints = false
            box.addSubview(block)
            NSLayoutConstraint.activate([
                block.topAnchor.constraint(equalTo: box.topAnchor),
                block.bottomAnchor.constraint(equalTo: box.bottomAnchor),
            ])
        }
        a.leadingAnchor.constraint(equalTo: box.leadingAnchor).isActive = true
        NSLayoutConstraint.activate(place(a, guide, b, box))
        return UKStage(box, alignment: .fill)
    }
}
