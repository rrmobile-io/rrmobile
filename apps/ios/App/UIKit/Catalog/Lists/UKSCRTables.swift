import UIKit

// The rows of section SCR built on table views and collection view lists: rows that change,
// swipe actions, scrolling from code, selection and edit mode, and a tree. Rows whose lists
// need a whole screen are links here; their screens are in UKSCRScreens.swift.

// MARK: - SCR-01, SCR-07, SCR-10, SCR-51 and SCR-U04: links

extension UKListsSectionController {
    /// SCR-01: long lists. A table view and a collection view make only the cells on screen and
    /// reuse them as rows scroll by, so the recorder sees a few cells holding ever new content.
    func longLists() -> UKElementRow {
        let row = UKElementRow(
            id: "SCR-01",
            title: "List, LazyVStack",
            note: "1,000 rows of four kinds, in sections of 50. Only the rows on screen have cells, which are reused."
        )
        row.add(UIStackView([
            UKDemoLink("1,000 rows in a table view", id: "SCR-01-list"),
            UKDemoLink("1,000 rows in a collection view list, with pinned headers", id: "SCR-01-lazy"),
        ], spacing: 8), fullWidth: true)
        return row
    }

    /// SCR-07: a large title. The navigation bar grows to hold it and shrinks as the list
    /// scrolls under it.
    func largeTitle() -> UKElementRow {
        let row = UKElementRow(id: "SCR-07", title: "A large title that collapses")
        row.add(UKDemoLink("A large title over a list", id: "SCR-07-title"), fullWidth: true)
        return row
    }

    /// SCR-10: pull to refresh. The refresh control sits above the list's first row and turns
    /// while the app loads.
    func pullToRefresh() -> UKElementRow {
        let row = UKElementRow(id: "SCR-10", title: "refreshable")
        row.add(UKDemoLink("Pull to refresh", id: "SCR-10-refresh"), fullWidth: true)
        return row
    }

    /// SCR-51: the styles of tables and lists, which change the rows' backgrounds, corners,
    /// separators and headers.
    func listStyles() -> UKElementRow {
        let row = UKElementRow(id: "SCR-51", title: "listStyle")
        row.add(UKDemoLink("The same rows in five list appearances", id: "SCR-51-styles"), fullWidth: true)
        return row
    }

    /// SCR-U04: the controllers made for a table and a collection view, which own the screen's
    /// whole view.
    func listControllers() -> UKElementRow {
        let row = UKElementRow(id: "SCR-U04", title: "Table and collection controllers")
        row.add(UIStackView([
            UKDemoLink("A UITableViewController", id: "SCR-U04-table"),
            UKDemoLink("A UICollectionViewController", id: "SCR-U04-collection"),
        ], spacing: 8), fullWidth: true)
        return row
    }
}

// MARK: - SCR-02

extension UKListsSectionController {
    /// SCR-02: rows that change. A diffable data source works out which rows were added,
    /// removed, moved or reloaded, and animates each: the recorder sees rows slide in and out.
    func rowChanges() -> UKElementRow {
        let row = UKElementRow(id: "SCR-02", title: "Row changes")
        row.caption("Add, remove, shuffle and reload, each animated. Edit shows the delete and reorder controls.")
        row.add(UKSCRRowChangesSample(), fullWidth: true)
        return row
    }
}

/// A table with four rows, the buttons that change them, and the count of rows.
final class UKSCRRowChangesSample: UIView {
    private let table = UITableView(frame: .zero, style: .plain)
    private var source: UKSCRRowChangesSource!
    private let readout = UKReadout()
    private var nextNumber = 1
    private var reloads: [String: Int] = [:]
    private var removeButton: UIButton!
    private var editButton: UIButton!

