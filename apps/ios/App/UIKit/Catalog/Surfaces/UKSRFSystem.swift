import UIKit

// Rows SRF-53, SRF-54, SRF-55 and SRF-U02 of the Surfaces section: the surfaces the system
// draws for an app. Empty states, materials, glass and a background that extends under the
// safe area.

// MARK: - SRF-53

extension UKSurfacesSectionController {
    /// SRF-53: empty states. A `UIContentUnavailableView` lays out a symbol, a title, a line of
    /// text and buttons from a configuration; a controller shows one by itself over its content
    /// with `contentUnavailableConfiguration`.
    func emptyStates() -> UKElementRow {
        let row = UKElementRow(id: "SRF-53", title: "ContentUnavailableView")

        row.caption("A symbol, a title, a description and two buttons")
        let readout = UKReadout("taps: 0")
        var taps = 0
        let tapped = UIAction { _ in
            taps += 1
            readout.text = "taps: \(taps)"
        }
        var actions = UIContentUnavailableConfiguration.empty()
        actions.image = UIImage(systemName: "shippingbox")
        actions.text = "No orders yet"
        actions.secondaryText = "When you place an order, it shows up here."
        var start = UIButton.Configuration.borderedProminent()
        start.title = "Start shopping"
        actions.button = start
        actions.buttonProperties.primaryAction = tapped
        var find = UIButton.Configuration.plain()
        find.title = "Find a store"
        actions.secondaryButton = find
        actions.secondaryButtonProperties.primaryAction = tapped
        row.add(emptyBox(actions, buttonIDs: ["SRF-53-action", "SRF-53-secondary"]), fullWidth: true)
        row.add(readout)

        row.caption("A title and a symbol only")
        var saved = UIContentUnavailableConfiguration.empty()
        saved.image = UIImage(systemName: "heart")
        saved.text = "Nothing saved"
        row.add(emptyBox(saved), fullWidth: true)

        row.caption("The search configuration")
        row.add(emptyBox(.search()), fullWidth: true)

        row.caption("The search configuration with the words searched for")
        var velvet = UIContentUnavailableConfiguration.search()
        velvet.text = "No Results for “velvet”"
        row.add(emptyBox(velvet), fullWidth: true)

        row.caption("The loading configuration. Its spinner never stops, so it shows only while the switch is on.")
        let loading = emptyBox(.loading())
        loading.isHidden = true
        let toggle = UISwitch()
        toggle.accessibilityIdentifier = "SRF-53-loading"
        toggle.addAction(UIAction { [weak toggle] _ in
            loading.isHidden = !(toggle?.isOn ?? false)
        }, for: .valueChanged)
        let toggleRow = UKLAYControlRow("Loading", style: .bodyLarge, control: toggle)
        row.add(toggleRow, fullWidth: true)
        row.add(loading, fullWidth: true)

        row.caption("contentUnavailableConfiguration on a controller: empty the bag, and the controller shows its own empty state")
        let bag = UKSRFBagController()
        addChild(bag)
        bag.view.layer.cornerRadius = Radius.medium
        bag.view.layer.cornerCurve = .continuous
        bag.view.clipsToBounds = true
        bag.view.heightAnchor.constraint(equalToConstant: 240).isActive = true
        row.add(bag.view, fullWidth: true)
        bag.didMove(toParent: self)
        return row
    }

    private func emptyBox(_ configuration: UIContentUnavailableConfiguration, buttonIDs: [String] = []) -> UIView {
        let view = UKSRFEmptyView(configuration: configuration, buttonIDs: buttonIDs)
        view.backgroundColor = UKTheme.surfaceContainerLow
        view.layer.cornerRadius = Radius.medium
        view.layer.cornerCurve = .continuous
        return view
    }
}

/// A content unavailable view in a box that gives the view's buttons accessibility
/// identifiers: the configuration makes the buttons itself and has no place for one.
final class UKSRFEmptyView: UIView {
    private let buttonIDs: [String]

