import Kingfisher
import UIKit

// The screens that rows of section SCR open: lists that need the whole screen, a navigation
// bar above them, or more rows than a box in the section's column can show.

// MARK: - SCR-01-list

/// 1,000 mixed rows in a plain table, in 20 sections whose headers stay at the top while their
/// rows scroll under them.
final class UKSCRThousandTableController: UKDemoController, UITableViewDataSource {
    private let table = UITableView(frame: .zero, style: .plain)

    init() {
        super.init(title: "1,000 rows in a table view", id: "SCR-01-list")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        table.dataSource = self
        table.backgroundColor = UKTheme.background
        table.accessibilityIdentifier = "SCR-01-list-table"
        table.register(UITableViewCell.self, forCellReuseIdentifier: "text")
        table.register(UKSCRPhotoCell.self, forCellReuseIdentifier: UKSCRPhotoCell.reuseIdentifier)
        view.addSubview(table)
        table.pin(to: view)
    }

    func numberOfSections(in tableView: UITableView) -> Int {
        20
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        50
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        UKSCRData.sectionTitle(section)
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let number = indexPath.section * 50 + indexPath.row + 1
        if number.isMultiple(of: 4) {
            let cell = tableView.dequeueReusableCell(withIdentifier: UKSCRPhotoCell.reuseIdentifier, for: indexPath) as! UKSCRPhotoCell
            cell.show("Row \(number): a photo", photo: UKSCRData.photo(number))
            cell.accessibilityIdentifier = "row-\(number)"
            cell.backgroundColor = .clear
            return cell
        }
        let cell = tableView.dequeueReusableCell(withIdentifier: "text", for: indexPath)
        let base: UIListContentConfiguration = number % 4 == 2 ? .subtitleCell() : number % 4 == 3 ? .valueCell() : .cell()
        cell.contentConfiguration = UKSCRData.textContent(number, base: base)
        cell.accessibilityIdentifier = "row-\(number)"
        cell.backgroundColor = .clear
        return cell
    }
}

// MARK: - SCR-01-lazy

/// 1,000 mixed rows in a collection view list with pinned headers, and a bar that counts the
/// cells on screen and the cells made so far: a few dozen cells hold all 1,000 rows.
final class UKSCRThousandListController: UKDemoController, UICollectionViewDataSource, UICollectionViewDelegate {
    private var list: UICollectionView!
    private let bar = UIVisualEffectView(effect: UIBlurEffect(style: .systemChromeMaterial))
    private let count = UKReadout()
    private var made = 0
    private var textCell: UICollectionView.CellRegistration<UICollectionViewListCell, Int>!
    private var photoCell: UICollectionView.CellRegistration<UKSCRListPhotoCell, Int>!
    private var header: UICollectionView.SupplementaryRegistration<UICollectionViewListCell>!

