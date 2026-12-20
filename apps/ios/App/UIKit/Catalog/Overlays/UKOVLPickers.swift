import UIKit

// Rows OVL-08, OVL-09, OVL-10 and OVL-U04: the date pickers, the wheels and the calendar.
// A compact date picker opens its calendar or its wheels in an overlay of the system's own.

private enum Dates {
    static let today = Calendar.current.startOfDay(for: .now)
    static let inThirtyDays = Calendar.current.date(byAdding: .day, value: 30, to: today) ?? today

    static func at(hour: Int, minute: Int) -> Date {
        Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: .now) ?? .now
    }
}

extension UKOverlaysSectionController {
    // MARK: - OVL-08

    /// `UIDatePicker` for dates: compact, which opens a calendar over the screen; one limited
    /// to 30 days; inline, the calendar in the page; and a calendar view that picks many days.
    func datePickersRow() -> UKElementRow {
        let row = UKElementRow(id: "OVL-08", title: "DatePicker for dates")

        row.caption("Compact: the date opens a calendar in a popup")
        let compact = Self.datePicker(mode: .date, style: .compact, date: Dates.today, id: "OVL-08-compact")
        row.add(Self.labeled("Delivery date", compact), fullWidth: true)

        row.caption("With a limit: today and the 30 days after it")
        let limited = Self.datePicker(mode: .date, style: .compact, date: Dates.today, id: "OVL-08-limited")
        limited.minimumDate = Dates.today
        limited.maximumDate = Dates.inThirtyDays
        row.add(Self.labeled("Pick-up date", limited), fullWidth: true)

        row.caption("Inline: the calendar is in the page")
        let inline = Self.datePicker(mode: .date, style: .inline, date: Dates.today, id: "OVL-08-graphical")
        row.add(inline, fullWidth: true)
        let picked = UKReadout()
        let showPicked = { picked.text = "picked: \(inline.date.formatted(date: .abbreviated, time: .omitted))" }
        inline.addAction(UIAction { _ in showPicked() }, for: .valueChanged)
        showPicked()
        row.add(picked)

        row.caption("UICalendarView with many dates: every tap adds or removes a day")
        let many = UKReadout("days picked: 0")
        let calendar = UKOVLCalendar(multiple: true, decorated: false) { count, _ in many.text = "days picked: \(count)" }
        calendar.view.accessibilityIdentifier = "OVL-08-multi"
        keep.append(calendar)
        row.add(calendar.view, fullWidth: true)
        row.add(many)
        return row
    }

    // MARK: - OVL-09

    /// `UIDatePicker` for times: compact time, compact date and time, the time on wheels, and
    /// the count-down mode, which picks a length of time and counts nothing.
    func timePickersRow() -> UKElementRow {
        let row = UKElementRow(id: "OVL-09", title: "DatePicker for times")
        let time = Self.datePicker(mode: .time, style: .compact, date: Dates.at(hour: 9, minute: 30), id: "OVL-09-time")
        row.add(Self.labeled("Delivery time", time), fullWidth: true)
        let both = Self.datePicker(mode: .dateAndTime, style: .compact, date: Dates.at(hour: 18, minute: 0), id: "OVL-09-both")
        row.add(Self.labeled("Date and time", both), fullWidth: true)
        let readout = UKReadout()
        let showTime = { readout.text = "time: \(time.date.formatted(date: .omitted, time: .shortened))" }
        time.addAction(UIAction { _ in showTime() }, for: .valueChanged)
        showTime()
        row.add(readout)

        row.caption("The time on wheels")
        let wheels = Self.datePicker(mode: .time, style: .wheels, date: Dates.at(hour: 9, minute: 30), id: "OVL-09-wheels")
        row.add(wheels, fullWidth: true)

        row.caption("countDownTimer: a length of time, in hours and minutes")
        let countdown = Self.datePicker(mode: .countDownTimer, style: .wheels, date: .now, id: "OVL-09-countdown")
        countdown.countDownDuration = 90 * 60
        row.add(countdown, fullWidth: true)
        let length = UKReadout()
        let showLength = {
            let minutes = Int(countdown.countDownDuration) / 60
            length.text = "length: \(minutes / 60) h \(minutes % 60) min"
        }
        countdown.addAction(UIAction { _ in showLength() }, for: .valueChanged)
        showLength()
        row.add(length)
        return row
    }