    init() {
        super.init(frame: .zero)
        table.accessibilityIdentifier = "SCR-02-list"
        table.register(UITableViewCell.self, forCellReuseIdentifier: "row")
        source = UKSCRRowChangesSource(tableView: table) { [weak self] table, indexPath, item in
            let cell = table.dequeueReusableCell(withIdentifier: "row", for: indexPath)
            var content = cell.defaultContentConfiguration()
            content.text = item
            if let count = self?.reloads[item] {
                content.secondaryText = "reloaded \(count == 1 ? "once" : "\(count) times")"
            }
            cell.contentConfiguration = content
            cell.backgroundColor = .clear
            return cell
        }
        source.defaultRowAnimation = .fade
        source.onChange = { [weak self] in self?.update() }
        var snapshot = NSDiffableDataSourceSnapshot<Int, String>()
        snapshot.appendSections([0])
        snapshot.appendItems(["Linen shirt", "Wool coat", "Canvas tote", "Denim jacket"])
        source.apply(snapshot, animatingDifferences: false)

        removeButton = ukButton("Remove the last", id: "SCR-02-remove") { [weak self] in
            guard let self, let last = source.snapshot().itemIdentifiers.last else { return }
            var snapshot = source.snapshot()
            snapshot.deleteItems([last])
            source.apply(snapshot)
            update()
        }
        editButton = ukButton("Edit", id: "SCR-02-edit") { [weak self] in
            guard let self else { return }
            table.setEditing(!table.isEditing, animated: true)
            editButton.ukSCRTitle(table.isEditing ? "Done" : "Edit")
        }
        let buttons = UKLAYFlowView([
            ukButton("Add", id: "SCR-02-add") { [weak self] in
                guard let self else { return }
                var snapshot = source.snapshot()
                let item = "New item \(nextNumber)"
                nextNumber += 1
                if let first = snapshot.itemIdentifiers.first {
                    snapshot.insertItems([item], beforeItem: first)
                } else {
                    snapshot.appendItems([item])
                }
                source.apply(snapshot)
                update()
            },
            removeButton,
            ukButton("Shuffle", id: "SCR-02-shuffle") { [weak self] in
                guard let self else { return }
                var snapshot = source.snapshot()
                let shuffled = snapshot.itemIdentifiers.shuffled()
                snapshot.deleteAllItems()
                snapshot.appendSections([0])
                snapshot.appendItems(shuffled)
                source.apply(snapshot)
            },
            ukButton("Reload the first", id: "SCR-02-reload") { [weak self] in
                guard let self, let first = source.snapshot().itemIdentifiers.first else { return }
                reloads[first, default: 0] += 1
                var snapshot = source.snapshot()
                snapshot.reloadItems([first])
                source.apply(snapshot)
            },
            editButton,
        ])
        let column = UIStackView([buttons, UKEmbedded(table), readout], spacing: 8)
        addSubview(column)
        column.pin(to: self)
        update()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func update() {
        let count = source.snapshot().numberOfItems
        readout.text = "\(count) rows"
        removeButton.isEnabled = count > 0
    }
}

/// The diffable data source of SCR-02, with the deletes and moves of edit mode.
final class UKSCRRowChangesSource: UITableViewDiffableDataSource<Int, String> {
    var onChange: (() -> Void)?

    override func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool {
        true
    }

    override func tableView(_ tableView: UITableView, canMoveRowAt indexPath: IndexPath) -> Bool {
        true
    }

    override func tableView(_ tableView: UITableView, moveRowAt source: IndexPath, to destination: IndexPath) {
        guard source != destination, let item = itemIdentifier(for: source) else { return }
        var order = snapshot().itemIdentifiers
        order.remove(at: source.row)
        order.insert(item, at: destination.row)
        var snapshot = NSDiffableDataSourceSnapshot<Int, String>()
        snapshot.appendSections([0])
        snapshot.appendItems(order)
        // The table has moved the row already: the new snapshot only has to agree with it.
        apply(snapshot, animatingDifferences: false)
        onChange?()
    }

    override func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete, let item = itemIdentifier(for: indexPath) else { return }
        var snapshot = snapshot()
        snapshot.deleteItems([item])
        apply(snapshot)
        onChange?()
    }
}

// MARK: - SCR-11