    init() {
        super.init(title: "1,000 rows in a collection view", id: "SCR-01-lazy")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        let layout = UICollectionViewCompositionalLayout { _, environment in
            var configuration = UICollectionLayoutListConfiguration(appearance: .plain)
            configuration.headerMode = .supplementary
            configuration.backgroundColor = UKTheme.background
            let section = NSCollectionLayoutSection.list(using: configuration, layoutEnvironment: environment)
            for item in section.boundarySupplementaryItems {
                item.pinToVisibleBounds = true
                item.zIndex = 2
            }
            return section
        }
        list = UICollectionView(frame: .zero, collectionViewLayout: layout)
        list.accessibilityIdentifier = "SCR-01-lazy-list"
        textCell = UICollectionView.CellRegistration { [weak self] cell, _, number in
            if cell.tag == 0 {
                cell.tag = 1
                self?.made += 1
            }
            let base: UIListContentConfiguration = number % 4 == 2 ? .subtitleCell() : number % 4 == 3 ? .valueCell() : .cell()
            cell.contentConfiguration = UKSCRData.textContent(number, base: base)
            cell.accessibilityIdentifier = "row-\(number)"
        }
        photoCell = UICollectionView.CellRegistration { [weak self] cell, _, number in
            if cell.tag == 0 {
                cell.tag = 1
                self?.made += 1
            }
            cell.show("Row \(number): a photo", photo: UKSCRData.photo(number))
            cell.accessibilityIdentifier = "row-\(number)"
        }
        header = UICollectionView.SupplementaryRegistration(elementKind: UICollectionView.elementKindSectionHeader) { view, _, indexPath in
            var content = UIListContentConfiguration.plainHeader()
            content.text = UKSCRData.sectionTitle(indexPath.section)
            view.contentConfiguration = content
            var background = UIBackgroundConfiguration.clear()
            background.customView = UIVisualEffectView(effect: UIBlurEffect(style: .systemChromeMaterial))
            view.backgroundConfiguration = background
        }
        list.dataSource = self
        list.delegate = self
        view.addSubview(list)
        list.pin(to: view)

        count.accessibilityIdentifier = "SCR-01-lazy-count"
        // A bar over the content stops growing at a size that leaves the content room.
        bar.maximumContentSizeCategory = .accessibilityMedium
        count.textAlignment = .center
        bar.contentView.addSubview(count)
        count.translatesAutoresizingMaskIntoConstraints = false
        bar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(bar)
        NSLayoutConstraint.activate([
            bar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bar.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            count.topAnchor.constraint(equalTo: bar.contentView.topAnchor, constant: 10),
            count.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            count.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
            count.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -10),
        ])
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let bottom = max(0, bar.frame.height - view.safeAreaInsets.bottom)
        if abs(list.contentInset.bottom - bottom) > 0.5 {
            list.contentInset.bottom = bottom
            list.verticalScrollIndicatorInsets.bottom = bottom
        }
        updateCount()
    }

    private func updateCount() {
        let text = "cells on screen: \(list.visibleCells.count) · cells made: \(made) · rows: 1,000"
        if count.text != text { count.text = text }
    }

    func numberOfSections(in collectionView: UICollectionView) -> Int {
        20
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        50
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let number = indexPath.section * 50 + indexPath.item + 1
        if number.isMultiple(of: 4) {
            return collectionView.dequeueConfiguredReusableCell(using: photoCell, for: indexPath, item: number)
        }
        return collectionView.dequeueConfiguredReusableCell(using: textCell, for: indexPath, item: number)
    }

    func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView {
        collectionView.dequeueConfiguredReusableSupplementary(using: header, for: indexPath)
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        updateCount()
    }
}

/// A list cell with a photo loaded by Kingfisher and a line of text.
final class UKSCRListPhotoCell: UICollectionViewListCell {
    private let photo = UIImageView()
    private let label = UKLabel(style: .bodyLarge, color: UKTheme.onSurface)

    override init(frame: CGRect) {
        super.init(frame: frame)
        photo.contentMode = .scaleAspectFit
        photo.backgroundColor = UKTheme.surfaceContainerHigh
        photo.layer.cornerRadius = Radius.extraSmall
        photo.clipsToBounds = true
        NSLayoutConstraint.activate([
            photo.widthAnchor.constraint(equalToConstant: 44),
            photo.heightAnchor.constraint(equalToConstant: 44),
        ])
        let line = UIStackView([photo, label], axis: .horizontal, spacing: 12, alignment: .center)
        contentView.addSubview(line)
        line.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            line.leadingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.leadingAnchor),
            line.trailingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.trailingAnchor),
            line.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 8),
            line.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -8),
        ])
        // The separator starts at the text, as in the other rows.
        separatorLayoutGuide.leadingAnchor.constraint(equalTo: label.leadingAnchor).isActive = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func show(_ text: String, photo url: URL) {
        label.text = text
        photo.kf.setImage(with: url)
        photo.recordingImageURL(url)
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        photo.kf.cancelDownloadTask()
        photo.image = nil
    }
}

// MARK: - SCR-07-title

/// A list under a large title, which shrinks into the bar as the list scrolls up.
final class UKSCRLargeTitleController: UKDemoController, UITableViewDataSource {
    private let table = UITableView(frame: .zero, style: .insetGrouped)

    init() {
        super.init(title: "Orders", id: "SCR-07-title", largeTitle: true)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        table.dataSource = self
        table.register(UITableViewCell.self, forCellReuseIdentifier: "row")
        table.accessibilityIdentifier = "SCR-07-list"
        view.addSubview(table)
        table.pin(to: view)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // The app's navigation bar keeps large titles off; this screen turns them on while it shows.
        navigationController?.navigationBar.prefersLargeTitles = true
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.navigationBar.prefersLargeTitles = false
    }

