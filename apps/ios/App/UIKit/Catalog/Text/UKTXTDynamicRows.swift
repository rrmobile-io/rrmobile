import UIKit

// Rows TXT-51 to TXT-56 of the Text section: text that changes by itself, list content views,
// labels that draw themselves, sizes that follow the text size, and localized strings.

extension UKTextSectionController {
    // MARK: - TXT-51

    /// A clock, a timer and a countdown the app sets each second, behind the row's switch, and
    /// values written by formatters.
    func selfUpdatingRow() -> UKElementRow {
        let row = UKElementRow(
            id: "TXT-51",
            title: "Text that updates by itself",
            note: "While Running is on, a timer sets the first four lines every second. Off, they keep the moment this page opened."
        )
        row.add(UKTXTTickingSample(), fullWidth: true)
        row.caption("Formatted values")
        let values = [
            (1234567.891).formatted(.number),
            (129.5).formatted(.currency(code: "EUR")),
            (0.25).formatted(.percent),
            Date(timeIntervalSince1970: 1_797_000_000).formatted(.dateTime.day().month(.wide).year()),
            ["S", "M", "L"].formatted(.list(type: .and)),
            Measurement(value: 1.2, unit: UnitMass.kilograms).formatted(.measurement(width: .wide)),
        ]
        for value in values {
            row.add(UILabel.ukTXT(value))
        }
        return row
    }

    // MARK: - TXT-52

    /// The list content view outside any list, in its three cell styles, and labels with an
    /// icon put together by hand.
    func listContentRow() -> UKElementRow {
        let row = UKElementRow(id: "TXT-52", title: "Label")
        func content(_ configuration: UIListContentConfiguration, id: String) -> UIListContentView {
            var configuration = configuration
            configuration.image = UIImage(systemName: "shippingbox")
            configuration.text = "Free delivery"
            configuration.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0)
            let view = UIListContentView(configuration: configuration)
            view.accessibilityIdentifier = id
            return view
        }
        row.caption("UIListContentView, cell(): a title and an icon")
        row.add(content(.cell(), id: "TXT-52-cell"), fullWidth: true)
        row.caption("subtitleCell(): with a second line")
        var subtitle = UIListContentConfiguration.subtitleCell()
        subtitle.secondaryText = "On orders over 50.00"
        row.add(content(subtitle, id: "TXT-52-subtitle"), fullWidth: true)
        row.caption("valueCell(): with a value at the trailing edge")
        var value = UIListContentConfiguration.valueCell()
        value.secondaryText = "Today"
        row.add(content(value, id: "TXT-52-value"), fullWidth: true)