extension UKListsSectionController {
    /// SCR-11: swipe actions. Swiping a row slides it aside and shows buttons the system draws
    /// behind it; a full swipe runs the first one.
    func swipeActions() -> UKElementRow {
        let row = UKElementRow(id: "SCR-11", title: "swipeActions")
        row.caption("Swipe a row toward the leading edge for Archive and Delete; all the way deletes. Swipe the other way for Pin, which has no full swipe.")
        row.add(UKSCRSwipeSample(), fullWidth: true)
        return row
    }
}

/// Three orders with swipe actions on both edges, the last action taken, and a button that
/// puts the rows back.
final class UKSCRSwipeSample: UIView, UITableViewDataSource, UITableViewDelegate {
    private let table = UITableView(frame: .zero, style: .plain)
    private var rows = UKSCRData.orders
    private let readout = UKReadout("last action: none")

    init() {
        super.init(frame: .zero)
        table.accessibilityIdentifier = "SCR-11-list"
        table.dataSource = self
        table.delegate = self
        table.register(UITableViewCell.self, forCellReuseIdentifier: "row")
        let reset = ukButton("Put the rows back", id: "SCR-11-reset") { [weak self] in
            guard let self else { return }
            rows = UKSCRData.orders
            table.reloadSections([0], with: .automatic)
        }
        let column = UIStackView([UKEmbedded(table), readout, reset], spacing: 8, alignment: .leading)
        column.arrangedSubviews[0].widthAnchor.constraint(equalTo: column.widthAnchor).isActive = true
        column.setCustomSpacing(12, after: readout)
        addSubview(column)
        column.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        rows.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "row", for: indexPath)
        var content = cell.defaultContentConfiguration()
        content.text = rows[indexPath.row]
        cell.contentConfiguration = content
        cell.backgroundColor = .clear
        cell.selectionStyle = .none
        return cell
    }

    func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        let name = rows[indexPath.row]
        let delete = UIContextualAction(style: .destructive, title: "Delete") { [weak self] _, _, done in
            guard let self, let index = rows.firstIndex(of: name) else { return done(false) }
            rows.remove(at: index)
            table.deleteRows(at: [IndexPath(row: index, section: 0)], with: .automatic)
            readout.text = "last action: Delete \(name)"
            done(true)
        }
        delete.image = UIImage(systemName: "trash")
        delete.backgroundColor = .systemRed
        let archive = UIContextualAction(style: .normal, title: "Archive") { [weak self] _, _, done in
            self?.readout.text = "last action: Archive \(name)"
            done(true)
        }
        archive.image = UIImage(systemName: "archivebox")
        archive.backgroundColor = .systemIndigo
        let configuration = UISwipeActionsConfiguration(actions: [delete, archive])
        configuration.performsFirstActionWithFullSwipe = true
        return configuration
    }

    func tableView(_ tableView: UITableView, leadingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        let name = rows[indexPath.row]
        let pin = UIContextualAction(style: .normal, title: "Pin") { [weak self] _, _, done in
            self?.readout.text = "last action: Pin \(name)"
            done(true)
        }
        pin.image = UIImage(systemName: "pin")
        pin.backgroundColor = .systemOrange
        let configuration = UISwipeActionsConfiguration(actions: [pin])
        configuration.performsFirstActionWithFullSwipe = false
        return configuration
    }
}

// MARK: - SCR-14

/// A table of numbered rows, made a few at a time as it scrolls. It reports its scrolling and
/// the row at its top.
final class UKSCRNumberedTable: UITableView, UITableViewDataSource, UITableViewDelegate {
    let count: Int
    var onScroll: ((UKSCRNumberedTable) -> Void)?
    var onPhase: ((String) -> Void)?