    func numberOfSections(in tableView: UITableView) -> Int {
        2
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        section == 0 ? 1 : 40
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "row", for: indexPath)
        cell.selectionStyle = .none
        if indexPath.section == 0 {
            var content = cell.defaultContentConfiguration()
            content.text = "Scroll up: the large title shrinks into the bar while the list moves under it."
            content.textProperties.color = .secondaryLabel
            cell.contentConfiguration = content
        } else {
            let number = indexPath.row + 1
            var content = UIListContentConfiguration.valueCell()
            content.text = "Order RR-\(10500 - number * 7)"
            content.secondaryText = "$\(40 + number * 3).00"
            cell.contentConfiguration = content
        }
        return cell
    }
}

// MARK: - SCR-10-refresh

/// Orders with a refresh control: pulling the list down, or the Refresh button, turns it for a
/// second and a half, then a new order comes in at the top.
final class UKSCRRefreshController: UKDemoController, UITableViewDataSource {
    private let table = UITableView(frame: .zero, style: .insetGrouped)
    private let refresh = UIRefreshControl()
    private var orders = UKSCRData.orders
    private var refreshes = 0
    private var loading = false

    init() {
        super.init(title: "Pull to refresh", id: "SCR-10-refresh")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        table.dataSource = self
        table.register(UITableViewCell.self, forCellReuseIdentifier: "row")
        table.accessibilityIdentifier = "SCR-10-list"
        refresh.attributedTitle = NSAttributedString(string: "Looking for new orders")
        refresh.accessibilityIdentifier = "SCR-10-control"
        refresh.addAction(UIAction { [weak self] _ in self?.load() }, for: .valueChanged)
        table.refreshControl = refresh
        view.addSubview(table)
        table.pin(to: view)
        let begin = UIBarButtonItem(title: "Refresh", primaryAction: UIAction { [weak self] _ in
            guard let self, !loading else { return }
            refresh.beginRefreshing()
            // beginRefreshing() does not scroll: the control shows only if the list moves down.
            table.setContentOffset(CGPoint(x: 0, y: -table.adjustedContentInset.top - refresh.frame.height), animated: true)
            load()
        })
        begin.accessibilityIdentifier = "SCR-10-begin"
        navigationItem.rightBarButtonItems = (navigationItem.rightBarButtonItems ?? []) + [begin]
    }

    private func load() {
        guard !loading else { return }
        loading = true
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(1500))
            guard let self else { return }
            refreshes += 1
            orders.insert("Order RR-\(10482 + refreshes * 11)", at: 0)
            refresh.endRefreshing()
            loading = false
            table.performBatchUpdates {
                table.insertRows(at: [IndexPath(row: 0, section: 1)], with: .top)
                table.reloadRows(at: [IndexPath(row: 0, section: 0)], with: .none)
            }
        }
    }

    func numberOfSections(in tableView: UITableView) -> Int {
        2
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        section == 0 ? 1 : orders.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        section == 1 ? "Orders" : nil
    }

    func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        section == 0 ? "Pull the list down, or tap Refresh. The indicator turns for a second and a half, then a new order comes in at the top." : nil
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "row", for: indexPath)
        cell.selectionStyle = .none
        if indexPath.section == 0 {
            var content = UIListContentConfiguration.valueCell()
            content.text = "Refreshed"
            content.secondaryText = refreshes == 0 ? "never" : refreshes == 1 ? "once" : "\(refreshes) times"
            cell.contentConfiguration = content
            cell.accessibilityIdentifier = "SCR-10-count"
        } else {
            var content = cell.defaultContentConfiguration()
            content.text = orders[indexPath.row]
            cell.contentConfiguration = content
            cell.accessibilityIdentifier = nil
        }
        return cell
    }
}

// MARK: - SCR-51-styles

/// The same rows in each appearance of a collection view list, with switches for the row
/// separators and the row backgrounds. In the plain appearance the headers stay at the top.
final class UKSCRStylesController: UKDemoController, UICollectionViewDataSource {
    private static let appearances: [(String, UICollectionLayoutListConfiguration.Appearance)] = [
        ("plain", .plain), ("grouped", .grouped), ("insetGrouped", .insetGrouped), ("sidebar", .sidebar), ("sidebarPlain", .sidebarPlain),
    ]
    private let sections: [(String, [String], String?)] = [
        ("Outerwear", ["Wool coat", "Rain jacket", "Quilted vest"], "A footer under the first section."),
        ("Shirts", ["Linen shirt", "Oxford shirt", "Flannel shirt", "Polo shirt"], nil),
        ("Knitwear", ["Merino jumper", "Cable knit", "Cardigan", "Turtleneck", "Fisherman sweater", "Mohair jumper", "Crew neck", "Knitted vest"], nil),
    ]
    private var appearance = UICollectionLayoutListConfiguration.Appearance.insetGrouped
    private var separators = true
    private var backgrounds = false
    private var list: UICollectionView!
    private let strip = UIVisualEffectView(effect: UIBlurEffect(style: .systemChromeMaterial))
    private var cell: UICollectionView.CellRegistration<UICollectionViewListCell, String>!
    private var header: UICollectionView.SupplementaryRegistration<UICollectionViewListCell>!
    private var footer: UICollectionView.SupplementaryRegistration<UICollectionViewListCell>!

