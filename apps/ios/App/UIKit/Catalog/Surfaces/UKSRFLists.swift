import UIKit

// Rows SRF-03, SRF-04, SRF-07, SRF-52 and SRF-U01 of the Surfaces section: the rows of tables
// and lists, their groups, badges, disclosure and backgrounds.

// MARK: - SRF-03

extension UKSurfacesSectionController {
    /// SRF-03: table cells. The four cell styles draw their text with the cell's own labels;
    /// a content configuration draws it with a `UIListContentView` instead. The recorder meets
    /// both in apps.
    func listRows() -> UKElementRow {
        let row = UKElementRow(id: "SRF-03", title: "A list row")

        func styled(_ style: UITableViewCell.CellStyle, _ text: String, _ detail: String?) -> UITableViewCell {
            let cell = UITableViewCell(style: style, reuseIdentifier: nil)
            cell.textLabel?.text = text
            cell.textLabel?.numberOfLines = 0
            cell.detailTextLabel?.text = detail
            cell.detailTextLabel?.numberOfLines = 0
            // The two side-by-side styles are measured too short at the accessibility text
            // sizes, and their text then runs out of the cell: they stop growing before those.
            if style == .value1 || style == .value2 {
                cell.maximumContentSizeCategory = .extraExtraExtraLarge
            }
            cell.selectionStyle = .none
            return cell
        }
        let styles = [
            styled(.default, "One line", nil),
            styled(.subtitle, "Two lines", "The second line is smaller and quieter"),
            styled(.value1, "LabeledContent", "A value"),
            styled(.value2, "value2", "A label in the tint, then its value"),
        ]

        let threeLines = UITableViewCell()
        threeLines.selectionStyle = .none
        let lines = UIStackView([
            UKLabel("ORDER RR-10482", style: .labelSmall, color: .secondaryLabel),
            UKLabel("Three lines", style: .bodyLarge, color: .label),
            UKLabel("Delivered on 2 November", style: .bodyMedium, color: .secondaryLabel),
        ], spacing: 2)
        threeLines.contentView.addSubview(lines)
        lines.translatesAutoresizingMaskIntoConstraints = false
        let margins = threeLines.contentView.layoutMarginsGuide
        NSLayoutConstraint.activate([
            lines.topAnchor.constraint(equalTo: margins.topAnchor),
            lines.bottomAnchor.constraint(equalTo: margins.bottomAnchor),
            lines.leadingAnchor.constraint(equalTo: margins.leadingAnchor),
            lines.trailingAnchor.constraint(equalTo: margins.trailingAnchor),
        ])

        let price = UKSRFStaticTable.cell("A trailing value", secondary: "With a second line in the label", configuration: .subtitleCell())
        let priceLabel = UILabel()
        priceLabel.text = "$129.00"
        priceLabel.textColor = .secondaryLabel
        // An accessory view keeps the frame it is given: it is sized again with its font.
        func sizePrice(_ label: UILabel) {
            label.font = UIFontMetrics(forTextStyle: .body).scaledFont(for: .monospacedDigitSystemFont(ofSize: 17, weight: .regular), compatibleWith: label.traitCollection)
            label.sizeToFit()
        }
        sizePrice(priceLabel)
        priceLabel.registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (label: UILabel, _: UITraitCollection) in
            sizePrice(label)
        }
        price.accessoryView = priceLabel

        let configurations = [
            UKSRFStaticTable.cell("A Label: an icon and a title", image: "shippingbox"),
            UKSRFStaticTable.cell("subtitleCell", secondary: "The second line of a configuration", configuration: .subtitleCell()),
            UKSRFStaticTable.cell("valueCell", secondary: "A value", configuration: .valueCell()),
            price,
            threeLines,
        ]

        let readout = UKReadout("detail button taps: 0")
        var detailTaps = 0
        let accessories: [(String, UITableViewCell.AccessoryType)] = [
            ("disclosureIndicator", .disclosureIndicator),
            ("checkmark", .checkmark),
            ("detailButton", .detailButton),
            ("detailDisclosureButton", .detailDisclosureButton),
        ]
        var accessoryCells = accessories.map { text, type in
            let cell = UKSRFStaticTable.cell(text)
            cell.accessoryType = type
            return cell
        }
        let switchCell = UKSRFStaticTable.cell("accessoryView: a switch")
        let toggle = UISwitch()
        toggle.isOn = true
        toggle.accessibilityIdentifier = "SRF-03-switch"
        switchCell.accessoryView = toggle
        accessoryCells.append(switchCell)

