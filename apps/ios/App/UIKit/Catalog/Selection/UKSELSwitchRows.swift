import UIKit

// Rows SEL-01 to SEL-04 of the Selection controls section: a checkbox of the app's own, a list
// with one row ticked, the switch and the slider.

extension UKSelectionSectionController {
    // MARK: - SEL-01

    /// A checkbox the app draws: a control whose symbol changes when it is tapped, and which
    /// tells accessibility that it is selected.
    func checkboxRow() -> UKElementRow {
        let row = UKElementRow(
            id: "SEL-01",
            title: "A custom ToggleStyle",
            note: "UIKit has no checkbox on iOS. This one is a UIControl the app draws: a symbol that changes on tap, isSelected, and the selected trait for accessibility."
        )
        row.add(UKSELCheckbox(title: "I agree to the terms", checked: true, id: "SEL-01-checked"), fullWidth: true)
        row.add(UKSELCheckbox(title: "Send me the newsletter", checked: false, id: "SEL-01-unchecked"), fullWidth: true)
        for (title, checked) in [("Disabled, checked", true), ("Disabled, unchecked", false)] {
            let box = UKSELCheckbox(title: title, checked: checked, id: nil)
            box.isEnabled = false
            row.add(box, fullWidth: true)
        }
        row.caption("With no label: the name is for accessibility only")
        let bare = UKSELCheckbox(title: nil, checked: false, id: "SEL-01-no-label")
        bare.accessibilityLabel = "Remember me"
        row.add(bare)
        return row
    }

    // MARK: - SEL-02

    /// The iOS radio group: the options are rows of a table, and the chosen one has a tick.
    func inlinePickerRow() -> UKElementRow {
        let row = UKElementRow(
            id: "SEL-02",
            title: "Picker, inline style",
            note: "The options are rows of a table, and the chosen one has a checkmark accessory."
        )
        let readout = UKReadout("selected: Standard")
        let table = UKSELChoiceTable(title: "Delivery", options: ["Standard", "Express", "Pick up in store"], chosen: 0) { [weak readout] option in
            readout?.text = "selected: \(option)"
        }
        table.accessibilityIdentifier = "SEL-02-picker"
        row.add(UKEmbedded(table), fullWidth: true)
        row.add(readout)
        return row
    }

    // MARK: - SEL-03

    /// The switch on and off, disabled, tinted, with an icon and a second line, with no label,
    /// and in the cells of a table.
    func switchesRow() -> UKElementRow {
        let row = UKElementRow(id: "SEL-03", title: "Toggle")
        row.add(UKSELSwitches.labeled("On", on: true, id: "SEL-03-on"), fullWidth: true)
        row.add(UKSELSwitches.labeled("Off", on: false, id: "SEL-03-off"), fullWidth: true)
        row.add(UKSELSwitches.labeled("Disabled, on", on: true, enabled: false), fullWidth: true)
        row.add(UKSELSwitches.labeled("Disabled, off", on: false, enabled: false), fullWidth: true)
        let tinted = UKSELSwitches.labeled("onTintColor: the accent", on: true, id: "SEL-03-tinted")
        (tinted.arrangedSubviews.last as? UISwitch)?.onTintColor = UKTheme.accent
        row.add(tinted, fullWidth: true)
        let thumb = UKSELSwitches.labeled("thumbTintColor: the accent", on: false, id: "SEL-03-thumb")
        (thumb.arrangedSubviews.last as? UISwitch)?.thumbTintColor = UKTheme.accent
        row.add(thumb, fullWidth: true)

        let bell = UIImageView(image: UIImage(systemName: "bell"))
        bell.tintColor = .label
        bell.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .body)
        bell.setContentHuggingPriority(.required, for: .horizontal)
        let title = UKSELSwitches.text("With an icon and a second line")
        let second = UKSELSwitches.text("The second line is the switch's description.", style: .footnote)
        second.textColor = .secondaryLabel
        let detailed = UISwitch()
        detailed.isOn = true
        detailed.accessibilityLabel = "With an icon and a second line"
        detailed.setContentHuggingPriority(.required, for: .horizontal)
        row.add(UIStackView([bell, UIStackView([title, second], spacing: 2), detailed], axis: .horizontal, spacing: 12, alignment: .center), fullWidth: true)

        row.caption("With no label")
        let bare = UISwitch()
        bare.accessibilityLabel = "Hidden label"
        bare.accessibilityIdentifier = "SEL-03-no-label"
        row.add(bare)
        row.caption("In the cells of a table, as the cell's accessory view")
        let cells = [("Order updates", true), ("Offers by email", false)].map { title, on in
            let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
            var content = cell.defaultContentConfiguration()
            content.text = title
            cell.contentConfiguration = content
            let toggle = UISwitch()
            toggle.isOn = on
            toggle.accessibilityLabel = title
            cell.accessoryView = toggle
            cell.selectionStyle = .none
            return cell
        }
        row.add(UKEmbedded(UKSELStaticTable(cells)), fullWidth: true)
        return row
    }

    // MARK: - SEL-04

    /// The slider: continuous, in steps, sending its value only at the end, with pictures at its
    /// ends, tinted, with a thumb picture, disabled, and with tick marks on iOS 26.
    func slidersRow() -> UKElementRow {
        let row = UKElementRow(id: "SEL-04", title: "Slider")
        row.add(UKSELSliders(), fullWidth: true)
        return row
    }
}