    init(configuration: UIContentUnavailableConfiguration, buttonIDs: [String]) {
        self.buttonIDs = buttonIDs
        super.init(frame: .zero)
        let empty = UIContentUnavailableView(configuration: configuration)
        addSubview(empty)
        empty.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard !buttonIDs.isEmpty else { return }
        var buttons: [UIButton] = []
        func find(_ view: UIView) {
            if let button = view as? UIButton { buttons.append(button) }
            view.subviews.forEach(find)
        }
        find(self)
        for (button, id) in zip(buttons, buttonIDs) where button.accessibilityIdentifier != id {
            button.accessibilityIdentifier = id
        }
    }
}

/// The controller of SRF-53's last sample: a bag of three items, and an empty state that the
/// controller puts over its content when the bag is empty.
final class UKSRFBagController: UIViewController {
    private let items = ["Linen Button Midi", "Gradient Aviators", "Canvas tote"]
    private var count = 3
    private let list = UIStackView([], spacing: 8)
    private let toggle = UIButton(configuration: .bordered())

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UKTheme.surfaceContainerLow
        view.accessibilityIdentifier = "SRF-53-controller"
        toggle.accessibilityIdentifier = "SRF-53-empty"
        toggle.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            count = count == 0 ? items.count : 0
            update()
        }, for: .primaryActionTriggered)
        let column = UIStackView([list, toggle], spacing: 16, alignment: .leading)
        view.addSubview(column)
        column.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            column.topAnchor.constraint(equalTo: view.topAnchor, constant: 16),
            column.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            column.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -16),
        ])
        update()
    }

    private func update() {
        list.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for item in items.prefix(count) {
            list.addArrangedSubview(UKLabel("• " + item, style: .bodyMedium, color: UKTheme.onSurface))
        }
        toggle.configuration?.title = count == 0 ? "Fill the bag" : "Empty the bag"
        setNeedsUpdateContentUnavailableConfiguration()
    }

    override func updateContentUnavailableConfiguration(using state: UIContentUnavailableConfigurationState) {
        guard count == 0 else {
            contentUnavailableConfiguration = nil
            return
        }
        var configuration = UIContentUnavailableConfiguration.empty()
        configuration.image = UIImage(systemName: "bag")
        configuration.text = "Your bag is empty"
        var fill = UIButton.Configuration.bordered()
        fill.title = "Fill the bag"
        configuration.button = fill
        configuration.buttonProperties.primaryAction = UIAction { [weak self] _ in
            guard let self else { return }
            count = items.count
            update()
        }
        contentUnavailableConfiguration = configuration
    }
}

// MARK: - SRF-54

