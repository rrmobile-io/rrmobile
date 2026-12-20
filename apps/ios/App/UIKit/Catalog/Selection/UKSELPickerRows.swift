import UIKit

// Rows SEL-51 to SEL-53 and SEL-U01 of the Selection controls section: pop-up buttons and the
// other pickers, the stepper, the color well and picker, and the page control.

extension UKSelectionSectionController {
    // MARK: - SEL-51

    /// A pop-up button, a wheel, a table row that opens the options on a screen of their own,
    /// a palette inside a menu, and a pop-up button whose options are in sections.
    func pickersRow() -> UKElementRow {
        let row = UKElementRow(id: "SEL-51", title: "Picker")
        let sizes = ["XS", "S", "M", "L", "XL"]

        row.caption("A pop-up button: the options open in a menu")
        let menuReadout = UKReadout("selected: M")
        row.add(UKSELPopUp.button(id: "SEL-51-menu", sections: [(nil, sizes)], chosen: "M") { [weak menuReadout] size in
            menuReadout?.text = "selected: \(size)"
        })
        row.add(menuReadout)

        row.caption("A wheel: UIPickerView")
        let wheelReadout = UKReadout("selected: M")
        let wheel = UKSELWheel(options: sizes, chosen: 2) { [weak wheelReadout] size in
            wheelReadout?.text = "selected: \(size)"
        }
        wheel.accessibilityIdentifier = "SEL-51-wheel"
        row.add(wheel, fullWidth: true)
        row.add(wheelReadout)

        row.caption("A table row: the options are a screen of their own")
        row.add(UKEmbedded(UKSELLinkTable(options: sizes, chosen: "M")), fullWidth: true)

        row.caption("A palette inside a menu")
        let tagReadout = UKReadout("selected: orange")
        let tags: [(String, UIColor)] = [("red", .systemRed), ("orange", .systemOrange), ("green", .systemGreen), ("blue", .systemBlue), ("purple", .systemPurple)]
        let palette = UIMenu(title: "Tag", options: [.displayInline, .displayAsPalette, .singleSelection], children: tags.map { name, color in
            let action = UIAction(title: name, image: UIImage(systemName: "circle.fill")?.withTintColor(color, renderingMode: .alwaysOriginal)) { [weak tagReadout] _ in
                tagReadout?.text = "selected: \(name)"
            }
            action.state = name == "orange" ? .on : .off
            return action
        })
        var tagConfiguration = UIButton.Configuration.bordered()
        tagConfiguration.title = "Colour tag"
        tagConfiguration.image = UIImage(systemName: "tag")
        tagConfiguration.imagePadding = 6
        let tag = UIButton(configuration: tagConfiguration)
        tag.menu = UIMenu(children: [palette])
        tag.showsMenuAsPrimaryAction = true
        tag.accessibilityIdentifier = "SEL-51-palette"
        row.add(tag)
        row.add(tagReadout)

        row.caption("A pop-up button with sections")
        let categoryReadout = UKReadout("selected: Shirts")
        let sections: [(String?, [String])] = [("Tops", ["Shirts", "Knitwear"]), ("Bottoms", ["Trousers", "Skirts"]), ("Shoes", ["Sneakers", "Boots"])]
        row.add(UKSELPopUp.button(id: "SEL-51-sections", sections: sections, chosen: "Shirts") { [weak categoryReadout] category in
            categoryReadout?.text = "selected: \(category)"
        })
        row.add(categoryReadout)
        return row
    }

    // MARK: - SEL-52