    init(count: Int) {
        self.count = count
        super.init(frame: .zero, style: .plain)
        dataSource = self
        delegate = self
        backgroundColor = .clear
        register(UITableViewCell.self, forCellReuseIdentifier: "row")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    /// The number of the row at the top edge, from 1.
    var topRow: Int {
        let point = CGPoint(x: 1, y: contentOffset.y + adjustedContentInset.top + 1)
        return (indexPathForRow(at: point)?.row ?? 0) + 1
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "row", for: indexPath)
        var content = cell.defaultContentConfiguration()
        content.text = "Row \(indexPath.row + 1)"
        content.textProperties.font = .preferredFont(forTextStyle: .subheadline)
        cell.contentConfiguration = content
        cell.backgroundColor = .clear
        cell.selectionStyle = .none
        cell.accessibilityIdentifier = "row-\(indexPath.row + 1)"
        return cell
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        onScroll?(self)
    }

    func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
        onPhase?("dragging")
    }

    func scrollViewWillBeginDecelerating(_ scrollView: UIScrollView) {
        onPhase?("decelerating")
    }

    func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
        if !decelerate { onPhase?("idle") }
    }

    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        onPhase?("idle")
    }

    func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
        onPhase?("idle")
    }
}

extension UKListsSectionController {
    /// SCR-14: scrolling from code. A table scrolls to a row, a point or a rect when the app
    /// asks; the recorder sees the content move with no touch at all.
    func programmaticScroll() -> UKElementRow {
        let row = UKElementRow(id: "SCR-14", title: "Programmatic scroll", note: "Each box holds 1,000 rows. The buttons scroll them.")

        row.caption("scrollToRow(at:at:animated:)")
        let rows = UKSCRNumberedTable(count: 1000)
        rows.accessibilityIdentifier = "SCR-14-rows"
        row.add(UKLAYFlowView([
            ukButton("Jump to row 500", id: "SCR-14-row-jump") { [weak rows] in
                rows?.scrollToRow(at: IndexPath(row: 499, section: 0), at: .top, animated: false)
            },
            ukButton("Animate to row 1", id: "SCR-14-row-top") { [weak rows] in
                rows?.scrollToRow(at: IndexPath(row: 0, section: 0), at: .top, animated: true)
            },
        ]), fullWidth: true)
        row.add(UKScrollBox(rows, height: 170), fullWidth: true)

        row.caption("setContentOffset(_:animated:) and scrollRectToVisible(_:animated:)")
        let position = UKSCRNumberedTable(count: 1000)
        position.accessibilityIdentifier = "SCR-14-position"
        let readout = UKReadout("top row: 1")
        position.onScroll = { table in
            let text = "top row: \(table.topRow)"
            if readout.text != text { readout.text = text }
        }
        row.add(UKLAYFlowView([
            ukButton("1,200 points down", id: "SCR-14-offset") { [weak position] in
                guard let position else { return }
                position.setContentOffset(CGPoint(x: 0, y: 1200 - position.adjustedContentInset.top), animated: true)
            },
            ukButton("Show row 250", id: "SCR-14-rect") { [weak position] in
                guard let position else { return }
                position.scrollRectToVisible(position.rectForRow(at: IndexPath(row: 249, section: 0)), animated: true)
            },
            ukButton("The bottom", id: "SCR-14-bottom") { [weak position] in
                guard let position else { return }
                let bottom = position.contentSize.height - position.bounds.height + position.adjustedContentInset.bottom
                position.setContentOffset(CGPoint(x: 0, y: max(0, bottom)), animated: true)
            },
            ukButton("The top", id: "SCR-14-top") { [weak position] in
                position?.setContentOffset(.zero, animated: false)
            },
        ]), fullWidth: true)
        row.add(UKScrollBox(position, height: 170), fullWidth: true)
        row.add(readout)
        return row
    }
}

// MARK: - SCR-52