    init() {
        super.init(title: "List styles", id: "SCR-51-styles")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        list = UICollectionView(frame: .zero, collectionViewLayout: makeLayout())
        list.accessibilityIdentifier = "SCR-51-list"
        cell = UICollectionView.CellRegistration { [weak self] cell, _, name in
            var content = cell.defaultContentConfiguration()
            content.text = name
            content.image = UIImage(systemName: "tag")
            cell.contentConfiguration = content
            var background = cell.defaultBackgroundConfiguration()
            if self?.backgrounds == true { background.backgroundColor = UKTheme.accentContainer }
            cell.backgroundConfiguration = background
        }
        header = UICollectionView.SupplementaryRegistration(elementKind: UICollectionView.elementKindSectionHeader) { [weak self] view, _, indexPath in
            var content = view.defaultContentConfiguration()
            content.text = self?.sections[indexPath.section].0
            view.contentConfiguration = content
        }
        footer = UICollectionView.SupplementaryRegistration(elementKind: UICollectionView.elementKindSectionFooter) { [weak self] view, _, indexPath in
            var content = view.defaultContentConfiguration()
            content.text = self?.sections[indexPath.section].2
            view.contentConfiguration = content
        }
        list.dataSource = self
        view.addSubview(list)
        list.pin(to: view)

        let style = UIButton(configuration: .bordered())
        style.accessibilityIdentifier = "SCR-51-style"
        style.showsMenuAsPrimaryAction = true
        style.changesSelectionAsPrimaryAction = true
        style.menu = UIMenu(children: Self.appearances.map { name, value in
            UIAction(title: name, state: value == appearance ? .on : .off) { [weak self] _ in
                self?.appearance = value
                self?.relayout()
            }
        })
        let separatorSwitch = UISwitch()
        separatorSwitch.isOn = true
        separatorSwitch.accessibilityIdentifier = "SCR-51-separators"
        separatorSwitch.addAction(UIAction { [weak self, weak separatorSwitch] _ in
            self?.separators = separatorSwitch?.isOn ?? true
            self?.relayout()
        }, for: .valueChanged)
        let backgroundSwitch = UISwitch()
        backgroundSwitch.accessibilityIdentifier = "SCR-51-backgrounds"
        backgroundSwitch.addAction(UIAction { [weak self, weak backgroundSwitch] _ in
            self?.backgrounds = backgroundSwitch?.isOn ?? false
            self?.list.reloadData()
        }, for: .valueChanged)
        func line(_ text: String, _ control: UIView) -> UIView {
            UKLAYControlRow(text, control: control)
        }
        let column = UIStackView([line("appearance", style), line("Row separators", separatorSwitch), line("A background on the rows", backgroundSwitch)], spacing: 6)
        // A bar over the content stops growing at a size that leaves the content room.
        strip.maximumContentSizeCategory = .accessibilityMedium
        strip.contentView.addSubview(column)
        column.translatesAutoresizingMaskIntoConstraints = false
        strip.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(strip)
        NSLayoutConstraint.activate([
            strip.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            strip.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            strip.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            column.topAnchor.constraint(equalTo: strip.contentView.topAnchor, constant: 8),
            column.bottomAnchor.constraint(equalTo: strip.contentView.bottomAnchor, constant: -8),
            column.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            column.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
        ])
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // The strip moves the safe area down, so the list starts under it and scrolls under it.
        let height = strip.bounds.height
        if height > 0, abs(additionalSafeAreaInsets.top - height) > 0.5 {
            additionalSafeAreaInsets.top = height
        }
    }

    private func makeLayout() -> UICollectionViewLayout {
        let appearance = appearance
        let separators = separators
        let sections = sections
        return UICollectionViewCompositionalLayout { index, environment in
            var configuration = UICollectionLayoutListConfiguration(appearance: appearance)
            configuration.showsSeparators = separators
            configuration.separatorConfiguration.color = UKTheme.accent
            configuration.headerMode = .supplementary
            configuration.footerMode = sections[index].2 == nil ? .none : .supplementary
            let section = NSCollectionLayoutSection.list(using: configuration, layoutEnvironment: environment)
            if appearance == .plain {
                for item in section.boundarySupplementaryItems where item.elementKind == UICollectionView.elementKindSectionHeader {
                    item.pinToVisibleBounds = true
                    item.zIndex = 2
                }
            }
            return section
        }
    }