    /// The stepper with a value, with a range and a step, wrapping at its ends, and disabled.
    func steppersRow() -> UKElementRow {
        let row = UKElementRow(id: "SEL-52", title: "Stepper")
        func stepper(_ caption: String, id: String?, value: Double, range: ClosedRange<Double>, step: Double = 1, wraps: Bool = false, enabled: Bool = true, text: @escaping (Double) -> String) {
            row.caption(caption)
            let label = UKSELSwitches.text(text(value))
            let control = UIStepper()
            control.minimumValue = range.lowerBound
            control.maximumValue = range.upperBound
            control.stepValue = step
            control.wraps = wraps
            control.value = value
            control.isEnabled = enabled
            control.accessibilityIdentifier = id
            control.setContentHuggingPriority(.required, for: .horizontal)
            control.addAction(UIAction { [weak label] action in
                guard let stepper = action.sender as? UIStepper else { return }
                label?.text = text(stepper.value)
            }, for: .valueChanged)
            row.add(UIStackView([label, control], axis: .horizontal, spacing: 12, alignment: .center), fullWidth: true)
        }
        stepper("With a value", id: "SEL-52-value", value: 1, range: 0...100) { "Quantity: \(Int($0))" }
        stepper("With a range of 0 to 10 and a step of 2", id: "SEL-52-range", value: 4, range: 0...10, step: 2) { "Pairs: \(Int($0))" }
        let sizes = ["XS", "S", "M", "L", "XL"]
        stepper("wraps: past the last size it starts again at the first", id: "SEL-52-wraps", value: 2, range: 0...4, wraps: true) { "Size: \(sizes[Int($0)])" }
        stepper("Disabled", id: nil, value: 1, range: 0...10, enabled: false) { "Quantity: \(Int($0))" }
        return row
    }

    // MARK: - SEL-53

    /// The color well, with and without opacity, and the system's color picker opened from a
    /// button. The well is the app's; the panel it opens is the system's.
    func colorPickersRow() -> UKElementRow {
        let row = UKElementRow(
            id: "SEL-53",
            title: "ColorPicker",
            note: "The well is the app's. The panel it opens is the system's."
        )
        row.add(UKSELColors(), fullWidth: true)
        return row
    }

    // MARK: - SEL-U01

    /// The page control: plain, tinted, with pictures for its dots, on a background, vertical,
    /// with the progress of the current page, and moving by itself behind the switch.
    func pageControlRow() -> UKElementRow {
        let row = UKElementRow(
            id: "SEL-U01",
            title: "Page control",
            note: "Tap or drag along a page control to change the page. The last one moves by itself only while Running is on."
        )
        row.add(UKSELPageControls(), fullWidth: true)
        return row
    }
}

enum UKSELPopUp {
    /// A pop-up button: its menu holds the options, in sections or not, and its title shows the
    /// chosen one. UIKit keeps the choice in the menu's states.
    static func button(id: String, sections: [(String?, [String])], chosen: String, onChoose: @escaping (String) -> Void) -> UIButton {
        func action(_ option: String) -> UIAction {
            let action = UIAction(title: option) { _ in onChoose(option) }
            action.state = option == chosen ? .on : .off
            return action
        }
        let children: [UIMenuElement] = sections.count == 1 && sections[0].0 == nil
            ? sections[0].1.map(action)
            : sections.map { title, options in UIMenu(title: title ?? "", options: .displayInline, children: options.map(action)) }
        let button = UIButton(configuration: .bordered())
        button.menu = UIMenu(children: children)
        button.showsMenuAsPrimaryAction = true
        button.changesSelectionAsPrimaryAction = true
        button.accessibilityIdentifier = id
        return button
    }
}

/// SEL-51: a picker view with one wheel of options, 120 points high.
private final class UKSELWheel: UIPickerView, UIPickerViewDataSource, UIPickerViewDelegate {
    private let options: [String]
    private let onChoose: (String) -> Void

    init(options: [String], chosen: Int, onChoose: @escaping (String) -> Void) {
        self.options = options
        self.onChoose = onChoose
        super.init(frame: .zero)
        dataSource = self
        delegate = self
        selectRow(chosen, inComponent: 0, animated: false)
        heightAnchor.constraint(equalToConstant: 120).isActive = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func numberOfComponents(in pickerView: UIPickerView) -> Int { 1 }

    func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int { options.count }

    func pickerView(_ pickerView: UIPickerView, titleForRow row: Int, forComponent component: Int) -> String? { options[row] }

    func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
        onChoose(options[row])
    }
}

/// SEL-51: one table row with the chosen size as its value. A tap opens the options on a
/// screen of their own; a choice there comes back to the row.
private final class UKSELLinkTable: UITableView, UITableViewDataSource, UITableViewDelegate {
    private let options: [String]
    private var chosen: String

