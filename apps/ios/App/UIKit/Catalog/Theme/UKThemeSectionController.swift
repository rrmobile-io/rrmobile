import SwiftUI
import UIKit

/// The UIKit catalog's section "Theme and conditions" (THM): the conditions under which every
/// other screen is drawn. The system's design, light and dark, the tint, the text size, the
/// layout direction, the window's size, the app's lifecycle, VoiceOver, the accessibility display
/// settings, the locale, and traits set for part of a screen. Each row shows the value in force
/// and samples that follow it.
///
/// Rows THM-01 to THM-52 mirror the SwiftUI section's rows; THM-U01 is UIKit only. The recorder
/// must draw each sample as the screen shows it under these conditions. SwiftUI is imported only
/// for `DynamicTypeSize`, the type of the app's text size setting.
final class UKThemeSectionController: UKSectionController, UKCatalogSection {
    static let code = "THM"
    static let title = "Theme and conditions"
    static let elementCount = 10
    static let built = true

    /// Observers of the app's settings, and of the scene and accessibility notifications, that
    /// the rows keep while the section shows.
    var keep: [AnyObject] = []
    /// What the section passes on to row THM-05 when the window changes its size.
    var windowWillChange: ((CGSize) -> Void)?

    required init() {
        super.init(title: Self.title, code: Self.code)
    }

    override func buildRows() {
        add(designRow())
        add(schemeAndTintRow())
        add(textSizeRow())
        add(directionRow())
        add(windowSizeRow())
        add(lifecycleRow())
        add(voiceOverRow())
        add(displaySettingsRow())
        add(localeRow())
        add(traitOverridesRow())
    }

    override func viewWillTransition(to size: CGSize, with coordinator: any UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        windowWillChange?(size)
    }

    // MARK: - THM-01

    /// The design the system draws: Liquid Glass from iOS 26, unless the app keeps the older
    /// look. The same controls look different under each, and a replay must show the one in force.
    private func designRow() -> UKElementRow {
        let row = UKElementRow(
            id: "THM-01",
            title: "Liquid Glass or the older look",
            note: "The system picks the design it draws: Liquid Glass from iOS 26, the older look before. An app cannot switch while it runs. An app can keep the older look on iOS 26 with the Info.plist key UIDesignRequiresCompatibility, which this app does not set."
        )
        let keepsOlderLook = Bundle.main.object(forInfoDictionaryKey: "UIDesignRequiresCompatibility") as? Bool ?? false
        let look: String
        if #available(iOS 26, *), !keepsOlderLook {
            look = "Liquid Glass"
        } else {
            look = "the older look"
        }
        let lookReadout = UKReadout("iOS \(UIDevice.current.systemVersion): \(look)")
        lookReadout.accessibilityIdentifier = "THM-01-look"
        row.add(lookReadout)
        row.add(UKReadout("UIDesignRequiresCompatibility: \(keepsOlderLook ? "yes" : "not set")"))
        row.caption("System controls, which differ most between the two looks")

