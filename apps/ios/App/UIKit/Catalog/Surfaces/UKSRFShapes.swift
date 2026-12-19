import UIKit

// Rows SRF-01, SRF-05, SRF-08 and SRF-11 of the Surfaces section: shapes, lines, symbols and
// dimming, drawn by layers and image views.

// MARK: - SRF-01

extension UKSurfacesSectionController {
    /// SRF-01: backgrounds in shapes. Every shape here is the view's own layer: its
    /// `cornerRadius`, `cornerCurve`, `maskedCorners`, border and shadow, which the recorder reads
    /// from the layer as it reads a background color.
    func shapedBackgrounds() -> UKElementRow {
        let row = UKElementRow(id: "SRF-01", title: "A background in a shape")

        row.caption("A color in a rounded rectangle")
        let filled = UKSRFCard("Filled")
        filled.backgroundColor = UKTheme.surfaceContainerHigh
        filled.layer.cornerRadius = Radius.medium
        filled.layer.cornerCurve = .continuous
        row.add(filled, fullWidth: true)

        row.caption("With a border")
        let outlined = UKSRFCard("Outlined")
        outlined.backgroundColor = UKTheme.background
        outlined.layer.cornerRadius = Radius.medium
        outlined.layer.cornerCurve = .continuous
        outlined.layer.borderWidth = 1
        outlined.borderColor = UKTheme.outline
        row.add(outlined, fullWidth: true)

        row.caption("With a shadow")
        let raised = UKSRFCard("Raised")
        raised.backgroundColor = UKTheme.surfaceContainerLowest
        raised.layer.cornerRadius = Radius.medium
        raised.layer.cornerCurve = .continuous
        raised.shadowColor = .black
        raised.layer.shadowOpacity = 0.18
        raised.layer.shadowRadius = 8
        raised.layer.shadowOffset = CGSize(width: 0, height: 4)
        row.add(raised, fullWidth: true)
        row.content.setCustomSpacing(12, after: raised)

        row.caption("A gradient in a capsule, and a color in a circle")
        let capsule = UKSRFGradientView([UKTheme.accent, UKTheme.primary])
        capsule.isCapsule = true
        let capsuleLabel = UKLabel("Capsule", style: .labelLarge, color: UKTheme.onAccent, lines: 1)
        capsule.addSubview(capsuleLabel)
        capsuleLabel.pin(to: capsule, insets: NSDirectionalEdgeInsets(top: 10, leading: 20, bottom: 10, trailing: 20))
        let circle = UIView()
        circle.backgroundColor = UKTheme.primary
        circle.layer.cornerRadius = 22
        let number = UKLabel("42", style: .labelLarge, color: UKTheme.onPrimary, lines: 1)
        number.textAlignment = .center
        circle.addSubview(number)
        number.pin(to: circle)
        NSLayoutConstraint.activate([
            circle.widthAnchor.constraint(equalToConstant: 44),
            circle.heightAnchor.constraint(equalToConstant: 44),
        ])
        row.add(UIStackView([capsule, circle], axis: .horizontal, spacing: 12, alignment: .center))

        row.caption("cornerCurve: circular, and continuous")
        row.add(UIStackView([
            square(curve: .circular, text: "circular"),
            square(curve: .continuous, text: "continuous"),
        ], axis: .horizontal, spacing: 12))

        row.caption("maskedCorners: the top corners only, and two opposite corners")
        let top = square(curve: .continuous, text: "top")
        top.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        let opposite = square(curve: .continuous, text: "opposite")
        opposite.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMaxYCorner]
        row.add(UIStackView([top, opposite], axis: .horizontal, spacing: 12))