        let table = UKSRFStaticTable(style: .plain, sections: [
            .init(header: "The four cell styles", cells: styles),
            .init(header: "Content configurations", cells: configurations),
            .init(header: "Accessories", cells: accessoryCells),
        ])
        table.accessibilityIdentifier = "SRF-03-list"
        table.onAccessoryButton = { indexPath in
            detailTaps += 1
            readout.text = "detail button taps: \(detailTaps) · last: \(accessories[indexPath.row].0)"
        }
        row.add(UKEmbedded(table), fullWidth: true)
        row.add(readout)
        return row
    }
}

// MARK: - SRF-04

extension UKSurfacesSectionController {
    /// SRF-04: an inset grouped table. Its headers and footers are `UITableViewHeaderFooterView`s
    /// with the grouped header and footer configurations.
    func groupedRows() -> UKElementRow {
        let row = UKElementRow(
            id: "SRF-04",
            title: "Grouped rows",
            note: "An inset grouped table. The first and the last row of each section have round corners; the rows between them do not."
        )
        let updates = UKSRFStaticTable.cell("Order updates")
        let toggle = UISwitch()
        toggle.isOn = true
        toggle.accessibilityIdentifier = "SRF-04-updates"
        updates.accessoryView = toggle
        let table = UKSRFStaticTable(style: .insetGrouped, sections: [
            .init(header: "Account", footer: "Only you can see these.", cells: [
                UKSRFStaticTable.cell("Personal details", image: "person"),
                UKSRFStaticTable.cell("Addresses", image: "house"),
                UKSRFStaticTable.cell("Payment", image: "creditcard"),
            ]),
            .init(header: "Preferences", footer: "A footer explains the rows above it.", cells: [
                updates,
                UKSRFStaticTable.cell("Language", secondary: "English", configuration: .valueCell()),
            ]),
        ])
        table.headerConfiguration = .groupedHeader()
        table.footerConfiguration = .groupedFooter()
        table.accessibilityIdentifier = "SRF-04-list"
        row.add(UKEmbedded(table), fullWidth: true)
        return row
    }
}

// MARK: - SRF-07

extension UKSurfacesSectionController {
    /// SRF-07: badges. A list cell shows a count as an accessory, a tab bar item has a badge
    /// value, and from iOS 26 a bar button item has a badge of its own.
    func badges() -> UKElementRow {
        let row = UKElementRow(id: "SRF-07", title: "badge")

        row.caption("On list cells: UICellAccessory.label, a custom view, and no badge for a count of 0")
        let list = UKSRFBadgeList()
        list.accessibilityIdentifier = "SRF-07-list"
        row.add(UKEmbedded(list), fullWidth: true)

        row.caption("On tab bar items: badgeValue")
        let tabBar = UITabBar()
        let items = [
            UITabBarItem(title: "Home", image: UIImage(systemName: "house"), tag: 0),
            UITabBarItem(title: "Bag", image: UIImage(systemName: "bag"), tag: 1),
            UITabBarItem(title: "Profile", image: UIImage(systemName: "person"), tag: 2),
        ]
        items[1].badgeValue = "2"
        items[2].badgeValue = "!"
        tabBar.items = items
        tabBar.selectedItem = items[0]
        tabBar.accessibilityIdentifier = "SRF-07-tabs"
        row.add(tabBar, fullWidth: true)

        row.caption("On bar button items: a count, a word and a dot")
        if #available(iOS 26, *) {
            let bar = UINavigationBar()
            let item = UINavigationItem(title: "Bag")
            let bag = UIBarButtonItem(image: UIImage(systemName: "bag"), primaryAction: nil)
            bag.badge = .count(3)
            let offers = UIBarButtonItem(title: "Offers", primaryAction: nil)
            offers.badge = .string("New")
            let bell = UIBarButtonItem(image: UIImage(systemName: "bell"), primaryAction: nil)
            bell.badge = .indicator()
            item.rightBarButtonItems = [bag, offers]
            item.leftBarButtonItem = bell
            bar.items = [item]
            bar.accessibilityIdentifier = "SRF-07-bar"
            row.add(bar, fullWidth: true)
        } else {
            row.add(UKNeedsNewerSystem(version: "26"), fullWidth: true)
        }

