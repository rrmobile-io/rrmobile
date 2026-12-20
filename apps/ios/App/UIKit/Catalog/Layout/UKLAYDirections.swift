import UIKit

// Rows LAY-13 and LAY-14 of the Layout section: the safe area, and the direction of layout.
// The safe area belongs to a whole screen, so LAY-13 opens screens of its own, which are at the
// end of this file.

// MARK: - LAY-13

extension UKLayoutSectionController {
    /// LAY-13: the safe area. A scroll view's content inset is the nearest thing a row can show;
    /// the rest needs a whole screen.
    func safeArea() -> UKElementRow {
        let row = UKElementRow(
            id: "LAY-13",
            title: "The safe area",
            note: "The safe area belongs to a whole screen, so most of this row opens screens of its own."
        )
        row.caption("contentInset: the blocks start 24 points in, and scroll out to the band's edge")
        let scroll = UKSCRSidewaysScrollView()
        scroll.showsHorizontalScrollIndicator = false
        scroll.contentInset = UIEdgeInsets(top: 0, left: 24, bottom: 0, right: 24)
        scroll.accessibilityIdentifier = "LAY-13-padding"
        let blocks = UIStackView((1...12).map { UKBlock("Block \($0)", tone: $0.isMultiple(of: 2) ? .accent : .plain) }, axis: .horizontal, spacing: 8, alignment: .center)
        scroll.addSubview(blocks)
        blocks.pin(to: scroll.contentLayoutGuide)
        blocks.heightAnchor.constraint(equalTo: scroll.frameLayoutGuide.heightAnchor).isActive = true
        row.add(UKScrollBox(scroll, height: 52), fullWidth: true)

        row.caption("The layout margins UIKit gives this screen's view, and their least")
        let margins = UKReadout()
        margins.accessibilityIdentifier = "LAY-13-margins"
        row.add(UKLAYMarginsReadout(margins, controller: self), fullWidth: true)

        let links = UIStackView([
            UKDemoLink("Edge to edge, and the insets", id: "LAY-13-edge"),
            UKDemoLink("additionalSafeAreaInsets and the keyboard", id: "LAY-13-inset"),
            UKDemoLink("contentInsetAdjustmentBehavior", id: "LAY-13-adjust"),
        ], spacing: 8)
        row.content.setCustomSpacing(12, after: row.content.arrangedSubviews.last!)
        row.add(links, fullWidth: true)
        return row
    }
}

/// Says the layout margins of a controller's view each time the row lays out.
final class UKLAYMarginsReadout: UIView {
    private let readout: UKReadout
    private weak var controller: UIViewController?

    init(_ readout: UKReadout, controller: UIViewController) {
        self.readout = readout
        self.controller = controller
        super.init(frame: .zero)
        addSubview(readout)
        readout.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard let controller else { return }
        let margins = controller.view.directionalLayoutMargins
        let least = controller.systemMinimumLayoutMargins
        let text = "leading \(Int(margins.leading)) · trailing \(Int(margins.trailing)) · least \(Int(least.leading))"
        if readout.text != text { readout.text = text }
    }
}

// MARK: - LAY-14