        var buttons: [UIView] = [
            ukButton("Bordered", style: .bordered()) {},
            ukButton("Prominent", style: .borderedProminent()) {},
        ]
        if #available(iOS 26, *) {
            buttons.append(ukButton("Glass", style: .glass()) {})
        }
        let toggle = UKOVLToggleRow("A switch", isOn: true, id: "THM-01-switch") { _ in }
        let slider = UISlider()
        slider.value = 0.5
        slider.accessibilityIdentifier = "THM-01-slider"
        let segments = UISegmentedControl(items: ["One", "Two", "Three"])
        segments.selectedSegmentIndex = 0
        segments.accessibilityIdentifier = "THM-01-segments"
        let column = UIStackView([UKOVLFlowRow(buttons), toggle, slider, segments], spacing: 12)
        row.add(UKOVLBox(column), fullWidth: true)
        return row
    }

    // MARK: - THM-02

    /// The colour scheme for the whole app and for one box, and the tint of one box. Every
    /// colour on the screen changes with the scheme, and a replay must change with it.
    private func schemeAndTintRow() -> UKElementRow {
        let row = UKElementRow(
            id: "THM-02",
            title: "Light, dark, tint",
            note: "Both change while the app runs. The theme is for the whole window, and the settings panel has the same switch. overrideUserInterfaceStyle and tintColor here are for one box each."
        )
        row.caption("overrideUserInterfaceStyle of the window")
        let theme = UISegmentedControl(items: ThemeMode.allCases.map(\.rawValue))
        theme.accessibilityIdentifier = "THM-02-theme"
        theme.addAction(UIAction { [weak theme] _ in
            guard let theme else { return }
            let mode = ThemeMode.allCases[theme.selectedSegmentIndex]
            if AppSettings.shared.themeMode != mode { AppSettings.shared.themeMode = mode }
        }, for: .valueChanged)
        keep.append(UKObserver { [weak theme] in
            theme?.selectedSegmentIndex = ThemeMode.allCases.firstIndex(of: AppSettings.shared.themeMode) ?? 0
        })
        row.add(theme, fullWidth: true)
        row.add(UKTHMTraitReadout([UITraitUserInterfaceStyle.self], id: "THM-02-scheme") { view in
            "userInterfaceStyle of this screen: \(view.traitCollection.userInterfaceStyle == .dark ? "dark" : "light")"
        })

        row.caption("Six of the app's colours in this style")
        let colors: [(String, UIColor)] = [
            ("background", UKTheme.background),
            ("surfaceContainer", UKTheme.surfaceContainer),
            ("primary", UKTheme.primary),
            ("accent", UKTheme.accent),
            ("accentContainer", UKTheme.accentContainer),
            ("error", UKTheme.error),
        ]
        row.add(UKOVLFlowRow(colors.map { Self.swatch($0.0, $0.1) }), fullWidth: true)

        row.caption("A box forced light and a box forced dark, whatever the theme")
        let light = Self.styledBox("Forced light", style: .light)
        let dark = Self.styledBox("Forced dark", style: .dark)
        light.accessibilityIdentifier = "THM-02-light"
        dark.accessibilityIdentifier = "THM-02-dark"
        row.add(UIStackView([light, dark], axis: .horizontal, spacing: 8, distribution: .fillEqually), fullWidth: true)

        row.caption("tintColor of one box, and tintAdjustmentMode")
        let tints: [(String, UIColor)] = [("Blue", .systemBlue), ("Orange", .systemOrange), ("Green", .systemGreen), ("Pink", .systemPink)]
        let tintPicker = UISegmentedControl(items: tints.map(\.0))
        tintPicker.selectedSegmentIndex = 1
        tintPicker.accessibilityIdentifier = "THM-02-tint"
        row.add(tintPicker, fullWidth: true)

        let toggle = UKOVLToggleRow("A switch", isOn: true) { _ in }
        let slider = UISlider()
        slider.value = 0.6
        let progress = UIProgressView(progressViewStyle: .default)
        progress.progress = 0.6
        slider.addAction(UIAction { [weak slider, weak progress] _ in progress?.progress = slider?.value ?? 0 }, for: .valueChanged)
        let buttons = UKOVLFlowRow([
            ukButton("Prominent", style: .borderedProminent()) {},
            ukButton("Bordered", style: .bordered()) {},
            ukButton("Plain text", style: .plain()) {},
        ])
        let tinted = UKOVLBox(UIStackView([buttons, toggle, slider, progress], spacing: 12))
        tinted.accessibilityIdentifier = "THM-02-tinted"
        let applyTint = { [weak tinted, weak toggle, weak tintPicker] in
            guard let tintPicker else { return }
            let color = tints[tintPicker.selectedSegmentIndex].1
            tinted?.tintColor = color
            // A switch takes its colour from onTintColor, not from the tint.
            toggle?.toggle.onTintColor = color
        }
        tintPicker.addAction(UIAction { _ in applyTint() }, for: .valueChanged)
        applyTint()
        let dim = UKOVLToggleRow("Dim the tint (tintAdjustmentMode dimmed)", isOn: false, id: "THM-02-dim") { [weak tinted] on in
            tinted?.tintAdjustmentMode = on ? .dimmed : .automatic
        }
        row.add(tinted, fullWidth: true)
        row.add(dim, fullWidth: true)
        return row
    }

    private static func swatch(_ name: String, _ color: UIColor) -> UIView {
        let box = UIView()
        box.backgroundColor = color
        box.layer.cornerRadius = Radius.extraSmall
        box.layer.cornerCurve = .continuous
        box.layer.borderWidth = 1
        box.registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: UIView, _: UITraitCollection) in
            view.layer.borderColor = UKTheme.outlineVariant.resolvedColor(with: view.traitCollection).cgColor
        }
        box.layer.borderColor = UKTheme.outlineVariant.cgColor
        box.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            box.widthAnchor.constraint(equalToConstant: 104),
            box.heightAnchor.constraint(equalToConstant: 40),
        ])
        let label = UKLabel(name, style: .labelSmall, color: UKTheme.onSurfaceVariant)
        let stack = UIStackView([box, label], spacing: 4, alignment: .leading)
        stack.widthAnchor.constraint(equalToConstant: 104).isActive = true
        return stack
    }

    /// A box with `overrideUserInterfaceStyle`: its colours, and those of everything in it,
    /// are those of one style.
    private static func styledBox(_ title: String, style: UIUserInterfaceStyle) -> UIView {
        let label = UKLabel(title, style: .titleSmall)
        let detail = UKLabel("Theme colours resolve for this box's style.", style: .bodySmall, color: UKTheme.onSurfaceVariant)
        let toggle = UISwitch()
        toggle.isOn = true
        let box = UKOVLBox(UIStackView([label, detail, toggle], spacing: 8, alignment: .leading))
        box.overrideUserInterfaceStyle = style
        return box
    }

    // MARK: - THM-03

    /// The text size: the phone's or the one the app forces. Every text and many sizes change
    /// with it, and the recorder must read the sizes in force.
    private func textSizeRow() -> UKElementRow {
        let row = UKElementRow(
            id: "THM-03",
            title: "Text size",
            note: "The phone's text size has twelve steps, the last five for accessibility. The app can also force one, here and in the settings panel; the UIKit side sets it on the window's traitOverrides."
        )
        row.add(UKTHMTraitReadout([UITraitPreferredContentSizeCategory.self], id: "THM-03-size") { view in
            let category = view.traitCollection.preferredContentSizeCategory
            return "preferredContentSizeCategory: \(DynamicTypeSize(category)?.label ?? category.rawValue)"
        })
        let picker = UIButton(configuration: .bordered())
        picker.accessibilityIdentifier = "THM-03-picker"
        picker.showsMenuAsPrimaryAction = true
        picker.changesSelectionAsPrimaryAction = true
        keep.append(UKObserver { [weak picker] in
            let current = AppSettings.shared.textSize
            let pick: @MainActor (DynamicTypeSize?) -> Void = { size in
                if AppSettings.shared.textSize != size { AppSettings.shared.textSize = size }
            }
            picker?.menu = UIMenu(title: "Text size of the app", options: .singleSelection, children: [
                UIAction(title: "Follow the phone", state: current == nil ? .on : .off) { _ in pick(nil) },
            ] + DynamicTypeSize.allCases.map { size in
                UIAction(title: size.label, state: current == size ? .on : .off) { _ in pick(size) }
            })
        })
        row.add(picker)

        row.caption("Every step: the same body text, each line set to one step")
        let steps = UIStackView([], spacing: 10, alignment: .leading)
        steps.accessibilityIdentifier = "THM-03-steps"
        for step in DynamicTypeSize.allCases {
            let name = UILabel()
            name.text = step.label
            name.font = UIFont.preferredFont(forTextStyle: .caption2, compatibleWith: UITraitCollection(preferredContentSizeCategory: .large))
            name.textColor = UKTheme.onSurfaceVariant
            let sample = UILabel()
            sample.text = "Order 1042"
            sample.numberOfLines = 0
            sample.font = UIFont.preferredFont(forTextStyle: .body, compatibleWith: UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(step)))
            sample.textColor = UKTheme.onSurface
            steps.addArrangedSubview(UIStackView([name, sample], spacing: 2, alignment: .leading))
        }
        row.add(steps)
        return row
    }

    // MARK: - THM-04

    /// The layout direction: right to left turns rows around. The recorder must place every
    /// view where the screen shows it, mirrored or not.
    private func directionRow() -> UKElementRow {
        let row = UKElementRow(
            id: "THM-04",
            title: "Layout direction",
            note: "Right to left turns rows around, moves leading text to the right and mirrors symbols that point forward. Prices and photos stay as they are."
        )
        row.add(UKTHMTraitReadout([UITraitLayoutDirection.self], id: "THM-04-direction") { view in
            "effectiveUserInterfaceLayoutDirection: \(view.effectiveUserInterfaceLayoutDirection == .rightToLeft ? "right to left" : "left to right")"
        })
        let rtl = UKOVLToggleRow("Right to left, for the whole app", isOn: AppSettings.shared.rightToLeft, id: "THM-04-rtl") { on in
            if AppSettings.shared.rightToLeft != on { AppSettings.shared.rightToLeft = on }
        }
        keep.append(UKObserver { [weak rtl] in
            let on = AppSettings.shared.rightToLeft
            if rtl?.toggle.isOn != on { rtl?.toggle.setOn(on, animated: true) }
        })
        row.add(rtl, fullWidth: true)
        row.caption("One card, set left to right")
        let ltr = UKTHMDirectionCard(rightToLeft: false)
        ltr.accessibilityIdentifier = "THM-04-ltr"
        row.add(ltr, fullWidth: true)
        row.caption("The same card, set right to left")
        let rtlCard = UKTHMDirectionCard(rightToLeft: true)
        rtlCard.accessibilityIdentifier = "THM-04-rtl-card"
        row.add(rtlCard, fullWidth: true)
        return row
    }
}