    init(options: [String], chosen: String) {
        self.options = options
        self.chosen = chosen
        super.init(frame: .zero, style: .insetGrouped)
        dataSource = self
        delegate = self
        sectionHeaderTopPadding = 0
        sectionHeaderHeight = 12
        sectionFooterHeight = 12
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { 1 }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
        var content = UIListContentConfiguration.valueCell()
        content.text = "Size"
        content.secondaryText = chosen
        cell.contentConfiguration = content
        cell.accessoryType = .disclosureIndicator
        cell.accessibilityIdentifier = "SEL-51-link"
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        var responder: UIResponder? = self
        while let next = responder?.next {
            if let navigation = (next as? UIViewController)?.navigationController {
                let options = UKSELOptionsController(options: self.options, chosen: chosen) { [weak self] option in
                    self?.chosen = option
                    self?.reloadData()
                }
                navigation.pushViewController(options, animated: true)
                return
            }
            responder = next
        }
    }
}

/// The screen of SEL-51 that lists the sizes. A tap on one chooses it and goes back. Opened
/// from the route on its own, it starts at M and goes back to the section.
final class UKSELOptionsController: UKDemoController {
    private let options: [String]
    private let chosen: String
    private let onChoose: (String) -> Void

    init(options: [String] = ["XS", "S", "M", "L", "XL"], chosen: String = "M", onChoose: @escaping (String) -> Void = { _ in }) {
        self.options = options
        self.chosen = chosen
        self.onChoose = onChoose
        super.init(title: "Size", id: "SEL-51-link")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        let table = UKSELChoiceTable(title: nil, options: options, chosen: options.firstIndex(of: chosen) ?? 0) { [weak self] option in
            self?.onChoose(option)
            self?.navigationController?.popViewController(animated: true)
        }
        table.backgroundColor = UKTheme.background
        table.accessibilityIdentifier = "SEL-51-options"
        view.addSubview(table)
        table.pin(to: view)
    }
}

/// SEL-53: two color wells, a button that opens the color picker, and the three colors.
private final class UKSELColors: UIView, UIColorPickerViewControllerDelegate {
    private let swatches = (0..<3).map { _ in UIView() }
    private let picked = UKReadout("picked in the panel: nothing yet")

    init() {
        super.init(frame: .zero)
        let clear = UIColorWell()
        clear.supportsAlpha = true
        clear.title = "With opacity"
        clear.selectedColor = UIColor(red: 0.1, green: 0.4, blue: 0.9, alpha: 0.6)
        clear.accessibilityIdentifier = "SEL-53-opacity"
        let opaque = UIColorWell()
        opaque.supportsAlpha = false
        opaque.title = "Without opacity"
        opaque.selectedColor = UIColor(red: 1, green: 0.29, blue: 0.12, alpha: 1)
        opaque.accessibilityIdentifier = "SEL-53-opaque"
        for (index, well) in [clear, opaque].enumerated() {
            swatches[index].backgroundColor = well.selectedColor
            well.addAction(UIAction { [weak self, weak well] _ in
                self?.swatches[index].backgroundColor = well?.selectedColor
            }, for: .valueChanged)
        }
        swatches[2].backgroundColor = UKTheme.surfaceContainerHighest
        for swatch in swatches {
            swatch.layer.cornerRadius = Radius.small
            swatch.layer.cornerCurve = .continuous
            swatch.heightAnchor.constraint(equalToConstant: 44).isActive = true
        }
        let open = ukButton("Open the color picker", id: "SEL-53-picker") { [weak self] in self?.presentPicker() }
        let column = UIStackView([
            UKSELColors.labeled("With opacity", clear),
            UKSELColors.labeled("Without opacity", opaque),
            UKCaption("UIColorPickerViewController, opened by a button"),
            UIStackView([open], alignment: .leading),
            picked,
            UKCaption("The three colors chosen"),
            UIStackView(swatches, axis: .horizontal, spacing: 12, distribution: .fillEqually),
        ], spacing: 8)
        addSubview(column)
        column.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private static func labeled(_ title: String, _ well: UIColorWell) -> UIView {
        well.setContentHuggingPriority(.required, for: .horizontal)
        return UIStackView([UKSELSwitches.text(title), well], axis: .horizontal, spacing: 12, alignment: .center)
    }

    private func presentPicker() {
        guard var top = window?.rootViewController else { return }
        while let presented = top.presentedViewController { top = presented }
        let picker = UIColorPickerViewController()
        picker.selectedColor = swatches[2].backgroundColor ?? .systemBlue
        picker.supportsAlpha = true
        picker.title = "Lining color"
        picker.delegate = self
        top.present(picker, animated: true)
    }

    func colorPickerViewController(_ viewController: UIColorPickerViewController, didSelect color: UIColor, continuously: Bool) {
        swatches[2].backgroundColor = color
        picked.text = "picked in the panel: \(Self.describe(color))"
    }

    private static func describe(_ color: UIColor) -> String {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return String(format: "red %.2f, green %.2f, blue %.2f, opacity %.2f", red, green, blue, alpha)
    }
}

/// SEL-U01: page controls in each style, and one that moves by itself behind the switch.
private final class UKSELPageControls: UIView {
    private let running = UISwitch()
    private let timed = UIPageControl()
    private let timer = UIPageControlTimerProgress(preferredDuration: 3)