extension UKListsSectionController {
    /// SCR-52: selection and edit mode. A chosen row is drawn with the selection's background or
    /// a check circle; edit mode slides in delete, insert and reorder controls.
    func selectionAndEditing() -> UKElementRow {
        let row = UKElementRow(id: "SCR-52", title: "Selection and edit mode")

        row.caption("One selected row: tap a row")
        let oneReadout = UKReadout("selected: none")
        let one = UKSCRChoiceTable(["Small", "Medium", "Large"], multiple: false) { chosen in
            oneReadout.text = "selected: \(chosen.first ?? "none")"
        }
        one.accessibilityIdentifier = "SCR-52-one"
        row.add(UKEmbedded(one), fullWidth: true)
        row.add(oneReadout)

        row.caption("Many selected rows: Edit turns edit mode on, with allowsMultipleSelectionDuringEditing. The last row cannot be chosen.")
        let manyReadout = UKReadout("selected: none")
        let many = UKSCRChoiceTable(["Ink", "Chalk", "Sand", "Rust (sold out)"], multiple: true) { chosen in
            manyReadout.text = "selected: \(chosen.isEmpty ? "none" : chosen.sorted().joined(separator: ", "))"
        }
        many.accessibilityIdentifier = "SCR-52-many"
        var edit: UIButton!
        edit = ukButton("Edit", id: "SCR-52-edit") { [weak many] in
            guard let many else { return }
            many.setEditing(!many.isEditing, animated: true)
            edit.ukSCRTitle(many.isEditing ? "Done" : "Edit")
        }
        row.add(edit)
        row.add(UKEmbedded(many), fullWidth: true)
        row.add(manyReadout)

        row.caption("Always in edit mode: a delete control, an insert control, none, and the reorder handles")
        let controls = UKSCRControlsTable()
        controls.accessibilityIdentifier = "SCR-52-controls"
        row.add(UKEmbedded(controls), fullWidth: true)
        return row
    }
}

/// A table whose rows can be chosen: one at a time, or many in edit mode. A row whose name says
/// it is sold out cannot be chosen.
final class UKSCRChoiceTable: UITableView, UITableViewDataSource, UITableViewDelegate {
    private let items: [String]
    private let onChange: ([String]) -> Void

    init(_ items: [String], multiple: Bool, onChange: @escaping ([String]) -> Void) {
        self.items = items
        self.onChange = onChange
        super.init(frame: .zero, style: .plain)
        dataSource = self
        delegate = self
        backgroundColor = .clear
        register(UITableViewCell.self, forCellReuseIdentifier: "row")
        if multiple {
            allowsSelection = false
            allowsSelectionDuringEditing = true
            allowsMultipleSelectionDuringEditing = true
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private var chosen: [String] {
        (indexPathsForSelectedRows ?? []).map { items[$0.row] }
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        items.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "row", for: indexPath)
        var content = cell.defaultContentConfiguration()
        content.text = items[indexPath.row]
        if items[indexPath.row].hasSuffix("(sold out)") {
            content.textProperties.color = .secondaryLabel
        }
        cell.contentConfiguration = content
        cell.backgroundColor = .clear
        return cell
    }

    func tableView(_ tableView: UITableView, editingStyleForRowAt indexPath: IndexPath) -> UITableViewCell.EditingStyle {
        .none
    }

    func tableView(_ tableView: UITableView, shouldIndentWhileEditingRowAt indexPath: IndexPath) -> Bool {
        allowsMultipleSelectionDuringEditing
    }

    func tableView(_ tableView: UITableView, willSelectRowAt indexPath: IndexPath) -> IndexPath? {
        items[indexPath.row].hasSuffix("(sold out)") ? nil : indexPath
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        onChange(chosen)
    }

    func tableView(_ tableView: UITableView, didDeselectRowAt indexPath: IndexPath) {
        onChange(chosen)
    }
}

/// A table always in edit mode, with one row of each editing style and reorder handles on
/// every row. Delete removes a row; insert adds one under it.
final class UKSCRControlsTable: UITableView, UITableViewDataSource, UITableViewDelegate {
    private var rows: [(String, UITableViewCell.EditingStyle)] = [
        ("A delete control", .delete), ("An insert control", .insert), ("No control", .none), ("Another delete control", .delete),
    ]
    private var added = 0

    init() {
        super.init(frame: .zero, style: .plain)
        dataSource = self
        delegate = self
        backgroundColor = .clear
        register(UITableViewCell.self, forCellReuseIdentifier: "row")
        isEditing = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        rows.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "row", for: indexPath)
        var content = cell.defaultContentConfiguration()
        content.text = rows[indexPath.row].0
        cell.contentConfiguration = content
        cell.backgroundColor = .clear
        cell.showsReorderControl = true
        return cell
    }