/// A readout whose text comes from the view's traits: it is written again when one of the
/// traits changes, and when the view is laid out, as it is after a change of direction or size.
final class UKTHMTraitReadout: UIView {
    private let label = UKReadout()
    private let text: (UIView) -> String

    init(_ traits: [UITrait], id: String? = nil, text: @escaping (UIView) -> String) {
        self.text = text
        super.init(frame: .zero)
        label.accessibilityIdentifier = id
        addSubview(label)
        label.pin(to: self)
        // UIKit refuses a registration for no traits.
        if !traits.isEmpty {
            registerForTraitChanges(traits) { (self: Self, _: UITraitCollection) in
                self.update()
            }
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        update()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        update()
    }

    func update() {
        let new = text(self)
        if label.text != new { label.text = new }
    }
}

/// The card of THM-04, fixed to one direction whatever the app's: a parcel, a price, a
/// progress bar and a label with a forward arrow. The UIKit side changes the direction of every
/// view that does not keep its own, so the card sets its direction again each time it is laid out.
final class UKTHMDirectionCard: UIView {
    private let attribute: UISemanticContentAttribute

    init(rightToLeft: Bool) {
        attribute = rightToLeft ? .forceRightToLeft : .forceLeftToRight
        super.init(frame: .zero)
        traitOverrides.layoutDirection = rightToLeft ? .rightToLeft : .leftToRight

        let box = UIImageView(image: UIImage(systemName: "shippingbox.fill"))
        box.tintColor = UKTheme.accent
        box.setContentHuggingPriority(.required, for: .horizontal)
        let name = UKLabel("Order 1042", style: .titleSmall)
        let date = UKLabel("Arrives on Tuesday", style: .bodySmall, color: UKTheme.onSurfaceVariant)
        let texts = UIStackView([name, date], spacing: 2, alignment: .leading)
        let price = UKLabel("$77.50", style: .titleSmall)
        price.setContentHuggingPriority(.required, for: .horizontal)
        price.setContentCompressionResistancePriority(.required, for: .horizontal)
        let chevron = UIImageView(image: UIImage(systemName: "chevron.forward", withConfiguration: UIImage.SymbolConfiguration(textStyle: .footnote, scale: .default).applying(UIImage.SymbolConfiguration(weight: .semibold))))
        chevron.tintColor = UKTheme.onSurfaceVariant
        chevron.setContentHuggingPriority(.required, for: .horizontal)
        let top = UIStackView([box, texts, price, chevron], axis: .horizontal, spacing: 12, alignment: .center)
        let progress = UIProgressView(progressViewStyle: .default)
        progress.progress = 0.3
        let arrow = UIImageView(image: UIImage(systemName: "arrow.forward"))
        arrow.tintColor = UKTheme.onSurface
        arrow.setContentHuggingPriority(.required, for: .horizontal)
        let track = UKLabel("Track the parcel", style: .labelMedium)
        let label = UIStackView([arrow, track], axis: .horizontal, spacing: 8, alignment: .center)
        let column = UIStackView([top, progress, label], spacing: 10, alignment: .fill)
        let card = UKOVLBox(column)
        addSubview(card)
        card.pin(to: self)
        applyDirection()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        applyDirection()
        super.layoutSubviews()
    }

    private func applyDirection() {
        func apply(_ view: UIView) {
            if view.semanticContentAttribute != attribute {
                view.semanticContentAttribute = attribute
                view.setNeedsLayout()
            }
            view.subviews.forEach(apply)
        }
        apply(self)
    }
}