extension UKLayoutSectionController {
    /// LAY-14: the direction of layout. Each sample below sits in a box that keeps one
    /// direction, whatever the app's is: the recorder must record what is drawn, mirrored or not.
    func layoutDirections() -> UKElementRow {
        let row = UKElementRow(id: "LAY-14", title: "Layout direction")
        row.add(UKLAYDirectionReadout(), fullWidth: true)

        row.caption("The same row, forced left to right")
        let ltr = UKLAYDirectionBox(backRow(), direction: .forceLeftToRight)
        ltr.accessibilityIdentifier = "LAY-14-ltr"
        row.add(ltr, fullWidth: true)
        row.caption("And forced right to left")
        let rtl = UKLAYDirectionBox(backRow(), direction: .forceRightToLeft)
        rtl.accessibilityIdentifier = "LAY-14-rtl"
        row.add(rtl, fullWidth: true)

        row.caption("playback: media controls keep their order in either direction")
        let controls = UIStackView(["backward.fill", "play.fill", "forward.fill"].map { symbol in
            let button = UIButton(configuration: .plain())
            button.configuration?.image = UIImage(systemName: symbol, withConfiguration: UIImage.SymbolConfiguration(textStyle: .title2))
            return button
        }, axis: .horizontal, spacing: 16)
        let playback = UKLAYDirectionBox(UKStage(controls), direction: .playback)
        playback.accessibilityIdentifier = "LAY-14-playback"
        row.add(playback, fullWidth: true)

        row.caption("leadingAnchor and leftAnchor, right to left: leading is on the right, left stays on the left")
        let anchors = UIView()
        let leading = UKBlock("leadingAnchor", tone: .accent)
        let left = UKBlock("leftAnchor")
        for block in [leading, left] {
            block.translatesAutoresizingMaskIntoConstraints = false
            anchors.addSubview(block)
        }
        NSLayoutConstraint.activate([
            leading.topAnchor.constraint(equalTo: anchors.topAnchor),
            leading.leadingAnchor.constraint(equalTo: anchors.leadingAnchor),
            left.topAnchor.constraint(equalTo: leading.bottomAnchor, constant: 8),
            left.leftAnchor.constraint(equalTo: anchors.leftAnchor),
            left.bottomAnchor.constraint(equalTo: anchors.bottomAnchor),
        ])
        row.add(UKLAYDirectionBox(UKStage(anchors, alignment: .fill), direction: .forceRightToLeft), fullWidth: true)

        row.caption("A shape layer, right to left: it does not mirror by itself. The second one is mirrored by its view's transform.")
        let arrows = UIStackView([UKLAYArrowView(color: UKTheme.onSurfaceVariant, mirrors: false), UKLAYArrowView(color: UKTheme.accent, mirrors: true)], axis: .horizontal, spacing: 16)
        row.add(UKLAYDirectionBox(UKStage(arrows), direction: .forceRightToLeft), fullWidth: true)

        row.caption("An image that points right, right to left: with imageFlippedForRightToLeftLayoutDirection(), and as it is")
        let large = UIImage.SymbolConfiguration(textStyle: .title2)
        let flipped = UIImageView(image: UIImage(systemName: "hand.point.right", withConfiguration: large)?.imageFlippedForRightToLeftLayoutDirection())
        flipped.tintColor = UKTheme.accent
        let plain = UIImageView(image: UIImage(systemName: "hand.point.right", withConfiguration: large))
        plain.tintColor = UKTheme.onSurfaceVariant
        row.add(UKLAYDirectionBox(UKStage(UIStackView([flipped, plain], axis: .horizontal, spacing: 16)), direction: .forceRightToLeft), fullWidth: true)

        row.caption("Symbols, right to left: chevron.forward and list.bullet mirror by themselves, a clock does not")
        let symbols = UIStackView(["chevron.forward", "clock", "list.bullet"].map {
            let view = UIImageView(image: UIImage(systemName: $0, withConfiguration: large))
            view.tintColor = UKTheme.onSurface
            return view
        }, axis: .horizontal, spacing: 16)
        row.add(UKLAYDirectionBox(UKStage(symbols), direction: .forceRightToLeft), fullWidth: true)
        return row
    }

    /// A row with a back chevron and a price, and an accent bar on its leading edge.
    private func backRow() -> UIView {
        let back = UIImageView(image: UIImage(systemName: "chevron.backward"))
        back.tintColor = UKTheme.onSurface
        let cart = UIImageView(image: UIImage(systemName: "cart"))
        cart.tintColor = UKTheme.onSurface
        let gap = UIView()
        gap.setContentHuggingPriority(.init(1), for: .horizontal)
        let price = UILabel()
        price.text = "$129.00"
        price.font = UIFontMetrics(forTextStyle: .subheadline).scaledFont(for: .monospacedDigitSystemFont(ofSize: 15, weight: .regular))
        price.adjustsFontForContentSizeCategory = true
        price.textColor = UKTheme.onSurface
        let line = UIStackView([back, UKLabel("Back", style: .bodyMedium, color: UKTheme.onSurface, lines: 1), gap, price, cart], axis: .horizontal, spacing: 8, alignment: .center)
        let box = UKPaddingView(line, insets: NSDirectionalEdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
        box.backgroundColor = UKTheme.surfaceContainerLow
        let bar = UIView()
        bar.backgroundColor = UKTheme.accent
        bar.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(bar)
        NSLayoutConstraint.activate([
            bar.leadingAnchor.constraint(equalTo: box.leadingAnchor),
            bar.topAnchor.constraint(equalTo: box.topAnchor),
            bar.bottomAnchor.constraint(equalTo: box.bottomAnchor),
            bar.widthAnchor.constraint(equalToConstant: 4),
        ])
        return box
    }
}

/// Says the direction this row is laid out in, each time it lays out: the app changes the
/// direction of every view when right-to-left layout is turned on or off.
final class UKLAYDirectionReadout: UIView {
    private let readout = UKReadout()