/// SEL-01: a checkbox. A symbol in a box shows the state, the label names it, and a tap flips it.
private final class UKSELCheckbox: UIControl {
    private let box = UIImageView()

    init(title: String?, checked: Bool, id: String?) {
        super.init(frame: .zero)
        box.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .title2)
        box.setContentHuggingPriority(.required, for: .horizontal)
        var views: [UIView] = [box]
        if let title {
            views.append(UKSELSwitches.text(title))
            accessibilityLabel = title
        }
        let row = UIStackView(views, axis: .horizontal, spacing: 12, alignment: .center)
        row.isUserInteractionEnabled = false
        addSubview(row)
        row.pin(to: self, insets: NSDirectionalEdgeInsets(top: 10, leading: 0, bottom: 10, trailing: 0))
        isAccessibilityElement = true
        accessibilityIdentifier = id
        isSelected = checked
        addAction(UIAction { [weak self] _ in
            guard let self else { return }
            isSelected.toggle()
            sendActions(for: .valueChanged)
        }, for: .touchUpInside)
        update()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override var isSelected: Bool {
        didSet { update() }
    }

    override var isEnabled: Bool {
        didSet { update() }
    }

    private func update() {
        box.image = UIImage(systemName: isSelected ? "checkmark.square.fill" : "square")
        box.tintColor = isSelected ? UKTheme.primary : UKTheme.outline
        alpha = isEnabled ? 1 : 0.4
        accessibilityTraits = isSelected ? [.button, .selected] : .button
        if !isEnabled { accessibilityTraits.insert(.notEnabled) }
    }
}

enum UKSELSwitches {
    /// A label in a system text style that grows with the text size.
    static func text(_ text: String, style: UIFont.TextStyle = .body) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .preferredFont(forTextStyle: style)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        return label
    }

    /// A label and a switch at the trailing edge, as SwiftUI's `Toggle` puts them.
    static func labeled(_ title: String, on: Bool, enabled: Bool = true, id: String? = nil) -> UIStackView {
        let toggle = UISwitch()
        toggle.isOn = on
        toggle.isEnabled = enabled
        toggle.accessibilityLabel = title
        toggle.accessibilityIdentifier = id
        toggle.setContentHuggingPriority(.required, for: .horizontal)
        return UIStackView([text(title), toggle], axis: .horizontal, spacing: 12, alignment: .center)
    }
}

/// A grouped table of fixed cells inside a catalog row. Put it in a `UKEmbedded`.
final class UKSELStaticTable: UITableView, UITableViewDataSource {
    private let cells: [UITableViewCell]

    init(_ cells: [UITableViewCell]) {
        self.cells = cells
        super.init(frame: .zero, style: .insetGrouped)
        dataSource = self
        sectionHeaderTopPadding = 0
        sectionHeaderHeight = 12
        sectionFooterHeight = 12
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { cells.count }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell { cells[indexPath.row] }
}

/// A table of options with a header, where the chosen option has a checkmark. A tap chooses
/// an option and calls `onChoose`. Used by SEL-02, and by the options screen of SEL-51.
final class UKSELChoiceTable: UITableView, UITableViewDataSource, UITableViewDelegate {
    private let header: String?
    private let options: [String]
    private var chosen: Int
    private let onChoose: (String) -> Void

    init(title: String?, options: [String], chosen: Int, onChoose: @escaping (String) -> Void) {
        header = title
        self.options = options
        self.chosen = chosen
        self.onChoose = onChoose
        super.init(frame: .zero, style: .insetGrouped)
        dataSource = self
        delegate = self
        sectionHeaderTopPadding = 0
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { options.count }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? { header }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
        var content = cell.defaultContentConfiguration()
        content.text = options[indexPath.row]
        cell.contentConfiguration = content
        cell.accessoryType = indexPath.row == chosen ? .checkmark : .none
        cell.accessibilityTraits = indexPath.row == chosen ? [.button, .selected] : .button
        cell.accessibilityIdentifier = "\(accessibilityIdentifier ?? "option")-\(options[indexPath.row])"
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let previous = chosen
        chosen = indexPath.row
        reloadRows(at: [IndexPath(row: previous, section: 0), indexPath].uniqued(), with: .none)
        onChoose(options[chosen])
    }
}

private extension Array where Element == IndexPath {
    func uniqued() -> [IndexPath] {
        var seen = Set<IndexPath>()
        return filter { seen.insert($0).inserted }
    }
}

/// SEL-04: every kind of slider, each with the line that reports its value.
private final class UKSELSliders: UIView {
    private let column = UIStackView([], spacing: 4)