        row.caption("UICornerConfiguration: a capsule, and corners concentric with their container")
        if #available(iOS 26, *) {
            row.add(cornerConfigurations())
        } else {
            row.add(UKNeedsNewerSystem(version: "26"), fullWidth: true)
        }

        row.caption("As a button")
        let readout = UKReadout("taps: 0")
        var taps = 0
        let button = UKSRFCardButton("Tap the card")
        button.accessibilityIdentifier = "SRF-01-button"
        button.addAction(UIAction { _ in
            taps += 1
            readout.text = "taps: \(taps)"
        }, for: .primaryActionTriggered)
        row.add(button, fullWidth: true)
        row.add(readout)
        return row
    }

    private func square(curve: CALayerCornerCurve, text: String) -> UIView {
        let square = UIView()
        square.backgroundColor = UKTheme.accentContainer
        square.layer.cornerRadius = 28
        square.layer.cornerCurve = curve
        let label = UKLabel(text, style: .labelSmall, color: UKTheme.onAccentContainer, lines: 1)
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.6
        square.addSubview(label)
        label.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            square.widthAnchor.constraint(equalToConstant: 88),
            square.heightAnchor.constraint(equalToConstant: 88),
            label.centerYAnchor.constraint(equalTo: square.centerYAnchor),
            label.leadingAnchor.constraint(equalTo: square.leadingAnchor, constant: 6),
            label.trailingAnchor.constraint(equalTo: square.trailingAnchor, constant: -6),
        ])
        return square
    }

    @available(iOS 26, *)
    private func cornerConfigurations() -> UIView {
        let capsule = UIView()
        capsule.backgroundColor = UKTheme.primary
        capsule.cornerConfiguration = .capsule()
        let capsuleLabel = UKLabel("capsule()", style: .labelMedium, color: UKTheme.onPrimary, lines: 1)
        capsule.addSubview(capsuleLabel)
        capsuleLabel.pin(to: capsule, insets: NSDirectionalEdgeInsets(top: 12, leading: 18, bottom: 12, trailing: 18))

        let outer = UIView()
        outer.backgroundColor = UKTheme.surfaceContainerHighest
        outer.cornerConfiguration = .corners(radius: .fixed(28))
        let inner = UIView()
        inner.backgroundColor = UKTheme.accent
        inner.cornerConfiguration = .corners(radius: .containerConcentric(minimum: 4))
        outer.addSubview(inner)
        inner.pin(to: outer, insets: NSDirectionalEdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
        let innerLabel = UKLabel("concentric", style: .labelMedium, color: UKTheme.onAccent, lines: 1)
        inner.addSubview(innerLabel)
        innerLabel.pin(to: inner, insets: NSDirectionalEdgeInsets(top: 14, leading: 14, bottom: 14, trailing: 14))
        return UIStackView([capsule, outer], axis: .horizontal, spacing: 12, alignment: .center)
    }
}