    override init(frame: CGRect) {
        super.init(frame: frame)
        addSubview(readout)
        readout.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        let text = "this page is: \(effectiveUserInterfaceLayoutDirection == .rightToLeft ? "right to left" : "left to right")"
        if readout.text != text { readout.text = text }
    }
}

/// An arrow drawn by a `CAShapeLayer` that points along the x axis. A layer does not mirror in
/// a right-to-left layout; with `mirrors`, the view flips it with a transform.
final class UKLAYArrowView: UIView {
    private let shape = CAShapeLayer()
    private let color: UIColor
    private let mirrors: Bool

    init(color: UIColor, mirrors: Bool) {
        self.color = color
        self.mirrors = mirrors
        super.init(frame: .zero)
        layer.addSublayer(shape)
        NSLayoutConstraint.activate([widthAnchor.constraint(equalToConstant: 44), heightAnchor.constraint(equalToConstant: 24)])
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: UKLAYArrowView, _: UITraitCollection) in
            view.setNeedsLayout()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        let rect = bounds
        let head = rect.height
        let path = UIBezierPath()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY - rect.height / 6))
        path.addLine(to: CGPoint(x: rect.maxX - head, y: rect.midY - rect.height / 6))
        path.addLine(to: CGPoint(x: rect.maxX - head, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX - head, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX - head, y: rect.midY + rect.height / 6))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.midY + rect.height / 6))
        path.close()
        shape.frame = bounds
        shape.path = path.cgPath
        shape.fillColor = color.resolvedColor(with: traitCollection).cgColor
        let flip = mirrors && effectiveUserInterfaceLayoutDirection == .rightToLeft
        transform = flip ? CGAffineTransform(scaleX: -1, y: 1) : .identity
    }
}

// MARK: - LAY-13-edge

/// A background that runs under the bars and the home indicator, and labels that stay inside
/// the safe area, or leave it when the switch says so.
final class UKLAYEdgeController: UKDemoController {
    private var inside: [NSLayoutConstraint] = []
    private var outside: [NSLayoutConstraint] = []
    private let readout = UKReadout()

    init() {
        super.init(title: "Edge to edge", id: "LAY-13-edge")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        let background = UKSRFGradientView([UKTheme.accent, UKTheme.accentContainer, UKTheme.primaryContainer])
        background.accessibilityIdentifier = "LAY-13-edge-background"
        view.addSubview(background)
        background.isVertical = true
        background.pin(to: view)

        let top = marker("The top of the content")
        let bottom = marker("The bottom of the content")
        let text = UKLabel("The gradient is pinned to the view's edges: it runs under the navigation bar, the island and the home indicator. The two labels are pinned to the safe area.", style: .bodyMedium, color: UKTheme.onSurface)
        let toggle = UISwitch()
        toggle.accessibilityIdentifier = "LAY-13-edge-toggle"
        toggle.addAction(UIAction { [weak self, weak toggle] _ in
            self?.setLabelsOutside(toggle?.isOn ?? false)
        }, for: .valueChanged)
        let toggleRow = UKLAYControlRow("The labels ignore the safe area too", control: toggle)
        let card = UIVisualEffectView(effect: UIBlurEffect(style: .systemMaterial))
        // The card floats over the gradient: it stops growing at a size that leaves it room.
        card.maximumContentSizeCategory = .accessibilityMedium
        card.layer.cornerRadius = Radius.medium
        card.layer.cornerCurve = .continuous
        card.clipsToBounds = true
        let column = UIStackView([text, readout, toggleRow], spacing: 8)
        card.contentView.addSubview(column)
        column.pin(to: card.contentView, insets: NSDirectionalEdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16))
        for view in [top, bottom, card] {
            view.translatesAutoresizingMaskIntoConstraints = false
            self.view.addSubview(view)
        }
        let guide = view.safeAreaLayoutGuide
        inside = [top.topAnchor.constraint(equalTo: guide.topAnchor), bottom.bottomAnchor.constraint(equalTo: guide.bottomAnchor)]
        outside = [top.topAnchor.constraint(equalTo: view.topAnchor), bottom.bottomAnchor.constraint(equalTo: view.bottomAnchor)]
        NSLayoutConstraint.activate(inside + [
            top.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            top.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bottom.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bottom.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            card.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 24),
            card.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -24),
            card.centerYAnchor.constraint(equalTo: guide.centerYAnchor),
        ])
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let insets = view.safeAreaInsets
        let text = "top \(Int(insets.top)) · bottom \(Int(insets.bottom)) · left \(Int(insets.left)) · right \(Int(insets.right))"
        if readout.text != text { readout.text = text }
    }

    private func setLabelsOutside(_ outsideOn: Bool) {
        NSLayoutConstraint.deactivate(outsideOn ? inside : outside)
        NSLayoutConstraint.activate(outsideOn ? outside : inside)
        UIView.animate(withDuration: 0.3) { self.view.layoutIfNeeded() }
    }

    private func marker(_ text: String) -> UIView {
        let label = UKLabel(text, style: .labelMedium, color: UKTheme.onPrimary)
        label.textAlignment = .center
        let box = UKPaddingView(label, insets: NSDirectionalEdgeInsets(top: 6, leading: 12, bottom: 6, trailing: 12))
        box.backgroundColor = UKTheme.primary
        return box
    }
}