        row.caption("Drawn by the app over a symbol: a dot and a count")
        let bell = UIImageView(image: UIImage(systemName: "bell", withConfiguration: UIImage.SymbolConfiguration(textStyle: .title2)))
        let dot = UIView()
        dot.backgroundColor = UKTheme.accent
        dot.layer.cornerRadius = 5
        dot.translatesAutoresizingMaskIntoConstraints = false
        bell.addSubview(dot)
        let bag = UIImageView(image: UIImage(systemName: "bag", withConfiguration: UIImage.SymbolConfiguration(textStyle: .title2)))
        let count = UKLabel("12", style: .labelSmall, color: UKTheme.onAccent, lines: 1)
        count.font = UIFontMetrics(forTextStyle: .caption2).scaledFont(for: .systemFont(ofSize: 11, weight: .bold))
        let capsule = UIView()
        capsule.backgroundColor = UKTheme.accent
        capsule.layer.cornerRadius = 8
        capsule.translatesAutoresizingMaskIntoConstraints = false
        capsule.addSubview(count)
        count.pin(to: capsule, insets: NSDirectionalEdgeInsets(top: 1, leading: 5, bottom: 1, trailing: 5))
        bag.addSubview(capsule)
        NSLayoutConstraint.activate([
            dot.widthAnchor.constraint(equalToConstant: 10),
            dot.heightAnchor.constraint(equalToConstant: 10),
            dot.topAnchor.constraint(equalTo: bell.topAnchor, constant: -2),
            dot.trailingAnchor.constraint(equalTo: bell.trailingAnchor, constant: 3),
            capsule.centerYAnchor.constraint(equalTo: bag.topAnchor, constant: 2),
            capsule.centerXAnchor.constraint(equalTo: bag.trailingAnchor, constant: 2),
        ])
        let drawn = UIStackView([bell, bag], axis: .horizontal, spacing: 32, alignment: .center)
        drawn.isLayoutMarginsRelativeArrangement = true
        drawn.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 10, leading: 0, bottom: 0, trailing: 12)
        row.add(drawn)
        return row
    }
}

/// The list of SRF-07: a collection view list with three cells and their badges.
final class UKSRFBadgeList: UICollectionView, UICollectionViewDataSource {
    private let rows: [(String, String, String?)] = [("Inbox", "tray", "12"), ("Offers", "tag", "New"), ("Archive", "archivebox", nil)]
    private var registration: UICollectionView.CellRegistration<UICollectionViewListCell, Int>!

    init() {
        let layout = UICollectionViewCompositionalLayout.list(using: UICollectionLayoutListConfiguration(appearance: .plain))
        super.init(frame: .zero, collectionViewLayout: layout)
        registration = UICollectionView.CellRegistration { [rows] cell, _, index in
            let (text, image, badge) = rows[index]
            var content = cell.defaultContentConfiguration()
            content.text = text
            content.image = UIImage(systemName: image)
            cell.contentConfiguration = content
            switch index {
            case 0:
                cell.accessories = [.label(text: badge ?? "")]
            case 1:
                let label = UILabel()
                label.text = badge
                label.font = .preferredFont(forTextStyle: .caption1)
                label.adjustsFontForContentSizeCategory = true
                label.textColor = UKTheme.onAccent
                label.textAlignment = .center
                let capsule = UIView()
                capsule.backgroundColor = UKTheme.accent
                capsule.layer.cornerRadius = 10
                capsule.addSubview(label)
                label.pin(to: capsule, insets: NSDirectionalEdgeInsets(top: 2, leading: 8, bottom: 2, trailing: 8))
                cell.accessories = [.customView(configuration: .init(customView: capsule, placement: .trailing()))]
            default:
                cell.accessories = []
            }
        }
        dataSource = self
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        rows.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        collectionView.dequeueConfiguredReusableCell(using: registration, for: indexPath, item: indexPath.item)
    }
}

