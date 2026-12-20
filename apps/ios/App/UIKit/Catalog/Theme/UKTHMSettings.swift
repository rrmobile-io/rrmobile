import UIKit

// Rows THM-51, THM-52 and THM-U01 of the section "Theme and conditions": the accessibility
// display settings, the locale, and traits set for part of a screen.

extension UKThemeSectionController {
    // MARK: - THM-51

    /// Switches of the Settings app, under Accessibility, that change how the app draws. A
    /// replay must show the screen as it was drawn under them.
    func displaySettingsRow() -> UKElementRow {
        let row = UKElementRow(
            id: "THM-51",
            title: "Accessibility display settings",
            note: "Seven switches of the Settings app, under Accessibility. UIAccessibility says whether each is on, and posts a notification when one changes; each sample below follows one of them."
        )
        let settings: [(String, () -> Bool, Notification.Name, String?)] = [
            ("Reduce Motion", { UIAccessibility.isReduceMotionEnabled }, UIAccessibility.reduceMotionStatusDidChangeNotification, nil),
            ("Reduce Transparency", { UIAccessibility.isReduceTransparencyEnabled }, UIAccessibility.reduceTransparencyStatusDidChangeNotification, nil),
            ("Increase Contrast", { UIAccessibility.isDarkerSystemColorsEnabled }, UIAccessibility.darkerSystemColorsStatusDidChangeNotification, "THM-51-contrast"),
            ("Bold Text", { UIAccessibility.isBoldTextEnabled }, UIAccessibility.boldTextStatusDidChangeNotification, nil),
            ("Button Shapes", { UIAccessibility.buttonShapesEnabled }, UIAccessibility.buttonShapesEnabledStatusDidChangeNotification, nil),
            ("Differentiate Without Color", { UIAccessibility.shouldDifferentiateWithoutColor }, UIAccessibility.differentiateWithoutColorDidChangeNotification, nil),
            ("Smart Invert", { UIAccessibility.isInvertColorsEnabled }, UIAccessibility.invertColorsStatusDidChangeNotification, nil),
        ]
        let readouts = settings.map { name, _, _, id in
            let readout = UKReadout()
            readout.accessibilityIdentifier = id
            row.add(readout)
            return readout
        }
        let status = UIStackView([
            Self.statusChip("In stock", color: .systemGreen, symbol: "checkmark"),
            Self.statusChip("Sold out", color: .systemRed, symbol: "xmark"),
        ], axis: .horizontal, spacing: 8)
        let update = { [weak status] in
            for (index, setting) in settings.enumerated() {
                readouts[index].text = "\(setting.0): \(setting.1() ? "on" : "off")"
            }
            status?.arrangedSubviews.forEach { ($0 as? UKTHMStatusChip)?.update() }
        }
        update()
        keep.append(UKTHMNotifications(settings.map(\.2)) { _ in update() })

        row.caption("Reduce Motion: the box slides across, or with the setting on it only fades")
        let swatch = UIView()
        swatch.backgroundColor = UKTheme.accent
        swatch.layer.cornerRadius = Radius.extraSmall
        swatch.translatesAutoresizingMaskIntoConstraints = false
        let pad = UIView()
        pad.backgroundColor = UKTheme.surfaceContainerLow
        pad.layer.cornerRadius = Radius.small
        pad.clipsToBounds = true
        pad.addSubview(swatch)
        NSLayoutConstraint.activate([
            pad.heightAnchor.constraint(equalToConstant: 64),
            swatch.widthAnchor.constraint(equalToConstant: 40),
            swatch.heightAnchor.constraint(equalToConstant: 40),
            swatch.centerXAnchor.constraint(equalTo: pad.centerXAnchor),
            swatch.centerYAnchor.constraint(equalTo: pad.centerYAnchor),
        ])
        row.add(pad, fullWidth: true)
        var moved = false
        let move = UIButton(configuration: .bordered())
        move.configuration?.title = UIAccessibility.isReduceMotionEnabled ? "Fade" : "Slide"
        move.accessibilityIdentifier = "THM-51-move"
        move.addAction(UIAction { [weak swatch, weak move] _ in
            moved.toggle()
            let reduce = UIAccessibility.isReduceMotionEnabled
            move?.configuration?.title = reduce ? "Fade" : "Slide"
            if reduce {
                UIView.animate(withDuration: 0.3) {
                    swatch?.transform = .identity
                    swatch?.alpha = moved ? 0.3 : 1
                }
            } else {
                UIView.animate(withDuration: 0.5, delay: 0, usingSpringWithDamping: 0.6, initialSpringVelocity: 0) {
                    swatch?.alpha = 1
                    swatch?.transform = CGAffineTransform(translationX: moved ? 110 : -110, y: 0)
                }
            }
        }, for: .primaryActionTriggered)
        swatch.transform = CGAffineTransform(translationX: -110, y: 0)
        row.add(move)

        row.caption("Reduce Transparency: a material over stripes, or with the setting on a solid colour")
        row.add(UKTHMMaterialPanel(), fullWidth: true)

        row.caption("Differentiate Without Color adds a symbol to the dot. Increase Contrast makes the outline heavier")
        row.add(status)

        row.caption("Bold Text and Button Shapes: text in a system font and a plain button follow by themselves")
        let bold = UILabel()
        bold.text = "Order 1042 arrives on Tuesday."
        bold.font = UIFont.preferredFont(forTextStyle: .body)
        bold.adjustsFontForContentSizeCategory = true
        bold.textColor = UKTheme.onSurface
        bold.numberOfLines = 0
        row.add(bold)
        row.add(ukButton("A plain button", style: .plain(), id: "THM-51-plain") {})

        row.caption("accessibilityIgnoresInvertColors: with Smart Invert on, the second photo keeps its colours")
        let photos = [false, true].map { ignores in
            let photo = UKOVLRemoteImageView(ShopData.products[1].photos[0], contentMode: .scaleAspectFit)
            photo.layer.cornerRadius = Radius.small
            photo.accessibilityIgnoresInvertColors = ignores
            photo.widthAnchor.constraint(equalToConstant: 120).isActive = true
            photo.heightAnchor.constraint(equalToConstant: 120).isActive = true
            return photo
        }
        photos[1].accessibilityIdentifier = "THM-51-keeps-colours"
        row.add(UIStackView(photos, axis: .horizontal, spacing: 12))
        return row
    }