    init() {
        super.init(frame: .zero)
        let column = UIStackView([], spacing: 4, alignment: .fill)
        addSubview(column)
        column.pin(to: self)
        // The system's dots are white: on the light page they sit on a gray band.
        func band(_ control: UIView) -> UIView {
            let band = UIView()
            band.backgroundColor = .systemGray
            band.layer.cornerRadius = Radius.small
            band.layer.cornerCurve = .continuous
            band.addSubview(control)
            control.pin(to: band, insets: NSDirectionalEdgeInsets(top: 2, leading: 8, bottom: 2, trailing: 8))
            return band
        }
        func add(_ caption: String, _ control: UIPageControl, onBand: Bool = true) {
            column.addArrangedSubview(UKCaption(caption))
            column.addArrangedSubview(onBand ? band(control) : control)
        }
        func pages(_ id: String? = nil) -> UIPageControl {
            let control = UIPageControl()
            control.numberOfPages = 5
            control.currentPage = 2
            control.accessibilityIdentifier = id
            return control
        }

        let readout = UKReadout("page: 3 of 5")
        let plain = pages("SEL-U01-pages")
        plain.addAction(UIAction { [weak readout] action in
            guard let control = action.sender as? UIPageControl else { return }
            readout?.text = "page: \(control.currentPage + 1) of \(control.numberOfPages)"
        }, for: .valueChanged)
        add("numberOfPages 5, currentPage 2", plain)
        column.addArrangedSubview(readout)

        let tinted = pages("SEL-U01-tinted")
        tinted.pageIndicatorTintColor = UKTheme.accentContainer
        tinted.currentPageIndicatorTintColor = UKTheme.accent
        add("pageIndicatorTintColor and currentPageIndicatorTintColor", tinted, onBand: false)

        let pictures = pages("SEL-U01-pictures")
        pictures.preferredIndicatorImage = UIImage(systemName: "star")
        pictures.preferredCurrentPageIndicatorImage = UIImage(systemName: "star.fill")
        pictures.setIndicatorImage(UIImage(systemName: "house"), forPage: 0)
        add("preferredIndicatorImage, preferredCurrentPageIndicatorImage, and a picture for page 1", pictures)

        for (name, style) in [("prominent", UIPageControl.BackgroundStyle.prominent), ("minimal", .minimal)] {
            let control = pages("SEL-U01-\(name)")
            control.backgroundStyle = style
            add("backgroundStyle \(name)", control)
        }

        let vertical = pages("SEL-U01-vertical")
        vertical.direction = .topToBottom
        column.addArrangedSubview(UKCaption("direction topToBottom"))
        column.addArrangedSubview(UIStackView([band(vertical)], alignment: .leading))

        let progress = pages("SEL-U01-progress")
        let still = UIPageControlProgress()
        still.currentProgress = 0.6
        progress.progress = still
        add("progress: 60% of the current page, standing still", progress)

        column.addArrangedSubview(UKCaption("UIPageControlTimerProgress: moves to the next page every 3 seconds"))
        running.accessibilityIdentifier = "SEL-U01-running"
        running.setContentHuggingPriority(.required, for: .horizontal)
        running.addAction(UIAction { [weak self] _ in self?.updateTimer() }, for: .valueChanged)
        column.addArrangedSubview(UIStackView([UKSELSwitches.text("Running"), running], axis: .horizontal, spacing: 12, alignment: .center))
        timed.numberOfPages = 5
        timed.accessibilityIdentifier = "SEL-U01-timer"
        timer.resetsToInitialPageAfterEnd = true
        timed.progress = timer
        column.addArrangedSubview(band(timed))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        updateTimer()
    }

    /// The timer runs while the switch is on and the row is on the screen.
    private func updateTimer() {
        if running.isOn, window != nil {
            timer.resumeTimer()
        } else {
            timer.pauseTimer()
        }
    }
}
