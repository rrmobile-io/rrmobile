import UIKit

/// The list of the UIKit catalog's sections. Sections that are not built yet are shown but disabled.
final class UKCatalogController: UKController, UITableViewDataSource, UITableViewDelegate {
    private let table = UITableView(frame: .zero, style: .plain)
    private let sections = UKCatalogSections.all

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Catalog"
        navigationItem.largeTitleDisplayMode = .never
        screenName = "uikit/catalog"
        view.accessibilityIdentifier = "CATALOG"
        table.dataSource = self
        table.delegate = self
        table.backgroundColor = UKTheme.background
        view.addSubview(table)
        table.pin(to: view)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if let selected = table.indexPathForSelectedRow { table.deselectRow(at: selected, animated: animated) }
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { sections.count }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let section = sections[indexPath.row]
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
        cell.backgroundColor = UKTheme.background
        cell.accessoryType = .disclosureIndicator
        cell.accessibilityIdentifier = "CATALOG-\(section.code)"
        let chip = UKCodeChip(section.code)
        let title = UKLabel(section.title, style: .bodyLarge)
        let count = UKLabel("\(section.elements) elements", style: .bodySmall, color: UKTheme.onSurfaceVariant)
        let texts = UIStackView([title, count], spacing: 2)
        let row = UIStackView([chip, texts], axis: .horizontal, spacing: 16, alignment: .center)
        if !section.built {
            let later = UKLabel("Not built yet", style: .bodySmall, color: UKTheme.onSurfaceVariant)
            later.setContentHuggingPriority(.required, for: .horizontal)
            row.addArrangedSubview(later)
            cell.contentView.alpha = 0.5
            cell.selectionStyle = .none
        }
        chip.setContentHuggingPriority(.required, for: .horizontal)
        cell.contentView.addSubview(row)
        row.pin(to: cell.contentView.layoutMarginsGuide, insets: NSDirectionalEdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
        return cell
    }

    func tableView(_ tableView: UITableView, willSelectRowAt indexPath: IndexPath) -> IndexPath? {
        sections[indexPath.row].built ? indexPath : nil
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        navigationController?.pushViewController(UKCatalogSections.controller(for: sections[indexPath.row].code), animated: true)
    }
}