    init() {
        super.init(frame: .zero)
        addSubview(column)
        column.pin(to: self)

        let continuousReadout = UKReadout()
        let continuous = slider(value: 0.35, id: "SEL-04-continuous", label: "Opacity")
        // The line says "dragging" from the touch that starts a drag to the one that ends it.
        let reportContinuous = { [weak continuousReadout, weak continuous] (dragging: Bool?) in
            guard let continuous else { return }
            let isDragging = dragging ?? continuous.isTracking
            continuousReadout?.text = "value: \(String(format: "%.2f", continuous.value))\(isDragging ? ", dragging" : "")"
        }
        continuous.addAction(UIAction { _ in reportContinuous(nil) }, for: .valueChanged)
        continuous.addAction(UIAction { _ in reportContinuous(true) }, for: .touchDown)
        continuous.addAction(UIAction { _ in reportContinuous(false) }, for: [.touchUpInside, .touchUpOutside, .touchCancel])
        reportContinuous(false)
        add("Continuous", continuous, continuousReadout)

        let steppedReadout = UKReadout("value: 40")
        let stepped = slider(value: 40, id: "SEL-04-stepped", label: "Discount")
        stepped.maximumValue = 100
        stepped.value = 40
        stepped.addAction(UIAction { [weak steppedReadout] action in
            guard let slider = action.sender as? UISlider else { return }
            slider.value = (slider.value / 10).rounded() * 10
            steppedReadout?.text = "value: \(Int(slider.value))"
        }, for: .valueChanged)
        add("In steps of 10, from 0 to 100", stepped, steppedReadout)

        let lateReadout = UKReadout("value: 0.50")
        let late = slider(value: 0.5, id: "SEL-04-not-continuous", label: "Brightness")
        late.isContinuous = false
        late.addAction(UIAction { [weak lateReadout] action in
            guard let slider = action.sender as? UISlider else { return }
            lateReadout?.text = "value: \(String(format: "%.2f", slider.value)), sent when the finger lifted"
        }, for: .valueChanged)
        add("isContinuous off: the value is sent when the finger lifts", late, lateReadout)

        let volume = slider(value: 0.6, id: "SEL-04-images", label: "Volume")
        volume.minimumValueImage = UIImage(systemName: "speaker")
        volume.maximumValueImage = UIImage(systemName: "speaker.wave.3")
        add("minimumValueImage and maximumValueImage", volume)

        let tinted = slider(value: 0.5, id: "SEL-04-tinted", label: "Tinted")
        tinted.minimumTrackTintColor = UKTheme.accent
        tinted.maximumTrackTintColor = UKTheme.accentContainer
        tinted.thumbTintColor = UKTheme.primary
        add("minimumTrackTintColor, maximumTrackTintColor and thumbTintColor", tinted)

        let thumb = slider(value: 0.3, id: "SEL-04-thumb", label: "With a thumb picture")
        let picture = UIImage(systemName: "circle.circle.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 26))
        thumb.setThumbImage(picture?.withTintColor(UKTheme.accent, renderingMode: .alwaysOriginal), for: .normal)
        add("setThumbImage: a symbol as the thumb", thumb)

        let disabled = slider(value: 0.5, id: nil, label: "Disabled")
        disabled.isEnabled = false
        add("Disabled", disabled)

        column.addArrangedSubview(UKCaption("trackConfiguration with tick marks: shoe sizes 36 to 44"))
        if #available(iOS 26, *) {
            let ticksReadout = UKReadout()
            let ticked = slider(value: 0.5, id: "SEL-04-ticks", label: "Shoe size")
            ticked.trackConfiguration = UISlider.TrackConfiguration(numberOfTicks: 5)
            let report = { [weak ticksReadout] (value: Float) in
                ticksReadout?.text = "value: \(String(format: "%.1f", 36 + value * 8))"
            }
            report(ticked.value)
            ticked.addAction(UIAction { action in
                guard let slider = action.sender as? UISlider else { return }
                report(slider.value)
            }, for: .valueChanged)
            column.addArrangedSubview(ticked)
            column.addArrangedSubview(ticksReadout)
        } else {
            column.addArrangedSubview(UKNeedsNewerSystem(version: "26"))
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func slider(value: Float, id: String?, label: String) -> UISlider {
        let slider = UISlider()
        slider.value = value
        slider.accessibilityIdentifier = id
        slider.accessibilityLabel = label
        return slider
    }

    private func add(_ caption: String, _ views: UIView...) {
        column.addArrangedSubview(UKCaption(caption))
        views.forEach(column.addArrangedSubview)
    }
}