extension UKSurfacesSectionController {
    /// SRF-54: materials. A `UIVisualEffectView` blurs what is behind it; the recorder cannot
    /// read the blur's pixels, only the effect's style. Vibrancy draws text and fills that take
    /// their color from the blur below them.
    func materials() -> UKElementRow {
        let row = UKElementRow(
            id: "SRF-54",
            title: "Materials",
            note: "A material blurs whatever is behind it. The picture behind these is made by the app from views."
        )
        let groups: [(String, UIUserInterfaceStyle, [(String, UIBlurEffect.Style)])] = [
            ("The five materials, which follow the theme", .unspecified, [
                ("systemUltraThinMaterial", .systemUltraThinMaterial), ("systemThinMaterial", .systemThinMaterial),
                ("systemMaterial", .systemMaterial), ("systemThickMaterial", .systemThickMaterial),
                ("systemChromeMaterial", .systemChromeMaterial),
            ]),
            ("Always light", .light, [
                ("systemUltraThinMaterialLight", .systemUltraThinMaterialLight), ("systemThinMaterialLight", .systemThinMaterialLight),
                ("systemMaterialLight", .systemMaterialLight), ("systemThickMaterialLight", .systemThickMaterialLight),
                ("systemChromeMaterialLight", .systemChromeMaterialLight),
            ]),
            ("Always dark", .dark, [
                ("systemUltraThinMaterialDark", .systemUltraThinMaterialDark), ("systemThinMaterialDark", .systemThinMaterialDark),
                ("systemMaterialDark", .systemMaterialDark), ("systemThickMaterialDark", .systemThickMaterialDark),
                ("systemChromeMaterialDark", .systemChromeMaterialDark),
            ]),
            ("The first styles: extraLight, light, dark, regular and prominent", .unspecified, [
                ("extraLight", .extraLight), ("light", .light), ("dark", .dark), ("regular", .regular), ("prominent", .prominent),
            ]),
        ]
        for (index, group) in groups.enumerated() {
            row.caption(group.0)
            let column = UIStackView([], spacing: 6)
            for (name, style) in group.2 {
                let effect = UIVisualEffectView(effect: UIBlurEffect(style: style))
                effect.overrideUserInterfaceStyle = group.1
                effect.layer.cornerRadius = Radius.small
                effect.layer.cornerCurve = .continuous
                effect.clipsToBounds = true
                let label = UILabel()
                label.text = name
                label.font = UIFontMetrics(forTextStyle: .subheadline).scaledFont(for: .systemFont(ofSize: 15, weight: .medium))
                label.adjustsFontForContentSizeCategory = true
                label.numberOfLines = 0
                effect.contentView.addSubview(label)
                label.pin(to: effect.contentView, insets: NSDirectionalEdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
                column.addArrangedSubview(effect)
            }
            let backdrop = onBackdrop(column)
            if index == 0 { backdrop.accessibilityIdentifier = "SRF-54-materials" }
            row.add(backdrop, fullWidth: true)
        }

        row.caption("Vibrancy on a material: the four label styles, and the fills")
        let blur = UIBlurEffect(style: .systemMaterial)
        let material = UIVisualEffectView(effect: blur)
        let labels = UIStackView([], axis: .horizontal, spacing: 8, distribution: .fillEqually)
        for (name, style) in [("label", UIVibrancyEffectStyle.label), ("secondary", .secondaryLabel), ("tertiary", .tertiaryLabel), ("quaternary", .quaternaryLabel)] {
            let vibrancy = UIVisualEffectView(effect: UIVibrancyEffect(blurEffect: blur, style: style))
            let label = UILabel()
            label.text = name
            label.font = UIFontMetrics(forTextStyle: .subheadline).scaledFont(for: .systemFont(ofSize: 15, weight: .semibold))
            label.adjustsFontForContentSizeCategory = true
            label.adjustsFontSizeToFitWidth = true
            label.minimumScaleFactor = 0.5
            label.textAlignment = .center
            vibrancy.contentView.addSubview(label)
            label.pin(to: vibrancy.contentView)
            labels.addArrangedSubview(vibrancy)
        }
        let fills = UIStackView([], axis: .horizontal, spacing: 8, distribution: .fillEqually)
        for style in [UIVibrancyEffectStyle.fill, .secondaryFill, .tertiaryFill, .separator] {
            let vibrancy = UIVisualEffectView(effect: UIVibrancyEffect(blurEffect: blur, style: style))
            let fill = UIView()
            fill.backgroundColor = .white
            fill.layer.cornerRadius = Radius.extraSmall
            vibrancy.contentView.addSubview(fill)
            fill.pin(to: vibrancy.contentView)
            vibrancy.heightAnchor.constraint(equalToConstant: 28).isActive = true
            fills.addArrangedSubview(vibrancy)
        }
        let vibrant = UIStackView([labels, fills], spacing: 12)
        material.contentView.addSubview(vibrant)
        vibrant.pin(to: material.contentView, insets: NSDirectionalEdgeInsets(top: 20, leading: 12, bottom: 20, trailing: 12))
        let vibrancyBackdrop = onBackdrop(material)
        vibrancyBackdrop.accessibilityIdentifier = "SRF-54-vibrancy"
        row.add(vibrancyBackdrop, fullWidth: true)
        return row
    }

    /// Puts a sample over the made-up picture, 12 points in from its edges.
    func onBackdrop(_ content: UIView, inset: CGFloat = 12) -> UIView {
        let box = UIView()
        box.layer.cornerRadius = Radius.medium
        box.layer.cornerCurve = .continuous
        box.clipsToBounds = true
        let backdrop = UKSRFBackdropView()
        box.addSubview(backdrop)
        backdrop.pin(to: box)
        box.addSubview(content)
        content.pin(to: box, insets: NSDirectionalEdgeInsets(top: inset, leading: inset, bottom: inset, trailing: inset))
        return box
    }
}

// MARK: - SRF-55

extension UKSurfacesSectionController {
    /// SRF-55: Liquid Glass, from iOS 26. A glass effect view bends and tints what is behind it,
    /// and glass views in one container merge when they come close.
    func liquidGlass() -> UKElementRow {
        let row = UKElementRow(
            id: "SRF-55",
            title: "Liquid Glass",
            note: "Glass bends and tints what is behind it, and reacts to a touch when it is interactive."
        )
        if #available(iOS 26, *) {
            glassSamples(in: row)
        } else {
            row.add(UKNeedsNewerSystem(version: "26"), fullWidth: true)
        }
        return row
    }