    private static func statusChip(_ text: String, color: UIColor, symbol: String) -> UIView {
        UKTHMStatusChip(text, color: color, symbol: symbol)
    }

    // MARK: - THM-52

    /// Dates and numbers written for a locale, a calendar and a time zone. The same moment reads
    /// differently in each, and the recorder must keep the text as written.
    func localeRow() -> UKElementRow {
        let row = UKElementRow(
            id: "THM-52",
            title: "Locale",
            note: "One moment and two numbers, written for the locale, calendar and time zone picked here. Each line comes from a formatter given the three."
        )
        let locales = ["en_US", "en_GB", "de_DE", "fr_FR", "ar_EG", "hi_IN", "ja_JP"]
        let calendars: [(String, Calendar.Identifier)] = [
            ("Gregorian", .gregorian), ("Islamic, Umm al-Qura", .islamicUmmAlQura), ("Japanese", .japanese), ("Buddhist", .buddhist),
        ]
        let zones = ["UTC", "America/Los_Angeles", "Europe/Berlin", "Asia/Kolkata", "Asia/Tokyo"]
        let sample = UKTHMLocaleSample()
        sample.accessibilityIdentifier = "THM-52-sample"
        var locale = locales[0]
        var calendar = 0
        var zone = zones[0]
        let update = { [weak sample] in
            sample?.show(
                locale: Locale(identifier: locale),
                calendar: Calendar(identifier: calendars[calendar].1),
                timeZone: TimeZone(identifier: zone) ?? .gmt
            )
        }
        row.add(Self.choice("Locale", options: locales, id: "THM-52-locale") { locale = locales[$0]; update() }, fullWidth: true)
        row.add(Self.choice("Calendar", options: calendars.map(\.0), id: "THM-52-calendar") { calendar = $0; update() }, fullWidth: true)
        row.add(Self.choice("Time zone", options: zones, id: "THM-52-zone") { zone = zones[$0]; update() }, fullWidth: true)
        update()
        row.add(sample, fullWidth: true)
        return row
    }