// MARK: - SRF-52

extension UKSurfacesSectionController {
    /// SRF-52: sections that open and close. UIKit has no disclosure group: a table inserts the
    /// rows under a header row when it is tapped, and deletes them when it is tapped again. The
    /// recorder sees rows appear and go, not a view that grows.
    func disclosureGroups() -> UKElementRow {
        let row = UKElementRow(id: "SRF-52", title: "DisclosureGroup and OutlineGroup")
        typealias Node = UKSRFOutlineTable.Node
        let groups: [(String, String, Node)] = [
            ("Open", "SRF-52-open", Node("Details and care", open: true, [Node(text: "100% linen. Wash cold, dry flat.")])),
            ("Closed", "SRF-52-closed", Node("Delivery and returns", [Node(text: "Free delivery over $100. Returns within 30 days.")])),
            ("One inside another", "SRF-52-nested", Node("Size guide", open: true, [Node("Tops", [Node(text: "S 36, M 38, L 40")])])),
        ]
        for (caption, id, node) in groups {
            row.caption(caption)
            let table = UKSRFOutlineTable([node])
            table.accessibilityIdentifier = id
            row.add(UKEmbedded(table), fullWidth: true)
        }
        row.caption("A tree: one disclosure row for each branch")
        let tree = UKSRFOutlineTable([
            Node("Women", symbol: "folder", [
                Node("Dresses", symbol: "folder", [Node("Midi", symbol: "tag"), Node("Maxi", symbol: "tag")]),
                Node("Knitwear", symbol: "tag"),
            ]),
            Node("Men", symbol: "folder", [Node("Shirts", symbol: "tag"), Node("Trousers", symbol: "tag")]),
            Node("Sale", symbol: "tag"),
        ])
        tree.accessibilityIdentifier = "SRF-52-outline"
        row.add(UKEmbedded(tree), fullWidth: true)
        return row
    }
}

/// A table that shows a tree: a row with children opens and closes when it is tapped, and the
/// table inserts or deletes the rows under it, with an animation.
final class UKSRFOutlineTable: UITableView, UITableViewDataSource, UITableViewDelegate {
    final class Node {
        let title: String
        let symbol: String?
        /// True for a line of text, the content of a group, rather than a row of the tree.
        let isText: Bool
        let children: [Node]
        var isOpen: Bool

        init(_ title: String, symbol: String? = nil, open: Bool = false, _ children: [Node] = []) {
            self.title = title
            self.symbol = symbol
            isText = false
            self.children = children
            isOpen = open
        }

        init(text: String) {
            title = text
            symbol = nil
            isText = true
            children = []
            isOpen = false
        }
    }

    private let roots: [Node]
    private var rows: [(node: Node, depth: Int)] = []