    @available(iOS 26, *)
    private func glassSamples(in row: UKElementRow) {
        row.caption("UIGlassEffect: regular, in a rounded rectangle, clear, tinted, interactive")
        let regular = UIGlassEffect(style: .regular)
        let tinted = UIGlassEffect(style: .regular)
        tinted.tintColor = UKTheme.accent
        let interactive = UIGlassEffect(style: .regular)
        interactive.isInteractive = true
        let samples: [(String, UIGlassEffect, Bool, String?)] = [
            ("Regular", regular, true, nil),
            ("In a rounded rectangle", UIGlassEffect(style: .regular), false, nil),
            ("Clear", UIGlassEffect(style: .clear), true, nil),
            ("Tinted", tinted, true, nil),
            ("Interactive: press it", interactive, true, "SRF-55-interactive"),
        ]
        let column = UIStackView([], spacing: 10, alignment: .center)
        for (text, effect, capsule, id) in samples {
            let glass = UIVisualEffectView(effect: effect)
            glass.cornerConfiguration = capsule ? .capsule() : .corners(radius: .fixed(12))
            glass.accessibilityIdentifier = id
            let label = UILabel()
            label.text = text
            label.font = UIFontMetrics(forTextStyle: .subheadline).scaledFont(for: .systemFont(ofSize: 15, weight: .semibold))
            label.adjustsFontForContentSizeCategory = true
            label.numberOfLines = 0
            label.textAlignment = .center
            glass.contentView.addSubview(label)
            label.pin(to: glass.contentView, insets: NSDirectionalEdgeInsets(top: 10, leading: 18, bottom: 10, trailing: 18))
            column.addArrangedSubview(glass)
        }
        let glassBox = onBackdrop(column, inset: 16)
        glassBox.accessibilityIdentifier = "SRF-55-glass"
        row.add(glassBox, fullWidth: true)

        row.caption("UIGlassContainerEffect: one shape splits into three and merges again")
        let morph = UKSRFGlassMorphView()
        let morphBox = onBackdrop(morph, inset: 0)
        morphBox.heightAnchor.constraint(equalToConstant: 110).isActive = true
        row.add(morphBox, fullWidth: true)
        let button = ukButton("Split", id: "SRF-55-morph") {}
        button.addAction(UIAction { [weak button, weak morph] _ in
            guard let morph else { return }
            morph.setSplit(!morph.isSplit)
            button?.configuration?.title = morph.isSplit ? "Merge" : "Split"
        }, for: .primaryActionTriggered)
        row.add(button)
    }
}

/// Three glass circles in one glass container. Merged, they sit on one spot and read as one
/// shape; split, they move apart, and the container draws the glass between them as they part.
@available(iOS 26, *)
final class UKSRFGlassMorphView: UIView {
    private let container: UIVisualEffectView
    private var circles: [UIVisualEffectView] = []
    private var icons: [UIImageView] = []
    private(set) var isSplit = false