    /// A title and a pop-up button that picks one of the options.
    private static func choice(_ title: String, options: [String], id: String, picked: @escaping (Int) -> Void) -> UIView {
        let label = UKLabel(title, style: .bodyMedium)
        let button = UIButton(configuration: .plain())
        button.accessibilityIdentifier = id
        button.showsMenuAsPrimaryAction = true
        button.changesSelectionAsPrimaryAction = true
        button.menu = UIMenu(options: .singleSelection, children: options.enumerated().map { index, option in
            UIAction(title: option, state: index == 0 ? .on : .off) { _ in picked(index) }
        })
        button.setContentHuggingPriority(.required, for: .horizontal)
        button.setContentCompressionResistancePriority(.required, for: .horizontal)
        return UIStackView([label, button], axis: .horizontal, spacing: 12, alignment: .center).ukOVLStacksAtAccessibilitySizes()
    }

    // MARK: - THM-U01

    /// Traits set on one view with `traitOverrides`: the view and everything in it are drawn
    /// with them, while the rest of the screen is not. A replay must draw each part as it was.
    func traitOverridesRow() -> UKElementRow {
        let row = UKElementRow(
            id: "THM-U01",
            title: "Traits for part of a screen",
            note: "traitOverrides on a view changes the traits of the view and everything in it. The box below is dark and the next one has the largest accessibility text size, whatever the theme and text size of the screen."
        )
        row.caption("traitOverrides.userInterfaceStyle = .dark")
        let dark = Self.traitBox(title: "A dark box") { $0.userInterfaceStyle = .dark }
        dark.accessibilityIdentifier = "THM-U01-dark"
        row.add(dark, fullWidth: true)
        row.caption("traitOverrides.preferredContentSizeCategory = .accessibilityExtraExtraExtraLarge")
        let large = Self.traitBox(title: "A box with large text") { $0.preferredContentSizeCategory = .accessibilityExtraExtraExtraLarge }
        large.accessibilityIdentifier = "THM-U01-large"
        row.add(large, fullWidth: true)
        return row
    }

    private static func traitBox(title: String, traits: (inout UITraitOverrides) -> Void) -> UIView {
        let label = UKLabel(title, style: .titleSmall)
        let readout = UKTHMTraitReadout([UITraitUserInterfaceStyle.self, UITraitPreferredContentSizeCategory.self]) { view in
            let style = view.traitCollection.userInterfaceStyle == .dark ? "dark" : "light"
            return "style: \(style) · text size: \(view.traitCollection.preferredContentSizeCategory.rawValue.replacingOccurrences(of: "UICTContentSizeCategory", with: ""))"
        }
        let toggle = UKOVLToggleRow("A switch", isOn: true) { _ in }
        let button = ukButton("A button", style: .bordered()) {}
        let box = UKOVLBox(UIStackView([label, toggle, button, readout], spacing: 10, alignment: .leading))
        // The box keeps the catalog's blue for its samples.
        box.tintColor = .systemBlue
        traits(&box.traitOverrides)
        return box
    }
}

/// A dot or a symbol, and a word, in an outline: the sample of Differentiate Without Color and
/// Increase Contrast.
final class UKTHMStatusChip: UIView {
    private let dot = UIView()
    private let symbol: UIImageView