/// A title and a line of text on a background: the content of SRF-01's shapes.
final class UKSRFCard: UKSRFLayerView {
    init(_ title: String) {
        super.init(frame: .zero)
        let column = UIStackView([
            UKLabel(title, style: .titleMedium, color: UKTheme.onSurface),
            UKLabel("A title and a line of text on a background.", style: .bodyMedium, color: UKTheme.onSurfaceVariant),
        ], spacing: 4)
        column.isUserInteractionEnabled = false
        addSubview(column)
        column.pin(to: self, insets: NSDirectionalEdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// SRF-01's card as a button: a control that shrinks a little while it is held.
final class UKSRFCardButton: UKPressableControl {
    init(_ title: String) {
        super.init(frame: .zero)
        let card = UKSRFCard(title)
        card.backgroundColor = UKTheme.accentContainer
        card.layer.cornerRadius = Radius.medium
        card.layer.cornerCurve = .continuous
        card.isUserInteractionEnabled = false
        addSubview(card)
        card.pin(to: self)
        isAccessibilityElement = true
        accessibilityLabel = title
        accessibilityTraits = .button
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

// MARK: - SRF-05

extension UKSurfacesSectionController {
    /// SRF-05: dividers. UIKit has no divider view: a line is a view one pixel high, and a
    /// table draws its own separators, set with `separatorStyle`, `separatorColor` and
    /// `separatorInset`.
    func dividers() -> UKElementRow {
        let row = UKElementRow(id: "SRF-05", title: "Divider")
        row.caption("Horizontal")
        row.add(UKLabel("Above", style: .bodyLarge))
        row.add(hairline(), fullWidth: true)
        row.add(UKLabel("Below", style: .bodyLarge))

        row.caption("Vertical, in a row")
        let parts = UIStackView([], axis: .horizontal, spacing: 16, alignment: .fill)
        for (index, text) in ["Size M", "Oat", "In stock"].enumerated() {
            if index > 0 {
                let line = UIView()
                line.backgroundColor = .separator
                line.widthAnchor.constraint(equalToConstant: 1 / UIScreen.main.scale).isActive = true
                parts.addArrangedSubview(line)
            }
            parts.addArrangedSubview(UKLabel(text, style: .bodyLarge, lines: 1))
        }
        row.add(parts)

        row.caption("Tinted")
        row.add(hairline(color: UKTheme.accent), fullWidth: true)
        row.caption("Thicker: 4 points high")
        row.add(hairline(color: UKTheme.primary, height: 4), fullWidth: true)

        row.caption("A table's separators: separatorInset of 0, the default and 60 points, in the accent color")
        let insets: [(String, UIEdgeInsets?)] = [
            ("separatorInset 0", UIEdgeInsets.zero),
            ("The default inset", nil),
            ("separatorInset 60", UIEdgeInsets(top: 0, left: 60, bottom: 0, right: 0)),
            ("The last row", nil),
        ]
        let insetCells = insets.map { text, inset in
            let cell = UKSRFStaticTable.cell(text)
            if let inset { cell.separatorInset = inset }
            return cell
        }
        let insetTable = UKSRFStaticTable(style: .plain, sections: [.init(cells: insetCells)])
        insetTable.separatorColor = UKTheme.accent
        insetTable.accessibilityIdentifier = "SRF-05-insets"
        row.add(UKEmbedded(insetTable), fullWidth: true)

        row.caption("separatorStyle none: rows with no lines")
        let noneTable = UKSRFStaticTable(style: .plain, sections: [.init(cells: ["Linen", "Wool", "Cotton"].map { UKSRFStaticTable.cell($0) })])
        noneTable.separatorStyle = .none
        noneTable.accessibilityIdentifier = "SRF-05-none"
        row.add(UKEmbedded(noneTable), fullWidth: true)
        return row
    }

    private func hairline(color: UIColor = .separator, height: CGFloat? = nil) -> UIView {
        let line = UIView()
        line.backgroundColor = color
        line.heightAnchor.constraint(equalToConstant: height ?? 1 / UIScreen.main.scale).isActive = true
        return line
    }
}

// MARK: - SRF-08

extension UKSurfacesSectionController {
    /// SRF-08: SF Symbols in image views. A symbol is an image the system draws from a font, so
    /// its size, weight and colors are settings of `UIImage.SymbolConfiguration`, not pixels.
    func symbols() -> UKElementRow {
        let row = UKElementRow(id: "SRF-08", title: "Image(systemName:)")

        row.caption("scale: small, medium, large")
        row.add(symbolRow(["bag", "bag", "bag"], configurations: [
            .init(scale: .small), .init(scale: .medium), .init(scale: .large),
        ]))

        row.caption("The nine weights")
        let weights: [(String, UIImage.SymbolWeight)] = [
            ("ultraLight", .ultraLight), ("thin", .thin), ("light", .light), ("regular", .regular), ("medium", .medium),
            ("semibold", .semibold), ("bold", .bold), ("heavy", .heavy), ("black", .black),
        ]
        let weightRow = symbolRow(Array(repeating: "heart.circle", count: 9), configurations: weights.map {
            UIImage.SymbolConfiguration(textStyle: .title2).applying(UIImage.SymbolConfiguration(weight: $0.1))
        }, spacing: 10)
        for (view, weight) in zip(weightRow.arrangedSubviews, weights) {
            view.accessibilityLabel = weight.0
        }
        // In a flow, so the symbols wrap when the text size makes them wider than the row.
        row.add(UKLAYFlowView(weightRow.arrangedSubviews, spacing: 10), fullWidth: true)

        row.caption("Sized by a text style, and by a point size of 48")
        let sized = symbolRow(Array(repeating: "shippingbox", count: 4), configurations: [
            .init(textStyle: .caption1), .init(textStyle: .body), .init(textStyle: .title1), .init(pointSize: 48),
        ])
        sized.alignment = .lastBaseline
        row.add(sized)

        row.caption("Variants by name: bell, bell.fill, bell.circle, bell.circle.fill, bell.slash")
        let bells = symbolRow(["bell", "bell.fill", "bell.circle", "bell.circle.fill", "bell.slash"], configurations: Array(repeating: .init(textStyle: .title2), count: 5))
        row.add(UKLAYFlowView(bells.arrangedSubviews, spacing: 16), fullWidth: true)

        row.caption("Rendering: monochrome, hierarchical, palette, multicolor")
        let large = UIImage.SymbolConfiguration(textStyle: .largeTitle)
        let rendering = symbolRow(Array(repeating: "cloud.sun.rain.fill", count: 4), configurations: [
            large,
            large.applying(UIImage.SymbolConfiguration(hierarchicalColor: UKTheme.primary)),
            large.applying(UIImage.SymbolConfiguration(paletteColors: [UKTheme.onSurfaceVariant, UKTheme.accent, .systemBlue])),
            large.applying(UIImage.SymbolConfiguration.preferringMulticolor()),
        ])
        rendering.arrangedSubviews.forEach { $0.tintColor = UKTheme.primary }
        row.add(UKLAYFlowView(rendering.arrangedSubviews, spacing: 16), fullWidth: true)

        row.caption("renderingMode: alwaysTemplate takes the tint, alwaysOriginal keeps the symbol's own colors")
        let template = UIImageView(image: UIImage(systemName: "flag.checkered.2.crossed", withConfiguration: large)?.withRenderingMode(.alwaysTemplate))
        template.tintColor = UKTheme.accent
        let original = UIImageView(image: UIImage(systemName: "flag.checkered.2.crossed", withConfiguration: large.applying(UIImage.SymbolConfiguration.preferringMulticolor()))?.withRenderingMode(.alwaysOriginal))
        original.tintColor = UKTheme.accent
        row.add(UIStackView([template, original], axis: .horizontal, spacing: 16))

        row.caption("A variable value")
        let names = ["wifi", "speaker.wave.3.fill", "chart.bar.fill"]
        let variable = UIStackView([], axis: .horizontal, spacing: 16)
        let views = names.map { _ in UIImageView() }
        views.forEach(variable.addArrangedSubview)
        func show(_ value: Double) {
            for (view, name) in zip(views, names) {
                view.image = UIImage(systemName: name, variableValue: value, configuration: large)
            }
        }
        show(0.6)
        row.add(variable)
        let slider = UISlider()
        slider.value = 0.6
        slider.accessibilityIdentifier = "SRF-08-value"
        slider.addAction(UIAction { [weak slider] _ in show(Double(slider?.value ?? 0)) }, for: .valueChanged)
        row.add(slider, fullWidth: true)

        row.caption("A custom symbol from the asset catalog, sized and colored as the system's are")
        let custom = symbolRow(Array(repeating: "", count: 3), configurations: [
            .init(textStyle: .body), .init(textStyle: .title1), .init(textStyle: .largeTitle),
        ], named: "shop.tshirt")
        custom.alignment = .lastBaseline
        custom.arrangedSubviews.last?.tintColor = UKTheme.accent
        let labelled = UIStackView([
            UIImageView(image: UIImage(named: "shop.tshirt", in: nil, with: UIImage.SymbolConfiguration(textStyle: .body))),
            UKLabel("In a label", style: .bodyLarge, lines: 1),
        ], axis: .horizontal, spacing: 6, alignment: .center)
        custom.addArrangedSubview(labelled)
        custom.accessibilityIdentifier = "SRF-08-custom"
        row.add(custom)
        return row
    }

    /// A row of image views, one for each symbol and configuration. With `named`, every image is
    /// that custom symbol from the asset catalog.
    private func symbolRow(
        _ symbols: [String],
        configurations: [UIImage.SymbolConfiguration],
        spacing: CGFloat = 16,
        named: String? = nil
    ) -> UIStackView {
        let views = zip(symbols, configurations).map { symbol, configuration in
            let image = named.flatMap { UIImage(named: $0, in: nil, with: configuration) }
                ?? UIImage(systemName: symbol, withConfiguration: configuration)
            let view = UIImageView(image: image)
            view.setContentHuggingPriority(.required, for: .horizontal)
            return view as UIView
        }
        return UIStackView(views, axis: .horizontal, spacing: spacing, alignment: .center)
    }
}

// MARK: - SRF-11

extension UKSurfacesSectionController {
    /// SRF-11: dimming. The system dims the page behind a sheet; the app dims with a black view
    /// that is partly see-through, which the recorder must draw with its alpha.
    func dimmedLayers() -> UKElementRow {
        let row = UKElementRow(id: "SRF-11", title: "A dimmed layer")

        row.caption("The system's dimming behind a sheet")
        row.add(ukButton("Open a sheet", id: "SRF-11-sheet") { [weak self] in
            self?.present(UKSRFSheetController(), animated: true)
        })

        row.caption("A black view at 40% over a block of content, and over a picture")
        let content = UKSRFCard("Under the dimming")
        content.backgroundColor = UKTheme.surfaceContainerHigh
        content.layer.cornerRadius = Radius.medium
        content.clipsToBounds = true
        let picture = UKSRFBackdropView()
        picture.layer.cornerRadius = Radius.medium
        picture.heightAnchor.constraint(equalToConstant: 120).isActive = true
        for (base, id) in [(content as UIView, "SRF-11-over-content"), (picture, "SRF-11-over-picture")] {
            let dim = UIView()
            dim.backgroundColor = UIColor.black.withAlphaComponent(0.4)
            dim.accessibilityIdentifier = id
            base.addSubview(dim)
            dim.pin(to: base)
            row.add(base, fullWidth: true)
        }

        row.caption("A scrim the app draws: a half-clear black layer over the page")
        row.add(ukButton("Show the scrim", id: "SRF-11-scrim") { [weak self] in
            self?.showScrim()
        })
        return row
    }

    /// The layer SRF-11 puts over the page: black at 50%, with a card in the middle. A tap
    /// anywhere takes it away. The navigation bar's buttons stay above it, as they do in an app
    /// that dims its own screen this way.
    private func showScrim() {
        let scrim = UIControl()
        scrim.backgroundColor = UIColor.black.withAlphaComponent(0.5)
        scrim.accessibilityIdentifier = "SRF-11-scrim-layer"
        scrim.alpha = 0
        let spinner = UIActivityIndicatorView(style: .medium)
        spinner.startAnimating()
        let card = UIStackView([
            spinner,
            UKLabel("Working…", style: .titleMedium, color: UKTheme.onSurface),
            UKLabel("Tap anywhere to close", style: .bodySmall, color: UKTheme.onSurfaceVariant),
        ], spacing: 8, alignment: .center)
        card.isLayoutMarginsRelativeArrangement = true
        card.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 24, leading: 24, bottom: 24, trailing: 24)
        card.backgroundColor = UKTheme.surfaceContainerLowest
        card.layer.cornerRadius = Radius.large
        card.layer.cornerCurve = .continuous
        card.isUserInteractionEnabled = false
        card.translatesAutoresizingMaskIntoConstraints = false
        scrim.addSubview(card)
        view.addSubview(scrim)
        scrim.pin(to: view)
        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: scrim.centerXAnchor),
            card.centerYAnchor.constraint(equalTo: scrim.centerYAnchor),
            card.widthAnchor.constraint(lessThanOrEqualTo: scrim.widthAnchor, constant: -48),
        ])
        scrim.addAction(UIAction { [weak scrim] _ in
            UIView.animate(withDuration: 0.2, animations: { scrim?.alpha = 0 }, completion: { _ in scrim?.removeFromSuperview() })
        }, for: .touchUpInside)
        UIView.animate(withDuration: 0.2) { scrim.alpha = 1 }
    }
}

/// The sheet of SRF-11, 220 points high, over a page the system dims.
final class UKSRFSheetController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UKTheme.background
        view.tintColor = .systemBlue
        view.accessibilityIdentifier = "SRF-11-sheet-screen"
        let title = UKLabel("A sheet", style: .titleLarge, color: UKTheme.onSurface)
        let text = UKLabel("The page behind it is dimmed by the system.", style: .bodyMedium, color: .secondaryLabel)
        text.textAlignment = .center
        let close = ukButton("Close", style: .borderedProminent(), id: "SRF-11-sheet-close") { [weak self] in
            self?.dismiss(animated: true)
        }
        let column = UIStackView([title, text, close], spacing: 12, alignment: .center)
        view.addSubview(column)
        column.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            column.topAnchor.constraint(equalTo: view.topAnchor, constant: 24),
            column.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            column.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
        ])
    }

    init() {
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .pageSheet
        if let sheet = sheetPresentationController {
            sheet.detents = [.custom(identifier: .init("SRF-11-height")) { _ in 220 }]
            sheet.prefersGrabberVisible = true
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}