        row.caption("Icon only: the title is the accessibility label")
        let icon = UIImageView(image: UIImage(systemName: "shippingbox"))
        icon.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .body)
        icon.tintColor = .label
        icon.isAccessibilityElement = true
        icon.accessibilityLabel = "Free delivery"
        row.add(icon)
        row.caption("Title only")
        row.add(UILabel.ukTXT("Free delivery"))
        row.caption("The icon above the title")
        let stackedIcon = UIImageView(image: UIImage(systemName: "shippingbox"))
        stackedIcon.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .title2)
        stackedIcon.tintColor = .label
        row.add(UIStackView([stackedIcon, UILabel.ukTXT("Free delivery", style: .caption1)], spacing: 4, alignment: .center))
        row.caption("A label with views of its own")
        let dot = UIView()
        dot.backgroundColor = UKTheme.accent
        dot.layer.cornerRadius = 6
        NSLayoutConstraint.activate([dot.widthAnchor.constraint(equalToConstant: 12), dot.heightAnchor.constraint(equalToConstant: 12)])
        row.add(UIStackView([dot, UKLabel("Returns within 30 days", style: .titleSmall)], axis: .horizontal, spacing: 8, alignment: .center))
        return row
    }

    // MARK: - TXT-54

    /// Two labels that change how they draw: one draws a box around its text itself, the other
    /// only moves its text in from its edges.
    func customDrawingRow() -> UKElementRow {
        let row = UKElementRow(
            id: "TXT-54",
            title: "TextRenderer",
            note: "Two UILabel subclasses. The first draws a box in drawText(in:) and then its text. The second keeps the system's drawing and moves its text in with textRect(forBounds:limitedToNumberOfLines:)."
        )
        row.caption("drawText(in:): the label draws a box, then its text")
        let boxed = UKTXTBoxedLabel()
        boxed.text = "Drawn by the label itself"
        boxed.accessibilityIdentifier = "TXT-54-drawn"
        row.add(boxed)
        row.caption("textRect(forBounds:limitedToNumberOfLines:): insets on a colored label")
        let padded = UKTXTPaddedLabel()
        padded.text = UKTXTSamples.longText
        padded.accessibilityIdentifier = "TXT-54-insets"
        row.add(padded, fullWidth: true)
        return row
    }

    // MARK: - TXT-55

    /// Fonts and sizes that follow the text size, and labels that are kept to a range of it.
    func scaledSizesRow() -> UKElementRow {
        let row = UKElementRow(
            id: "TXT-55",
            title: "Sizes that follow the text size",
            note: "Change the text size in the settings panel and watch these rows."
        )
        row.caption("scaledValue(for:): the square grows with the body text")
        row.add(UKTXTScaledSquare())
        row.caption("scaledFont(for:): a named font that follows the text size")
        let named = UILabel.ukTXT("Avenir Next, scaled like the body")
        named.font = UIFontMetrics(forTextStyle: .body).scaledFont(for: UIFont(name: "AvenirNext-DemiBold", size: 17) ?? .systemFont(ofSize: 17))
        row.add(named)
        row.caption("adjustsFontForContentSizeCategory off: the size stays as it was made")
        let fixed = UILabel()
        fixed.text = "A fixed 17 points"
        fixed.font = .systemFont(ofSize: 17)
        fixed.adjustsFontForContentSizeCategory = false
        row.add(fixed)
        row.caption("maximumContentSizeCategory: never larger than extra large")
        let limited = UILabel.ukTXT("Limited text")
        limited.maximumContentSizeCategory = .extraLarge
        row.add(limited)
        row.caption("minimumContentSizeCategory: never smaller than large")
        let floor = UILabel.ukTXT("Text with a floor")
        floor.minimumContentSizeCategory = .large
        row.add(floor)
        return row
    }

    // MARK: - TXT-56

    /// Strings from the app's string catalog: one key in three languages, a count whose noun
    /// follows the number, and a line typeset for Thai.
    func localizedRow() -> UKElementRow {
        let row = UKElementRow(
            id: "TXT-56",
            title: "Localized text",
            note: "The code names a key; the string comes from the app's string catalog."
        )
        row.caption("One key in three languages")
        for language in [nil, "es", "ar"] {
            let label = UILabel.ukTXT(Self.welcome(in: language))
            label.accessibilityIdentifier = "TXT-56-welcome-\(language ?? "app")"
            row.add(label, fullWidth: true)
        }
        row.caption("Grammar agreement: the noun follows the number")
        let count = UILabel.ukTXT("")
        let stepper = UIStepper()
        stepper.minimumValue = 0
        stepper.maximumValue = 5
        stepper.value = 1
        stepper.accessibilityIdentifier = "TXT-56-stepper"
        count.attributedText = Self.itemsInBag(1)
        stepper.addAction(UIAction { [weak count] action in
            guard let stepper = action.sender as? UIStepper else { return }
            count?.attributedText = Self.itemsInBag(Int(stepper.value))
        }, for: .valueChanged)
        stepper.setContentHuggingPriority(.required, for: .horizontal)
        row.add(UIStackView([count, stepper], axis: .horizontal, spacing: 12, alignment: .center), fullWidth: true)
        row.caption("typesettingLanguage: the same Thai line, typeset for English and then for Thai")
        for language in ["en", "th"] {
            let thai = UILabel.ukTXT("ยินดีต้อนรับสู่ร้านค้า")
            thai.traitOverrides.typesettingLanguage = Locale.Language(identifier: language)
            UKTXTOutline.apply(to: thai)
            row.add(thai)
        }
        return row
    }

    /// "1 item in your bag", "2 items in your bag": Foundation makes the noun agree with the
    /// number when it builds the localized string.
    private static func itemsInBag(_ count: Int) -> NSAttributedString {
        NSAttributedString(AttributedString(localized: "^[\(count) item](inflect: true) in your bag"))
    }

    /// The welcome string of TXT-56, in one of the app's languages, or in the phone's.
    private static func welcome(in language: String?) -> String {
        guard let language, let path = Bundle.main.path(forResource: language, ofType: "lproj"), let bundle = Bundle(path: path) else {
            return String(localized: "txt56.welcome")
        }
        return String(localized: "txt56.welcome", bundle: bundle)
    }
}

/// TXT-51: the lines a timer sets each second while the switch is on.
private final class UKTXTTickingSample: UIView {
    private let opened = Date.now
    private let saleEnd = Date.now.addingTimeInterval(15 * 60)
    private let running = UISwitch()
    private let clock = UKTXTTickingSample.digits()
    private let elapsed = UKTXTTickingSample.digits()
    private let relative = UILabel.ukTXT("")
    private let countdown = UKTXTTickingSample.digits()
    private var timer: Timer?