    init(_ text: String, color: UIColor, symbol name: String) {
        symbol = UIImageView(image: UIImage(systemName: name, withConfiguration: UIImage.SymbolConfiguration(textStyle: .caption1, scale: .default).applying(UIImage.SymbolConfiguration(weight: .bold))))
        super.init(frame: .zero)
        symbol.tintColor = color
        dot.backgroundColor = color
        dot.layer.cornerRadius = 5
        dot.translatesAutoresizingMaskIntoConstraints = false
        dot.widthAnchor.constraint(equalToConstant: 10).isActive = true
        dot.heightAnchor.constraint(equalToConstant: 10).isActive = true
        let label = UKLabel(text, style: .labelMedium)
        let stack = UIStackView([dot, symbol, label], axis: .horizontal, spacing: 6, alignment: .center)
        addSubview(stack)
        stack.pin(to: self, insets: NSDirectionalEdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
        registerForTraitChanges([UITraitAccessibilityContrast.self, UITraitUserInterfaceStyle.self]) { (self: Self, _: UITraitCollection) in
            self.update()
        }
        update()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height / 2
    }

    func update() {
        let differentiate = UIAccessibility.shouldDifferentiateWithoutColor
        dot.isHidden = differentiate
        symbol.isHidden = !differentiate
        layer.borderWidth = traitCollection.accessibilityContrast == .high ? 2 : 1
        layer.borderColor = UKTheme.outline.resolvedColor(with: traitCollection).cgColor
    }
}

/// Stripes with a panel over them: a material, or a solid colour when Reduce Transparency is on.
final class UKTHMMaterialPanel: UIView {
    private let material = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterial))
    private let solid = UIView()
    private var token: UKTHMNotifications?

    init() {
        super.init(frame: .zero)
        let stripes = UIStackView((0..<8).map { index in
            let stripe = UIView()
            stripe.backgroundColor = index.isMultiple(of: 2) ? UKTheme.accent : .systemBlue
            return stripe
        }, axis: .horizontal, distribution: .fillEqually)
        addSubview(stripes)
        stripes.pin(to: self)
        heightAnchor.constraint(equalToConstant: 72).isActive = true
        layer.cornerRadius = Radius.small
        clipsToBounds = true

        let label = UKLabel("The panel over the stripes", style: .labelMedium)
        solid.backgroundColor = UKTheme.surfaceContainer
        let panel = UIView()
        panel.layer.cornerRadius = Radius.small
        panel.clipsToBounds = true
        for background in [solid, material] {
            panel.addSubview(background)
            background.pin(to: panel)
        }
        panel.addSubview(label)
        label.pin(to: panel, insets: NSDirectionalEdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))
        addSubview(panel)
        panel.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            panel.centerXAnchor.constraint(equalTo: centerXAnchor),
            panel.centerYAnchor.constraint(equalTo: centerYAnchor),
            panel.widthAnchor.constraint(lessThanOrEqualTo: widthAnchor, constant: -16),
        ])
        update()
        token = UKTHMNotifications([UIAccessibility.reduceTransparencyStatusDidChangeNotification]) { [weak self] _ in self?.update() }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func update() {
        let reduce = UIAccessibility.isReduceTransparencyEnabled
        material.isHidden = reduce
        solid.isHidden = !reduce
    }
}

/// One fixed moment and two numbers, written for a locale, a calendar and a time zone.
final class UKTHMLocaleSample: UIView {
    /// 13 December 2026, 14:30 in UTC.
    private let moment = Date(timeIntervalSince1970: 1_797_172_200)
    private let values = (0..<5).map { _ in UKLabel(style: .bodyLarge) }

    init() {
        super.init(frame: .zero)
        let names = ["Date", "Time", "Number", "Price", "Percent"]
        let lines = zip(names, values).map { name, value in
            UIStackView([UKLabel(name, style: .labelSmall, color: UKTheme.onSurfaceVariant), value], spacing: 2, alignment: .leading)
        }
        let box = UKOVLBox(UIStackView(lines, spacing: 8, alignment: .leading))
        addSubview(box)
        box.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func show(locale: Locale, calendar: Calendar, timeZone: TimeZone) {
        let style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: timeZone)
        values[0].text = moment.formatted(style.year().month(.wide).day().weekday(.wide))
        values[1].text = moment.formatted(style.hour().minute().timeZone())
        values[2].text = 1_234_567.891.formatted(.number.locale(locale))
        values[3].text = 1299.5.formatted(.currency(code: "USD").locale(locale))
        values[4].text = 0.256.formatted(.percent.locale(locale))
    }
}