    init(_ roots: [Node]) {
        self.roots = roots
        super.init(frame: .zero, style: .plain)
        dataSource = self
        delegate = self
        rows = Self.flatten(roots, depth: 0)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private static func flatten(_ nodes: [Node], depth: Int) -> [(node: Node, depth: Int)] {
        nodes.flatMap { node in
            [(node, depth)] + (node.isOpen ? flatten(node.children, depth: depth + 1) : [])
        }
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        rows.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let (node, depth) = rows[indexPath.row]
        let cell = UITableViewCell()
        var content = node.isText ? UIListContentConfiguration.subtitleCell() : UIListContentConfiguration.cell()
        content.text = node.title
        if node.isText {
            content.textProperties.color = .secondaryLabel
            content.textProperties.font = .preferredFont(forTextStyle: .subheadline)
        }
        if let symbol = node.symbol {
            content.image = UIImage(systemName: symbol)
        }
        content.directionalLayoutMargins.leading += CGFloat(depth) * 20
        cell.contentConfiguration = content
        if node.children.isEmpty {
            cell.selectionStyle = .none
        } else {
            let chevron = UIImageView(image: UIImage(systemName: node.isOpen ? "chevron.down" : "chevron.forward"))
            chevron.tintColor = .tertiaryLabel
            cell.accessoryView = chevron
            cell.accessibilityTraits = .button
            cell.accessibilityValue = node.isOpen ? "open" : "closed"
        }
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let node = rows[indexPath.row].node
        guard !node.children.isEmpty else { return }
        let before = rows.count
        node.isOpen.toggle()
        rows = Self.flatten(roots, depth: 0)
        let changed = (1...abs(rows.count - before)).map { IndexPath(row: indexPath.row + $0, section: 0) }
        performBatchUpdates {
            if node.isOpen {
                insertRows(at: changed, with: .fade)
            } else {
                deleteRows(at: changed, with: .fade)
            }
            reloadRows(at: [indexPath], with: .none)
        }
    }
}

// MARK: - SRF-U01

extension UKSurfacesSectionController {
    /// SRF-U01: what a cell draws behind its content. A background configuration gives the
    /// color, corners, stroke and insets of the cell's background view, and can change with the
    /// cell's state.
    func cellBackgrounds() -> UKElementRow {
        let row = UKElementRow(
            id: "SRF-U01",
            title: "Cell backgrounds",
            note: "Tap the last two rows: one changes its background when it is held and when it is chosen."
        )
        func cell(_ text: String, _ background: UIBackgroundConfiguration?) -> UITableViewCell {
            let cell = UKSRFStaticTable.cell(text)
            if let background { cell.backgroundConfiguration = background }
            return cell
        }

        var cells = [
            cell("listPlainCell() (deprecated in iOS 18)", .listPlainCell()),
            cell("listGroupedCell() (deprecated in iOS 18)", .listGroupedCell()),
        ]
        if #available(iOS 18, *) {
            cells.append(cell("listCell(), from iOS 18", .listCell()))
        }
        cells.append(cell("clear()", .clear()))

        var custom = UIBackgroundConfiguration.clear()
        custom.customView = UKSRFGradientView([UKTheme.accentContainer, UKTheme.surfaceContainerHighest])
        custom.cornerRadius = Radius.small
        custom.backgroundInsets = NSDirectionalEdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 8)
        cells.append(cell("A custom background view", custom))

        var stroked = UIBackgroundConfiguration.clear()
        stroked.backgroundColor = UKTheme.surfaceContainerHigh
        stroked.cornerRadius = Radius.small
        stroked.strokeColor = UKTheme.accent
        stroked.strokeWidth = 2
        stroked.backgroundInsets = NSDirectionalEdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 8)
        cells.append(cell("Corners, a stroke and insets", stroked))

        let stateful = cell("Changes when held and when chosen", nil)
        stateful.selectionStyle = .default
        stateful.accessibilityIdentifier = "SRF-U01-states"
        stateful.configurationUpdateHandler = { cell, state in
            var background = UIBackgroundConfiguration.clear()
            if state.isHighlighted {
                background.backgroundColor = UKTheme.accent
            } else if state.isSelected {
                background.backgroundColor = UKTheme.accentContainer
            } else {
                background.backgroundColor = UKTheme.surfaceContainerLowest
            }
            cell.backgroundConfiguration = background
        }
        cells.append(stateful)

        let preselected = cell("Chosen from the start: the default selected background", nil)
        preselected.selectionStyle = .default
        cells.append(preselected)

        let table = UKSRFStaticTable(style: .plain, sections: [.init(cells: cells)])
        table.keepsSelection = true
        table.allowsMultipleSelection = true
        table.accessibilityIdentifier = "SRF-U01-list"
        let readout = UKReadout("chosen rows: 1")
        let firstChoosable = cells.count - 2
        table.canSelect = { $0.row >= firstChoosable }
        let update: (IndexPath) -> Void = { [weak table] _ in
            readout.text = "chosen rows: \(table?.indexPathsForSelectedRows?.count ?? 0)"
        }
        table.onSelect = update
        table.onDeselect = update
        table.selectRow(at: IndexPath(row: cells.count - 1, section: 0), animated: false, scrollPosition: .none)
        row.add(UKEmbedded(table), fullWidth: true)
        row.add(readout)
        return row
    }
}