// MARK: - LAY-13-inset

/// A list between a strip pinned under the navigation bar and a bar pinned to the keyboard.
/// The strip moves the screen's safe area with `additionalSafeAreaInsets`, so the list starts
/// clear of it and scrolls under it. The bar holds a field; while it is pinned to the keyboard's
/// layout guide, the keyboard pushes it up.
final class UKLAYInsetController: UKDemoController, UITableViewDataSource {
    private let table = UITableView(frame: .zero, style: .plain)
    private let strip = UIVisualEffectView(effect: UIBlurEffect(style: .systemChromeMaterial))
    private let bar = UIVisualEffectView(effect: UIBlurEffect(style: .systemChromeMaterial))
    private let barContent = UIStackView([], axis: .horizontal, spacing: 12, alignment: .center)
    private var toKeyboard: NSLayoutConstraint!
    private var toSafeArea: NSLayoutConstraint!

    init() {
        super.init(title: "additionalSafeAreaInsets", id: "LAY-13-inset")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        table.dataSource = self
        table.keyboardDismissMode = .interactive
        table.backgroundColor = UKTheme.background
        view.addSubview(table)
        table.pin(to: view)

        let toggle = UISwitch()
        toggle.accessibilityIdentifier = "LAY-13-inset-toggle"
        toggle.addAction(UIAction { [weak self, weak toggle] _ in
            self?.pinToKeyboard(!(toggle?.isOn ?? false))
        }, for: .valueChanged)
        let toggleRow = UKLAYControlRow("The bar ignores the keyboard", style: .bodySmall, control: toggle)
        strip.accessibilityIdentifier = "LAY-13-inset-top"
        // A bar over the content stops growing at a size that leaves the content room.
        strip.maximumContentSizeCategory = .accessibilityMedium
        strip.contentView.addSubview(toggleRow)
        toggleRow.pin(to: strip.contentView, insets: NSDirectionalEdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))

        let field = UITextField()
        field.borderStyle = .roundedRect
        field.placeholder = "A field pinned to the bottom"
        field.font = .preferredFont(forTextStyle: .body)
        field.adjustsFontForContentSizeCategory = true
        field.accessibilityIdentifier = "LAY-13-inset-field"
        field.addAction(UIAction { [weak field] _ in field?.resignFirstResponder() }, for: .editingDidEndOnExit)
        let done = ukButton("Done", style: .plain(), id: "LAY-13-inset-done") { [weak field] in field?.resignFirstResponder() }
        done.setContentHuggingPriority(.required, for: .horizontal)
        [field, done].forEach(barContent.addArrangedSubview)
        bar.accessibilityIdentifier = "LAY-13-inset-bottom"
        bar.maximumContentSizeCategory = .accessibilityMedium
        bar.contentView.addSubview(barContent)
        barContent.translatesAutoresizingMaskIntoConstraints = false