    // MARK: - OVL-10

    /// Wheels: a date picker in its wheels style, and a `UIPickerView` of three components
    /// whose colour wheel draws each row with views of the row's own.
    func wheelsRow() -> UKElementRow {
        let row = UKElementRow(id: "OVL-10", title: "Wheels")
        row.caption("UIDatePicker, preferredDatePickerStyle wheels")
        row.add(Self.datePicker(mode: .date, style: .wheels, date: Dates.today, id: "OVL-10-date"), fullWidth: true)
        row.caption("UIPickerView: size, colour and quantity. The colours are views of the row's own")
        let readout = UKReadout()
        let wheels = UKOVLWheels { readout.text = $0 }
        keep.append(wheels)
        row.add(wheels.picker, fullWidth: true)
        row.add(readout)
        return row
    }

    // MARK: - OVL-U04

    /// `UICalendarView`: one day or many, and decorations on some days.
    func calendarRow() -> UKElementRow {
        let row = UKElementRow(
            id: "OVL-U04",
            title: "A calendar",
            note: "UICalendarView picks one day or many. Three days carry a decoration: a dot, a symbol and a view of the row's own."
        )
        let readout = UKReadout()
        let calendar = UKOVLCalendar(multiple: false, decorated: true) { count, multiple in
            readout.text = multiple ? "days picked: \(count)" : "day picked: \(count == 0 ? "none" : "one")"
        }
        calendar.view.accessibilityIdentifier = "OVL-U04-calendar"
        calendar.report()
        keep.append(calendar)
        let mode = UISegmentedControl(items: ["One day", "Many days"])
        mode.selectedSegmentIndex = 0
        mode.accessibilityIdentifier = "OVL-U04-mode"
        mode.addAction(UIAction { [weak calendar, weak mode] _ in
            calendar?.setMultiple(mode?.selectedSegmentIndex == 1)
        }, for: .valueChanged)
        row.add(mode)
        row.add(calendar.view, fullWidth: true)
        row.add(readout)
        return row
    }

    // MARK: - Helpers

    static func datePicker(mode: UIDatePicker.Mode, style: UIDatePickerStyle, date: Date, id: String) -> UIDatePicker {
        let picker = UIDatePicker()
        picker.datePickerMode = mode
        picker.preferredDatePickerStyle = style
        picker.date = date
        picker.accessibilityIdentifier = id
        return picker
    }

    /// A label at the leading edge and a control at the trailing edge, as SwiftUI lays out a
    /// `DatePicker` with a title.
    static func labeled(_ title: String, _ control: UIView) -> UIView {
        let label = UKLabel(title, style: .bodyLarge)
        control.setContentHuggingPriority(.required, for: .horizontal)
        control.setContentCompressionResistancePriority(.required, for: .horizontal)
        return UIStackView([label, control], axis: .horizontal, spacing: 12, alignment: .center).ukOVLStacksAtAccessibilitySizes()
    }
}

/// A calendar view with one day or many to pick, and its delegates.
final class UKOVLCalendar: NSObject, UICalendarViewDelegate, UICalendarSelectionSingleDateDelegate, UICalendarSelectionMultiDateDelegate {
    let view = UICalendarView()
    private let decorated: Bool
    private let changed: (Int, Bool) -> Void
    private var single: UICalendarSelectionSingleDate?
    private var many: UICalendarSelectionMultiDate?

    init(multiple: Bool, decorated: Bool, changed: @escaping (Int, Bool) -> Void) {
        self.decorated = decorated
        self.changed = changed
        super.init()
        view.calendar = Calendar.current
        view.locale = Locale.current
        view.fontDesign = .rounded
        view.delegate = decorated ? self : nil
        setMultiple(multiple)
    }

    func setMultiple(_ multiple: Bool) {
        if multiple {
            let selection = UICalendarSelectionMultiDate(delegate: self)
            many = selection
            single = nil
            view.selectionBehavior = selection
        } else {
            let selection = UICalendarSelectionSingleDate(delegate: self)
            single = selection
            many = nil
            view.selectionBehavior = selection
        }
        report()
    }

    func report() {
        changed(many?.selectedDates.count ?? (single?.selectedDate == nil ? 0 : 1), many != nil)
    }