    init() {
        let effect = UIGlassContainerEffect()
        effect.spacing = 24
        container = UIVisualEffectView(effect: effect)
        super.init(frame: .zero)
        addSubview(container)
        container.pin(to: self)
        for symbol in ["pencil", "eraser", "scissors"] {
            let circle = UIVisualEffectView(effect: UIGlassEffect(style: .regular))
            circle.cornerConfiguration = .capsule()
            let icon = UIImageView(image: UIImage(systemName: symbol, withConfiguration: UIImage.SymbolConfiguration(textStyle: .title2)))
            icon.contentMode = .center
            circle.contentView.addSubview(icon)
            icon.pin(to: circle.contentView)
            container.contentView.addSubview(circle)
            circles.append(circle)
            icons.append(icon)
        }
        // The first circle is drawn above the two that hide under it.
        container.contentView.bringSubviewToFront(circles[0])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func setSplit(_ split: Bool) {
        isSplit = split
        UIView.animate(withDuration: 0.6, delay: 0, usingSpringWithDamping: 0.7, initialSpringVelocity: 0) {
            self.place()
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        place()
    }

    private func place() {
        let side: CGFloat = 56
        let step = side + 24
        let rightToLeft = effectiveUserInterfaceLayoutDirection == .rightToLeft
        for (index, circle) in circles.enumerated() {
            let offset = isSplit ? CGFloat(index - 1) * step : 0
            circle.bounds = CGRect(x: 0, y: 0, width: side, height: side)
            circle.center = CGPoint(x: bounds.midX + (rightToLeft ? -offset : offset), y: bounds.midY)
            icons[index].alpha = isSplit || index == 0 ? 1 : 0
        }
    }
}

// MARK: - SRF-U02

extension UKSurfacesSectionController {
    /// SRF-U02: a background extension view, from iOS 26. It places its content inside the safe
    /// area and fills the insets around it with a mirrored, blurred copy, as the picture of a
    /// sidebar or an inspector does under the bars beside it.
    func backgroundExtension() -> UKElementRow {
        let row = UKElementRow(
            id: "SRF-U02",
            title: "A background extension",
            note: "The box below is a controller of its own with a safe area inset of 28 points at the top and 56 at the leading edge. The dashed line is its safe area."
        )
        if #available(iOS 26, *) {
            let child = UKSRFExtensionController()
            addChild(child)
            child.view.heightAnchor.constraint(equalToConstant: 200).isActive = true
            row.add(child.view, fullWidth: true)
            child.didMove(toParent: self)
            let toggle = UISwitch()
            toggle.isOn = true
            toggle.accessibilityIdentifier = "SRF-U02-toggle"
            toggle.addAction(UIAction { [weak toggle, weak child] _ in
                child?.setPlacesContent(toggle?.isOn ?? true)
            }, for: .valueChanged)
            row.add(UKLAYControlRow("automaticallyPlacesContentView", control: toggle), fullWidth: true)
        } else {
            row.add(UKNeedsNewerSystem(version: "26"), fullWidth: true)
        }
        return row
    }
}

/// The controller of SRF-U02: a picture in a background extension view, under a safe area of
/// the controller's own.
@available(iOS 26, *)
final class UKSRFExtensionController: UIViewController {
    private let extensionView = UIBackgroundExtensionView()
    private let outline = CAShapeLayer()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UKTheme.surfaceContainerLow
        view.layer.cornerRadius = Radius.medium
        view.layer.cornerCurve = .continuous
        view.clipsToBounds = true
        view.accessibilityIdentifier = "SRF-U02-extension"
        // Only the controller's own inset: the box keeps the same safe area wherever the page
        // scrolls it.
        viewRespectsSystemMinimumLayoutMargins = false
        additionalSafeAreaInsets = leadingInsets()
        extensionView.contentView = UKSRFBackdropView()
        view.addSubview(extensionView)
        extensionView.pin(to: view)
        outline.fillColor = nil
        outline.lineWidth = 1
        outline.lineDashPattern = [4, 3]
        view.layer.addSublayer(outline)
    }

    func setPlacesContent(_ places: Bool) {
        extensionView.automaticallyPlacesContentView = places
        if !places {
            extensionView.contentView?.frame = extensionView.bounds
        }
        view.setNeedsLayout()
    }

    /// 28 points at the top and 56 at the leading edge, which is on the right in a
    /// right-to-left layout.
    private func leadingInsets() -> UIEdgeInsets {
        view.effectiveUserInterfaceLayoutDirection == .rightToLeft
            ? UIEdgeInsets(top: 28, left: 0, bottom: 0, right: 56)
            : UIEdgeInsets(top: 28, left: 56, bottom: 0, right: 0)
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        let insets = leadingInsets()
        if additionalSafeAreaInsets != insets { additionalSafeAreaInsets = insets }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let safe = view.bounds.inset(by: additionalSafeAreaInsets)
        outline.frame = view.bounds
        outline.path = UIBezierPath(rect: safe.insetBy(dx: 0.5, dy: 0.5)).cgPath
        outline.strokeColor = UIColor.white.cgColor
        if !extensionView.automaticallyPlacesContentView {
            extensionView.contentView?.frame = extensionView.bounds
        }
    }
}