    init() {
        super.init(frame: .zero)
        running.accessibilityIdentifier = "TXT-51-running"
        running.addAction(UIAction { [weak self] _ in self?.updateTimer() }, for: .valueChanged)
        let runningLabel = UILabel.ukTXT("Running")
        let toggle = UIStackView([runningLabel, running], axis: .horizontal, spacing: 12, alignment: .center)
        running.setContentHuggingPriority(.required, for: .horizontal)

        let column = UIStackView([toggle], spacing: 4, alignment: .fill)
        for (caption, label) in [
            ("A clock", clock), ("A timer since this page opened", elapsed),
            ("A relative date", relative), ("A countdown to the end of a 15-minute sale", countdown),
        ] {
            column.addArrangedSubview(UKCaption(caption))
            column.addArrangedSubview(label)
        }
        addSubview(column)
        column.pin(to: self)
        update(at: opened)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private static func digits() -> UILabel {
        let label = UILabel.ukTXT("", lines: 1)
        label.font = UIFontMetrics(forTextStyle: .body).scaledFont(for: .monospacedDigitSystemFont(ofSize: 17, weight: .regular))
        return label
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        updateTimer()
    }

    /// The timer runs while the switch is on and the row is on the screen.
    private func updateTimer() {
        let shouldRun = running.isOn && window != nil
        if shouldRun, timer == nil {
            timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.update(at: .now) }
            }
            update(at: .now)
        } else if !shouldRun {
            timer?.invalidate()
            timer = nil
        }
    }

    private func update(at now: Date) {
        clock.text = now.formatted(date: .omitted, time: .standard)
        elapsed.text = Self.minutesAndSeconds(now.timeIntervalSince(opened))
        relative.text = RelativeDateTimeFormatter().localizedString(for: opened, relativeTo: now)
        countdown.text = Self.minutesAndSeconds(max(0, saleEnd.timeIntervalSince(now)))
    }

    private static func minutesAndSeconds(_ interval: TimeInterval) -> String {
        let seconds = Int(interval.rounded())
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}

/// TXT-54: a label that draws a box around its text in `drawText(in:)`, before the text.
private final class UKTXTBoxedLabel: UILabel {
    private let inset = UIEdgeInsets(top: 10, left: 14, bottom: 10, right: 14)

    init() {
        super.init(frame: .zero)
        font = .preferredFont(forTextStyle: .body)
        adjustsFontForContentSizeCategory = true
        numberOfLines = 0
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (label: UKTXTBoxedLabel, _: UITraitCollection) in
            label.setNeedsDisplay()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func textRect(forBounds bounds: CGRect, limitedToNumberOfLines numberOfLines: Int) -> CGRect {
        let text = super.textRect(forBounds: bounds.inset(by: inset), limitedToNumberOfLines: numberOfLines)
        return text.inset(by: UIEdgeInsets(top: -inset.top, left: -inset.left, bottom: -inset.bottom, right: -inset.right))
    }

    override func drawText(in rect: CGRect) {
        let box = UIBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), cornerRadius: Radius.small)
        box.lineWidth = 2
        UKTheme.accent.setStroke()
        UKTheme.accentContainer.setFill()
        box.fill()
        box.stroke()
        super.drawText(in: rect.inset(by: inset))
    }
}

/// TXT-54: a label that moves its text in from its edges and keeps the system's drawing.
private final class UKTXTPaddedLabel: UILabel {
    private let inset = UIEdgeInsets(top: 12, left: 16, bottom: 12, right: 16)

    init() {
        super.init(frame: .zero)
        font = .preferredFont(forTextStyle: .body)
        adjustsFontForContentSizeCategory = true
        numberOfLines = 0
        backgroundColor = UKTheme.surfaceContainerHigh
        layer.cornerRadius = Radius.small
        layer.cornerCurve = .continuous
        clipsToBounds = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func textRect(forBounds bounds: CGRect, limitedToNumberOfLines numberOfLines: Int) -> CGRect {
        let text = super.textRect(forBounds: bounds.inset(by: inset), limitedToNumberOfLines: numberOfLines)
        return text.inset(by: UIEdgeInsets(top: -inset.top, left: -inset.left, bottom: -inset.bottom, right: -inset.right))
    }

    override func drawText(in rect: CGRect) {
        super.drawText(in: rect.inset(by: inset))
    }
}

/// TXT-55: a square whose side is 24 points at the default text size, scaled like the body text.
private final class UKTXTScaledSquare: UIView {
    private let square = UIView()
    private var side: NSLayoutConstraint!

    init() {
        super.init(frame: .zero)
        square.backgroundColor = UKTheme.accent
        square.layer.cornerRadius = 4
        side = square.widthAnchor.constraint(equalToConstant: 24)
        NSLayoutConstraint.activate([side, square.heightAnchor.constraint(equalTo: square.widthAnchor)])
        let row = UIStackView([square, UILabel.ukTXT("Body text beside a scaled square")], axis: .horizontal, spacing: 8, alignment: .center)
        addSubview(row)
        row.pin(to: self)
        UKTXTDynamic.follow(self) { view, traits in
            view.side.constant = UIFontMetrics(forTextStyle: .body).scaledValue(for: 24, compatibleWith: traits)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}
