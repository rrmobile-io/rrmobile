import SwiftUI
import UIKit

/// The settings and SDK panel of the UIKit side, as an inset grouped table. It holds the same
/// settings and buttons as the SwiftUI side's `SettingsSheet`, with the same identifiers, and
/// changes the same `AppSettings`.
final class UKSettingsController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    private let table = UITableView(frame: .zero, style: .insetGrouped)
    private var observer: UKObserver?
    private var rowCount = 0
    private let sizes = DynamicTypeSize.allCases

    private let theme = UISegmentedControl(items: ThemeMode.allCases.map(\.rawValue))
    private let rightToLeft = UISwitch()
    private let followsPhone = UISwitch()
    private let sizeLabel = UKLabel(style: .titleSmall)
    private let sizeSlider = UISlider()
    private let status = UKLabel(style: .bodyMedium, color: UKTheme.onSurfaceVariant)

    private enum Row {
        case theme, rightToLeft, followsPhone, size, recording, customEvent, allControls
    }

    private var sections: [(header: String, footer: String?, rows: [Row])] {
        [
            ("Theme", nil, [.theme, .rightToLeft]),
            ("Text size", nil, AppSettings.shared.textSize == nil ? [.followsPhone] : [.followsPhone, .size]),
            ("SDK panel", "The rest are in the catalog's SDK section.", [.recording, .customEvent, .allControls]),
        ]
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Settings"
        view.accessibilityIdentifier = "SETTINGS"
        view.backgroundColor = UKTheme.background
        let done = UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak self] _ in self?.dismiss(animated: true) })
        done.accessibilityIdentifier = "SETTINGS-done"
        navigationItem.rightBarButtonItem = done

        table.dataSource = self
        table.delegate = self
        table.backgroundColor = UKTheme.background
        view.addSubview(table)
        table.pin(to: view)

        theme.accessibilityIdentifier = "THM-02-theme"
        theme.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            let mode = ThemeMode.allCases[self.theme.selectedSegmentIndex]
            // An observable value reports every write, even of the value it has.
            if AppSettings.shared.themeMode != mode { AppSettings.shared.themeMode = mode }
        }, for: .valueChanged)
        rightToLeft.accessibilityIdentifier = "THM-04-rtl"
        rightToLeft.addAction(UIAction { [weak self] _ in
            let on = self?.rightToLeft.isOn ?? false
            if AppSettings.shared.rightToLeft != on { AppSettings.shared.rightToLeft = on }
        }, for: .valueChanged)
        followsPhone.accessibilityIdentifier = "THM-03-system"
        followsPhone.addAction(UIAction { [weak self] _ in
            let size: DynamicTypeSize? = (self?.followsPhone.isOn ?? true) ? nil : .large
            if (AppSettings.shared.textSize == nil) != (size == nil) { AppSettings.shared.textSize = size }
        }, for: .valueChanged)
        sizeSlider.accessibilityIdentifier = "THM-03-text-size"
        sizeSlider.minimumValue = 0
        sizeSlider.maximumValue = Float(sizes.count - 1)
        sizeSlider.minimumValueImage = UIImage(systemName: "textformat.size.smaller")
        sizeSlider.maximumValueImage = UIImage(systemName: "textformat.size.larger")
        sizeSlider.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            let index = Int(self.sizeSlider.value.rounded())
            self.sizeSlider.value = Float(index)
            if AppSettings.shared.textSize != self.sizes[index] {
                AppSettings.shared.textSize = self.sizes[index]
            }
        }, for: .valueChanged)

        observer = UKObserver { [weak self] in
            guard let self else { return }
            let settings = AppSettings.shared
            self.theme.selectedSegmentIndex = ThemeMode.allCases.firstIndex(of: settings.themeMode) ?? 0
            self.rightToLeft.isOn = settings.rightToLeft
            self.followsPhone.isOn = settings.textSize == nil
            self.sizeLabel.text = settings.textSize?.label ?? ""
            if let size = settings.textSize, let index = self.sizes.firstIndex(of: size), !self.sizeSlider.isTracking {
                self.sizeSlider.value = Float(index)
            }
            self.status.text = Recording.statusText
            // The size row comes and goes with "Follow the phone". Only that row changes, so the
            // switch above it stays where the finger is.
            let count = self.sections[1].rows.count
            if self.rowCount != 0, count != self.rowCount {
                let row = [IndexPath(row: 1, section: 1)]
                if count > self.rowCount {
                    self.table.insertRows(at: row, with: .automatic)
                } else {
                    self.table.deleteRows(at: row, with: .automatic)
                }
            }
            self.rowCount = count
        }
    }

    func numberOfSections(in tableView: UITableView) -> Int { sections.count }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { sections[section].rows.count }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? { sections[section].header }

    func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? { sections[section].footer }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
        cell.selectionStyle = .none
        switch sections[indexPath.section].rows[indexPath.row] {
        case .theme:
            embed(theme, in: cell)
        case .rightToLeft:
            label(cell, "Right-to-left layout", "Mirrors every screen.")
            cell.accessoryView = rightToLeft
        case .followsPhone:
            label(cell, "Follow the phone", "Uses the text size from the Settings app.")
            cell.accessoryView = followsPhone
        case .size:
            embed(UIStackView([sizeLabel, sizeSlider], spacing: 8), in: cell)
        case .recording:
            let buttons = ["Start", "Pause", "Resume", "Stop"].map { title in
                var configuration = UIButton.Configuration.bordered()
                configuration.title = title
                configuration.buttonSize = .small
                let button = UIButton(configuration: configuration, primaryAction: UIAction { _ in
                    switch title {
                    case "Start": Recording.start()
                    case "Pause": Recording.pause()
                    case "Resume": Recording.resume()
                    default: Recording.stop()
                    }
                })
                button.accessibilityIdentifier = "SDK-01-\(title.lowercased())"
                return button
            }
            let icon = UIImageView(image: UIImage(systemName: "record.circle"))
            icon.tintColor = UKTheme.onSurfaceVariant
            icon.setContentHuggingPriority(.required, for: .horizontal)
            let line = UIStackView([icon, status], axis: .horizontal, spacing: 8, alignment: .center)
            let row = UIStackView(buttons, axis: .horizontal, spacing: 8, alignment: .center)
            embed(UIStackView([line, row], spacing: 12, alignment: .leading), in: cell)
        case .customEvent:
            cell.textLabel?.text = "Custom event"
            cell.textLabel?.textColor = UKTheme.primary
            cell.accessibilityIdentifier = "SDK-04-custom-event"
            cell.selectionStyle = .default
        case .allControls:
            cell.textLabel?.text = "All SDK controls"
            cell.textLabel?.textColor = UKTheme.primary
            cell.accessibilityIdentifier = "SETTINGS-sdk-controls"
            cell.selectionStyle = .default
        }
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        switch sections[indexPath.section].rows[indexPath.row] {
        case .customEvent:
            Recording.sendDemoEvent()
        case .allControls:
            dismiss(animated: true) {
                UKRouter.shared.open("catalog/SDK")
            }
        default:
            break
        }
    }

    private func label(_ cell: UITableViewCell, _ title: String, _ detail: String) {
        cell.textLabel?.text = title
        cell.detailTextLabel?.text = detail
        cell.detailTextLabel?.textColor = .secondaryLabel
        cell.detailTextLabel?.numberOfLines = 0
    }

    private func embed(_ view: UIView, in cell: UITableViewCell) {
        cell.contentView.addSubview(view)
        view.pin(to: cell.contentView.layoutMarginsGuide, insets: NSDirectionalEdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
    }
}