        for view in [strip, bar] {
            view.translatesAutoresizingMaskIntoConstraints = false
            self.view.addSubview(view)
        }
        let guide = view.safeAreaLayoutGuide
        toKeyboard = barContent.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor, constant: -10)
        toSafeArea = barContent.bottomAnchor.constraint(equalTo: view.layoutMarginsGuide.bottomAnchor, constant: -10)
        NSLayoutConstraint.activate([
            strip.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            strip.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            strip.bottomAnchor.constraint(equalTo: guide.topAnchor),
            bar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bar.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            barContent.topAnchor.constraint(equalTo: bar.contentView.topAnchor, constant: 10),
            barContent.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            barContent.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
            toKeyboard,
        ])
    }

    private func pinToKeyboard(_ pinned: Bool) {
        toKeyboard.isActive = pinned
        toSafeArea.isActive = !pinned
        UIView.animate(withDuration: 0.25) { self.view.layoutIfNeeded() }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let top = strip.bounds.height
        if top > 0, abs(additionalSafeAreaInsets.top - top) > 0.5 {
            additionalSafeAreaInsets.top = top
        }
        // The bar is not part of the safe area: the keyboard is not either, and the bar follows
        // it. The table makes room for the bar's height itself.
        let bottom = max(0, view.bounds.height - bar.frame.minY - view.safeAreaInsets.bottom)
        if abs(table.contentInset.bottom - bottom) > 0.5 {
            table.contentInset.bottom = bottom
            table.verticalScrollIndicatorInsets.bottom = bottom
        }
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        40
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "row") ?? UITableViewCell(style: .default, reuseIdentifier: "row")
        var content = cell.defaultContentConfiguration()
        content.text = "Row \(indexPath.row + 1)"
        cell.contentConfiguration = content
        cell.selectionStyle = .none
        cell.backgroundColor = .clear
        return cell
    }
}

// MARK: - LAY-13-adjust

/// A scroll view under the navigation bar, and the four ways it can take the safe area into its
/// content inset. With "never", the first rows sit under the bar.
final class UKLAYAdjustController: UKDemoController {
    private let scroll = UIScrollView()
    private let readout = UKReadout()
    private let panel = UIVisualEffectView(effect: UIBlurEffect(style: .systemChromeMaterial))
    private let behaviors: [(String, UIScrollView.ContentInsetAdjustmentBehavior)] = [
        ("automatic", .automatic), ("scrollableAxes", .scrollableAxes), ("never", .never), ("always", .always),
    ]

    init() {
        super.init(title: "contentInsetAdjustmentBehavior", id: "LAY-13-adjust")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        scroll.accessibilityIdentifier = "LAY-13-adjust-scroll"
        scroll.alwaysBounceVertical = true
        view.addSubview(scroll)
        scroll.pin(to: view)
        let rows = UIStackView((1...30).map { number -> UIView in
            let label = UKLabel("Row \(number)", style: .bodyMedium, color: UKTheme.onSurface)
            let box = UKPaddingView(label, insets: NSDirectionalEdgeInsets(top: 12, leading: 20, bottom: 12, trailing: 20))
            box.backgroundColor = number.isMultiple(of: 2) ? UKTheme.surfaceContainerLow : UKTheme.background
            return box
        }, spacing: 0)
        scroll.addSubview(rows)
        rows.pin(to: scroll.contentLayoutGuide)
        rows.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor).isActive = true

        let picker = UISegmentedControl(items: behaviors.map(\.0))
        picker.selectedSegmentIndex = 0
        picker.accessibilityIdentifier = "LAY-13-adjust-mode"
        picker.addAction(UIAction { [weak self, weak picker] _ in
            guard let self, let picker else { return }
            scroll.contentInsetAdjustmentBehavior = behaviors[picker.selectedSegmentIndex].1
            view.setNeedsLayout()
        }, for: .valueChanged)
        let column = UIStackView([picker, readout], spacing: 8)
        // A bar over the content stops growing at a size that leaves the content room.
        panel.maximumContentSizeCategory = .accessibilityMedium
        panel.contentView.addSubview(column)
        column.translatesAutoresizingMaskIntoConstraints = false
        panel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(panel)
        NSLayoutConstraint.activate([
            panel.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            panel.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            panel.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            column.topAnchor.constraint(equalTo: panel.contentView.topAnchor, constant: 12),
            column.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            column.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
            column.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -12),
        ])
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // The panel is not part of the safe area: the content inset makes room for it.
        let bottom = max(0, panel.frame.height - view.safeAreaInsets.bottom)
        if abs(scroll.contentInset.bottom - bottom) > 0.5 { scroll.contentInset.bottom = bottom }
        let adjusted = scroll.adjustedContentInset
        let text = "contentInset.bottom \(Int(bottom)) · adjustedContentInset: top \(Int(adjusted.top)), bottom \(Int(adjusted.bottom))"
        if readout.text != text { readout.text = text }
    }
}