    func tableView(_ tableView: UITableView, editingStyleForRowAt indexPath: IndexPath) -> UITableViewCell.EditingStyle {
        rows[indexPath.row].1
    }

    func tableView(_ tableView: UITableView, canMoveRowAt indexPath: IndexPath) -> Bool {
        true
    }

    func tableView(_ tableView: UITableView, moveRowAt source: IndexPath, to destination: IndexPath) {
        let row = rows.remove(at: source.row)
        rows.insert(row, at: destination.row)
    }

    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        switch editingStyle {
        case .delete:
            rows.remove(at: indexPath.row)
            deleteRows(at: [indexPath], with: .automatic)
        case .insert:
            added += 1
            let place = IndexPath(row: indexPath.row + 1, section: 0)
            rows.insert(("Added row \(added)", .delete), at: place.row)
            insertRows(at: [place], with: .automatic)
        default:
            break
        }
    }
}

// MARK: - SCR-53

extension UKListsSectionController {
    /// SCR-53: a tree. A section snapshot holds rows inside rows; a row's disclosure arrow
    /// shows or hides its children, which slide in under it.
    func trees() -> UKElementRow {
        let row = UKElementRow(id: "SCR-53", title: "A tree in a list")
        row.caption("A collection view list with a section snapshot: tap a row with an arrow to open its own rows")
        let tree = UKSCRTreeList()
        tree.accessibilityIdentifier = "SCR-53-tree"
        row.add(UKEmbedded(tree), fullWidth: true)
        row.caption("The section index: letters along the trailing edge that jump to a section")
        row.add(UKDemoLink("A table with a section index", id: "SCR-53-index"), fullWidth: true)
        return row
    }
}

/// A collection view list of categories three levels deep, with outline disclosure arrows.
final class UKSCRTreeList: UICollectionView {
    private struct Node {
        let name: String
        var children: [Node] = []
    }

    private static let tree = [
        Node(name: "Clothing", children: [
            Node(name: "Outerwear", children: [Node(name: "Coats"), Node(name: "Jackets")]),
            Node(name: "Knitwear"),
            Node(name: "Shirts"),
        ]),
        Node(name: "Shoes", children: [Node(name: "Boots"), Node(name: "Sneakers")]),
        Node(name: "Gift cards"),
    ]

    private var source: UICollectionViewDiffableDataSource<Int, String>!

    init() {
        var configuration = UICollectionLayoutListConfiguration(appearance: .plain)
        configuration.backgroundColor = .clear
        super.init(frame: .zero, collectionViewLayout: UICollectionViewCompositionalLayout.list(using: configuration))
        var parents = Set<String>()
        func collect(_ nodes: [Node]) {
            for node in nodes where !node.children.isEmpty {
                parents.insert(node.name)
                collect(node.children)
            }
        }
        collect(Self.tree)
        let registration = UICollectionView.CellRegistration<UICollectionViewListCell, String> { cell, _, name in
            var content = cell.defaultContentConfiguration()
            content.text = name
            cell.contentConfiguration = content
            cell.accessories = parents.contains(name) ? [.outlineDisclosure(options: .init(style: .cell))] : []
            cell.backgroundConfiguration = .clear()
            cell.accessibilityIdentifier = "SCR-53-\(name)"
        }
        source = UICollectionViewDiffableDataSource(collectionView: self) { view, indexPath, name in
            view.dequeueConfiguredReusableCell(using: registration, for: indexPath, item: name)
        }
        var snapshot = NSDiffableDataSourceSectionSnapshot<String>()
        func append(_ nodes: [Node], to parent: String?) {
            snapshot.append(nodes.map(\.name), to: parent)
            for node in nodes where !node.children.isEmpty {
                append(node.children, to: node.name)
            }
        }
        append(Self.tree, to: nil)
        source.apply(snapshot, to: 0, animatingDifferences: false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}