    private func relayout() {
        list.setCollectionViewLayout(makeLayout(), animated: false)
        list.reloadData()
    }

    func numberOfSections(in collectionView: UICollectionView) -> Int {
        sections.count
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        sections[section].1.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        collectionView.dequeueConfiguredReusableCell(using: cell, for: indexPath, item: sections[indexPath.section].1[indexPath.item])
    }

    func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView {
        if kind == UICollectionView.elementKindSectionFooter {
            return collectionView.dequeueConfiguredReusableSupplementary(using: footer, for: indexPath)
        }
        return collectionView.dequeueConfiguredReusableSupplementary(using: header, for: indexPath)
    }
}

// MARK: - SCR-53-index

/// A table with one section for each letter, and the letters along the trailing edge.
final class UKSCRIndexController: UKDemoController, UITableViewDataSource {
    private let table = UITableView(frame: .zero, style: .plain)
    private let sections = Dictionary(grouping: UKSCRData.words) { String($0.prefix(1)) }.sorted { $0.key < $1.key }

    init() {
        super.init(title: "Section index", id: "SCR-53-index")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        table.dataSource = self
        table.register(UITableViewCell.self, forCellReuseIdentifier: "row")
        table.sectionIndexColor = .systemBlue
        table.backgroundColor = UKTheme.background
        table.accessibilityIdentifier = "SCR-53-index-list"
        view.addSubview(table)
        table.pin(to: view)
    }

    func numberOfSections(in tableView: UITableView) -> Int {
        sections.count
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        sections[section].value.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        sections[section].key
    }

    func sectionIndexTitles(for tableView: UITableView) -> [String]? {
        sections.map(\.key)
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "row", for: indexPath)
        var content = cell.defaultContentConfiguration()
        content.text = sections[indexPath.section].value[indexPath.row]
        cell.contentConfiguration = content
        cell.backgroundColor = .clear
        return cell
    }
}

// MARK: - SCR-54-edge

/// A list under a strip of controls, with the style of the effect the system draws where the
/// content meets the bar.
@available(iOS 26, *)
final class UKSCREdgeController: UKDemoController, UITableViewDataSource {
    private let table = UITableView(frame: .zero, style: .plain)
    private let strip = UIView()

    init() {
        super.init(title: "Scroll edge effect", id: "SCR-54-edge")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        table.dataSource = self
        table.register(UITableViewCell.self, forCellReuseIdentifier: "row")
        table.backgroundColor = UKTheme.background
        table.accessibilityIdentifier = "SCR-54-edge-list"
        view.addSubview(table)
        table.pin(to: view)

        let styles: [(String, UIScrollEdgeEffect.Style)] = [("Automatic", .automatic), ("Soft", .soft), ("Hard", .hard)]
        let picker = UISegmentedControl(items: styles.map(\.0))
        picker.selectedSegmentIndex = 0
        picker.accessibilityIdentifier = "SCR-54-edge-style"
        picker.addAction(UIAction { [weak self, weak picker] _ in
            guard let self, let picker else { return }
            table.topEdgeEffect.style = styles[picker.selectedSegmentIndex].1
        }, for: .valueChanged)
        strip.addSubview(picker)
        picker.translatesAutoresizingMaskIntoConstraints = false
        strip.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(strip)
        // The interaction tells the edge effect to run under the strip, as under a bar.
        let interaction = UIScrollEdgeElementContainerInteraction()
        interaction.scrollView = table
        interaction.edge = .top
        strip.addInteraction(interaction)
        NSLayoutConstraint.activate([
            strip.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            strip.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            strip.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            picker.topAnchor.constraint(equalTo: strip.topAnchor, constant: 4),
            picker.bottomAnchor.constraint(equalTo: strip.bottomAnchor, constant: -8),
            picker.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            picker.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
        ])
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let height = strip.bounds.height
        if height > 0, abs(additionalSafeAreaInsets.top - height) > 0.5 {
            additionalSafeAreaInsets.top = height
        }
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        60
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "row", for: indexPath)
        let number = indexPath.row + 1
        var content = cell.defaultContentConfiguration()
        content.text = "Row \(number)"
        content.image = UIImage(systemName: number.isMultiple(of: 2) ? "shippingbox.fill" : "tag.fill")
        cell.contentConfiguration = content
        cell.backgroundColor = .clear
        return cell
    }
}