    func dateSelection(_ selection: UICalendarSelectionSingleDate, didSelectDate dateComponents: DateComponents?) {
        report()
    }

    func multiDateSelection(_ selection: UICalendarSelectionMultiDate, didSelectDate dateComponents: DateComponents) {
        report()
    }

    func multiDateSelection(_ selection: UICalendarSelectionMultiDate, didDeselectDate dateComponents: DateComponents) {
        report()
    }

    /// The 5th of each month has a dot, the 12th a symbol and the 20th a view of the row's own.
    func calendarView(_ calendarView: UICalendarView, decorationFor dateComponents: DateComponents) -> UICalendarView.Decoration? {
        guard decorated else { return nil }
        switch dateComponents.day {
        case 5:
            return .default(color: UKTheme.accent, size: .medium)
        case 12:
            return .image(UIImage(systemName: "shippingbox.fill"), color: .systemBlue, size: .small)
        case 20:
            return .customView {
                let label = UILabel()
                label.text = "Sale"
                label.font = UIFont.preferredFont(forTextStyle: .caption2)
                label.adjustsFontForContentSizeCategory = true
                label.textColor = UKTheme.onAccentContainer
                label.backgroundColor = UKTheme.accentContainer
                label.layer.cornerRadius = 4
                label.layer.masksToBounds = true
                return label
            }
        default:
            return nil
        }
    }
}

/// The three wheels of OVL-10: size, colour and quantity.
final class UKOVLWheels: NSObject, UIPickerViewDataSource, UIPickerViewDelegate {
    let picker = UIPickerView()
    private let changed: (String) -> Void
    private let sizes = ["XS", "S", "M", "L", "XL", "XXL"]
    private let colors: [(String, UInt32)] = [("Ink", 0x1B1B1B), ("Chalk", 0xF1EEE8), ("Sand", 0xD9C7A7), ("Sage", 0x8DB3A6), ("Scarlet", 0xC4161C)]
    private let quantities = Array(1...9)

    init(changed: @escaping (String) -> Void) {
        self.changed = changed
        super.init()
        picker.dataSource = self
        picker.delegate = self
        picker.accessibilityIdentifier = "OVL-10-size"
        picker.selectRow(2, inComponent: 0, animated: false)
        report()
    }

    func numberOfComponents(in pickerView: UIPickerView) -> Int { 3 }

    func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int {
        switch component {
        case 0: sizes.count
        case 1: colors.count
        default: quantities.count
        }
    }

    func pickerView(_ pickerView: UIPickerView, rowHeightForComponent component: Int) -> CGFloat {
        max(36, UIFont.preferredFont(forTextStyle: .body, compatibleWith: pickerView.traitCollection).lineHeight + 12)
    }

    func pickerView(_ pickerView: UIPickerView, viewForRow row: Int, forComponent component: Int, reusing view: UIView?) -> UIView {
        let label = UILabel()
        label.font = UIFont.preferredFont(forTextStyle: .body, compatibleWith: pickerView.traitCollection)
        label.textColor = UKTheme.onSurface
        label.textAlignment = .center
        switch component {
        case 0:
            label.text = sizes[row]
            return label
        case 1:
            // A swatch and a name: a view of the row's own, not just a title.
            label.text = colors[row].0
            label.textAlignment = .natural
            let swatch = UIView()
            swatch.backgroundColor = UIColor(hex: colors[row].1)
            swatch.layer.cornerRadius = 7
            swatch.layer.borderWidth = 1
            swatch.layer.borderColor = UKTheme.outline.resolvedColor(with: pickerView.traitCollection).cgColor
            swatch.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([swatch.widthAnchor.constraint(equalToConstant: 14), swatch.heightAnchor.constraint(equalToConstant: 14)])
            return UIStackView([swatch, label], axis: .horizontal, spacing: 8, alignment: .center)
        default:
            label.text = String(quantities[row])
            return label
        }
    }

    func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
        report()
    }

    private func report() {
        let size = sizes[max(0, picker.selectedRow(inComponent: 0))]
        let color = colors[max(0, picker.selectedRow(inComponent: 1))].0
        let quantity = quantities[max(0, picker.selectedRow(inComponent: 2))]
        changed("size: \(size) · colour: \(color) · quantity: \(quantity)")
    }
}
