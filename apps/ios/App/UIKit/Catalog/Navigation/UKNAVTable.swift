import UIKit

/// A grouped table with fixed content, which most screens of the section "Navigation and bars"
/// are made of: a few controls with a footer, and rows to scroll. As the screen's own scroll
/// view, it is the one the navigation bar watches: a large title shrinks and an edge effect
/// shows when it scrolls.
final class UKNAVTable: UITableView, UITableViewDataSource, UITableViewDelegate {
    enum Row {
        /// A view of the screen's own, such as a switch with its title.
        case view(UIView)
        /// A title and a value, in the system's value cell.
        case value(String, String)
        /// A line of text.
        case text(String)
        /// A row that does something when tapped, drawn in the tint.
        case action(String, id: String, enabled: Bool = true, handler: () -> Void)
        /// A row that opens another screen, with a chevron.
        case link(String, id: String, handler: () -> Void)
    }

    struct Section {
        var header: String?
        var footer: String?
        var rows: [Row]
    }

    var sections: [Section] {
        didSet { reloadData() }
    }

    init(_ sections: [Section]) {
        self.sections = sections
        super.init(frame: .zero, style: .insetGrouped)
        dataSource = self
        delegate = self
        backgroundColor = UKTheme.background
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    /// Order lines, the rows to scroll that every screen of the section has.
    static func orderRows(_ count: Int = 30) -> [Row] {
        (1...count).map { .value("Order RR-\(10500 - $0 * 7)", "$\(40 + $0 * 3).00") }
    }

    /// Plain numbered rows, as the tab pages have.
    static func numberedRows(_ title: String, count: Int) -> [Row] {
        (1...count).map { .text("\(title) row \($0)") }
    }

    func numberOfSections(in tableView: UITableView) -> Int { sections.count }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { sections[section].rows.count }

    // Headers and footers are drawn with list content configurations, which follow the text
    // size the app sets on the window. The titles a table draws by itself follow only the phone's.

    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        sections[section].header.map { headerFooter($0, configuration: .groupedHeader()) }
    }

    func tableView(_ tableView: UITableView, viewForFooterInSection section: Int) -> UIView? {
        sections[section].footer.map { headerFooter($0, configuration: .groupedFooter()) }
    }

    private func headerFooter(_ text: String, configuration: UIListContentConfiguration) -> UIView {
        let view = UITableViewHeaderFooterView(reuseIdentifier: nil)
        var content = configuration
        content.text = text
        view.contentConfiguration = content
        return view
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
        cell.backgroundColor = UKTheme.surfaceContainerLowest
        cell.selectionStyle = .none
        switch sections[indexPath.section].rows[indexPath.row] {
        case .view(let view):
            view.removeFromSuperview()
            cell.contentView.addSubview(view)
            view.pin(to: cell.contentView.layoutMarginsGuide, insets: NSDirectionalEdgeInsets(top: 2, leading: 0, bottom: 2, trailing: 0))
        case .value(let title, let value):
            var content = UIListContentConfiguration.valueCell()
            content.text = title
            content.secondaryText = value
            cell.contentConfiguration = content
        case .text(let text):
            var content = cell.defaultContentConfiguration()
            content.text = text
            cell.contentConfiguration = content
        case .action(let title, let id, let enabled, _):
            var content = cell.defaultContentConfiguration()
            content.text = title
            content.textProperties.color = enabled ? tintColor : .tertiaryLabel
            cell.contentConfiguration = content
            cell.accessibilityIdentifier = id
            cell.accessibilityTraits = enabled ? .button : [.button, .notEnabled]
            cell.selectionStyle = enabled ? .default : .none
        case .link(let title, let id, _):
            var content = cell.defaultContentConfiguration()
            content.text = title
            cell.contentConfiguration = content
            cell.accessoryType = .disclosureIndicator
            cell.accessibilityIdentifier = id
            cell.selectionStyle = .default
        }
        return cell
    }

    func tableView(_ tableView: UITableView, willSelectRowAt indexPath: IndexPath) -> IndexPath? {
        switch sections[indexPath.section].rows[indexPath.row] {
        case .action(_, _, let enabled, _): enabled ? indexPath : nil
        case .link: indexPath
        default: nil
        }
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        switch sections[indexPath.section].rows[indexPath.row] {
        case .action(_, _, _, let handler), .link(_, _, let handler): handler()
        default: break
        }
    }
}

/// A title and a value on one line, whose value the screen changes: a readout inside a table.
final class UKNAVValueLine: UIView {
    private let valueLabel: UKLabel

    var value: String {
        get { valueLabel.text ?? "" }
        set { valueLabel.text = newValue }
    }

    init(_ title: String, value: String, id: String? = nil) {
        valueLabel = UKLabel(value, style: .bodyLarge, color: .secondaryLabel)
        super.init(frame: .zero)
        let titleLabel = UKLabel(title, style: .bodyLarge, color: .label)
        valueLabel.textAlignment = .natural
        valueLabel.setContentHuggingPriority(.required, for: .horizontal)
        valueLabel.accessibilityIdentifier = id
        let row = UIStackView([titleLabel, valueLabel], axis: .horizontal, spacing: 12, alignment: .firstBaseline)
        addSubview(row)
        row.pin(to: self, insets: NSDirectionalEdgeInsets(top: 9, leading: 0, bottom: 9, trailing: 0))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// A screen of the section made of one `UKNAVTable`, with the settings button. Screens that
/// rows open (`UKDemoController`) and the pages of covers use the same table.
extension UIViewController {
    func ukNAVInstall(_ table: UKNAVTable) {
        view.addSubview(table)
        table.pin(to: view)
    }
}