/// Stands in for a screen that needs a newer iOS than the phone has.
final class UKSCRNewerSystemController: UKDemoController {
    private let version: String

    init(title: String, id: String, version: String) {
        self.version = version
        super.init(title: title, id: id)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        let note = UKNeedsNewerSystem(version: version)
        view.addSubview(note)
        note.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            note.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            note.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
            note.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
        ])
    }
}

// MARK: - SCR-U04-table

/// A `UITableViewController`: the controller's view is the table itself. It brings an edit
/// button, a refresh control and clearing the selection when the screen comes back.
final class UKSCRTableController: UITableViewController {
    private var products = Array(ShopData.products.prefix(16))

    init() {
        super.init(style: .insetGrouped)
        title = "UITableViewController"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        UKSRFScreenSupport.prepare(self, id: "SCR-U04-table")
        navigationItem.rightBarButtonItems = (navigationItem.rightBarButtonItems ?? []) + [editButtonItem]
        editButtonItem.accessibilityIdentifier = "SCR-U04-edit"
        tableView.register(UKSCRPhotoCell.self, forCellReuseIdentifier: UKSCRPhotoCell.reuseIdentifier)
        let refresh = UIRefreshControl()
        refresh.addAction(UIAction { [weak refresh] _ in
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                refresh?.endRefreshing()
            }
        }, for: .valueChanged)
        refreshControl = refresh
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        UKSRFScreenSupport.willAppear(self)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        UKSRFScreenSupport.didAppear(id: "SCR-U04-table")
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        products.count
    }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        "Products"
    }

    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        "Edit deletes and moves rows. Pull down for the controller's refresh control."
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: UKSCRPhotoCell.reuseIdentifier, for: indexPath) as! UKSCRPhotoCell
        let product = products[indexPath.row]
        cell.show(product.name, photo: product.photos[0])
        cell.accessoryType = .disclosureIndicator
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
    }

    override func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete else { return }
        products.remove(at: indexPath.row)
        tableView.deleteRows(at: [indexPath], with: .automatic)
    }

    override func tableView(_ tableView: UITableView, moveRowAt source: IndexPath, to destination: IndexPath) {
        let product = products.remove(at: source.row)
        products.insert(product, at: destination.row)
    }
}

// MARK: - SCR-U04-collection

/// A `UICollectionViewController`: a grid of photos whose cells move with a long press, by the
/// controller's own gesture for interactive movement.
final class UKSCRCollectionController: UICollectionViewController {
    private var products = Array(ShopData.products.prefix(18))

    init() {
        let layout = UICollectionViewFlowLayout()
        layout.minimumInteritemSpacing = 8
        layout.minimumLineSpacing = 8
        layout.sectionInset = UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16)
        super.init(collectionViewLayout: layout)
        title = "UICollectionViewController"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        UKSRFScreenSupport.prepare(self, id: "SCR-U04-collection")
        collectionView.backgroundColor = UKTheme.background
        collectionView.register(UKSCRPhotoTile.self, forCellWithReuseIdentifier: "photo")
        installsStandardGestureForInteractiveMovement = true
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        UKSRFScreenSupport.willAppear(self)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        UKSRFScreenSupport.didAppear(id: "SCR-U04-collection")
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        guard let layout = collectionViewLayout as? UICollectionViewFlowLayout else { return }
        let width = collectionView.bounds.width - collectionView.adjustedContentInset.left - collectionView.adjustedContentInset.right - 32
        let side = floor((width - 16) / 3)
        if side > 0, layout.itemSize.width != side {
            layout.itemSize = CGSize(width: side, height: side)
        }
    }

    override func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        products.count
    }

    override func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "photo", for: indexPath) as! UKSCRPhotoTile
        cell.show(products[indexPath.item].photos[0])
        cell.accessibilityIdentifier = "product-\(products[indexPath.item].number)"
        return cell
    }

    override func collectionView(_ collectionView: UICollectionView, canMoveItemAt indexPath: IndexPath) -> Bool {
        true
    }

    override func collectionView(_ collectionView: UICollectionView, moveItemAt source: IndexPath, to destination: IndexPath) {
        let product = products.remove(at: source.item)
        products.insert(product, at: destination.item)
    }
}
