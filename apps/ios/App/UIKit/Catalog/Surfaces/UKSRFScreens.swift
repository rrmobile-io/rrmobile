import UIKit

// The screens that rows of the Surfaces section open: the standard screen frame (SRF-10) and a
// form from a storyboard (SRF-51). The rows themselves are links to them.

// MARK: - SRF-10 and SRF-51, the rows

extension UKSurfacesSectionController {
    /// SRF-10: the frame most screens are built from. The screen is the sample: it needs a
    /// navigation bar and a toolbar of its own.
    func screenFrame() -> UKElementRow {
        let row = UKElementRow(
            id: "SRF-10",
            title: "The standard screen frame",
            note: "A title, bar buttons, a toolbar and a strip pinned under the navigation bar with additionalSafeAreaInsets: the frame most screens are built from."
        )
        row.add(UKDemoLink("Open the screen", id: "SRF-10-frame"), fullWidth: true)
        return row
    }

    /// SRF-51: a form. UIKit builds one as a table view controller with static cells, which only
    /// a storyboard can hold.
    func formAndSection() -> UKElementRow {
        let row = UKElementRow(
            id: "SRF-51",
            title: "Form and Section",
            note: "A table view controller from a storyboard, with static cells: a field, a value, a switch, a prominent header and a disclosure row."
        )
        row.add(UKDemoLink("Open the form", id: "SRF-51-form"), fullWidth: true)
        return row
    }
}

// MARK: - SRF-10-frame

/// The screen of SRF-10: a list of orders under a navigation bar, with a filter strip pinned
/// under the bar and a toolbar at the bottom.
///
/// The strip sits above the safe area: the screen moves its own safe area down by the strip's
/// height with `additionalSafeAreaInsets`, so the table starts below the strip and scrolls
/// under it, as it does under the navigation bar.
final class UKSRFOrdersController: UKDemoController, UITableViewDataSource, UITableViewDelegate {
    private struct Order {
        let id: String
        let detail: String
        let total: String
        var returned = false
    }

    private let orders = [
        Order(id: "RR-10482", detail: "2 Nov 2026 · 2 items", total: "$214.00"),
        Order(id: "RR-10377", detail: "18 Sep 2026 · 1 item", total: "$89.00"),
        Order(id: "RR-10251", detail: "3 Jul 2026 · 1 item", total: "$129.00", returned: true),
        Order(id: "RR-10198", detail: "21 May 2026 · 3 items", total: "$310.00"),
        Order(id: "RR-10102", detail: "9 Mar 2026 · 1 item", total: "$59.00"),
        Order(id: "RR-10077", detail: "30 Jan 2026 · 2 items", total: "$148.00", returned: true),
        Order(id: "RR-10031", detail: "12 Dec 2025 · 4 items", total: "$402.00"),
        Order(id: "RR-09954", detail: "4 Oct 2025 · 1 item", total: "$75.00"),
        Order(id: "RR-09871", detail: "17 Aug 2025 · 2 items", total: "$166.00", returned: true),
        Order(id: "RR-09790", detail: "2 Jun 2025 · 1 item", total: "$99.00"),
    ]
    private let filters = ["All", "Delivered", "Returned"]

    private let table = UITableView(frame: .zero, style: .insetGrouped)
    private let strip = UIVisualEffectView(effect: UIBlurEffect(style: .systemChromeMaterial))
    private let picker = UISegmentedControl()
    private let status = UILabel()
    private let frameInfo = UKReadout()
    private var selectButton: UIBarButtonItem!

    private var shown: [Order] {
        switch picker.selectedSegmentIndex {
        case 1: orders.filter { !$0.returned }
        case 2: orders.filter(\.returned)
        default: orders
        }
    }

    init() {
        super.init(title: "Orders", id: "SRF-10-frame")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        table.dataSource = self
        table.delegate = self
        table.allowsMultipleSelectionDuringEditing = true
        table.cellLayoutMarginsFollowReadableWidth = true
        table.backgroundColor = UKTheme.background
        table.accessibilityIdentifier = "SRF-10-list"
        view.addSubview(table)
        table.pin(to: view)

        for (index, filter) in filters.enumerated() {
            picker.insertSegment(withTitle: filter, at: index, animated: false)
        }
        picker.selectedSegmentIndex = 0
        picker.addAction(UIAction { [weak self] _ in self?.refresh() }, for: .valueChanged)
        strip.accessibilityIdentifier = "SRF-10-inset"
        strip.contentView.addSubview(picker)
        picker.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(strip)
        strip.translatesAutoresizingMaskIntoConstraints = false
        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            strip.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            strip.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            strip.bottomAnchor.constraint(equalTo: guide.topAnchor),
            picker.topAnchor.constraint(equalTo: strip.contentView.topAnchor, constant: 8),
            picker.bottomAnchor.constraint(equalTo: strip.contentView.bottomAnchor, constant: -8),
            // The screen's readable width, not the strip's: the strip lies outside the safe
            // area it makes, and its own guides would change with it.
            picker.leadingAnchor.constraint(equalTo: view.readableContentGuide.leadingAnchor),
            picker.trailingAnchor.constraint(equalTo: view.readableContentGuide.trailingAnchor),
        ])

        selectButton = UIBarButtonItem(title: "Select", primaryAction: UIAction { [weak self] _ in self?.toggleEditing() })
        selectButton.accessibilityIdentifier = "SRF-10-select"
        navigationItem.rightBarButtonItems = [navigationItem.rightBarButtonItem, selectButton].compactMap { $0 }

        status.font = .preferredFont(forTextStyle: .footnote)
        status.adjustsFontForContentSizeCategory = true
        status.textColor = .secondaryLabel
        status.accessibilityIdentifier = "SRF-10-status"
        let filter = UIBarButtonItem(title: "Filter", image: UIImage(systemName: "line.3.horizontal.decrease"), primaryAction: nil)
        let export = UIBarButtonItem(title: "Export", image: UIImage(systemName: "square.and.arrow.up"), primaryAction: nil)
        toolbarItems = [filter, .flexibleSpace(), UIBarButtonItem(customView: status), .flexibleSpace(), export]

        frameInfo.textAlignment = .natural
        frameInfo.numberOfLines = 0
        frameInfo.accessibilityIdentifier = "SRF-10-frame-info"
        refresh()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setToolbarHidden(false, animated: animated)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.setToolbarHidden(true, animated: animated)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // The strip's own height becomes the screen's extra safe area at the top.
        let height = strip.bounds.height
        if height > 0, abs(additionalSafeAreaInsets.top - height) > 0.5 {
            additionalSafeAreaInsets.top = height
        }
        let insets = view.safeAreaInsets
        let text = "safe area: top \(Int(insets.top)) · bottom \(Int(insets.bottom)) · layout margins: \(Int(view.directionalLayoutMargins.leading)) · readable width: \(Int(view.readableContentGuide.layoutFrame.width))"
        if frameInfo.text != text { frameInfo.text = text }
        guard table.bounds.width > 40 else { return }
        // Measured on every pass: the text and its size both change.
        let size = frameInfo.sizeThatFits(CGSize(width: table.bounds.width - 40, height: .greatestFiniteMagnitude))
        if abs((table.tableHeaderView?.bounds.height ?? 0) - (size.height + 16)) > 0.5 {
            let header = UIView(frame: CGRect(x: 0, y: 0, width: table.bounds.width, height: size.height + 16))
            // Made after the screen was laid out, the header takes the screen's direction.
            header.semanticContentAttribute = view.semanticContentAttribute
            frameInfo.semanticContentAttribute = view.semanticContentAttribute
            header.addSubview(frameInfo)
            frameInfo.frame = CGRect(x: 20, y: 8, width: table.bounds.width - 40, height: size.height)
            frameInfo.autoresizingMask = [.flexibleWidth]
            table.tableHeaderView = header
        }
    }

    private func toggleEditing() {
        let editing = !table.isEditing
        table.setEditing(editing, animated: true)
        selectButton.title = editing ? "Done" : "Select"
        refreshStatus()
    }

    private func refresh() {
        table.reloadData()
        refreshStatus()
    }

    private func refreshStatus() {
        if table.isEditing {
            status.text = "\(table.indexPathsForSelectedRows?.count ?? 0) selected"
        } else {
            status.text = "\(shown.count) orders"
        }
        status.sizeToFit()
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        shown.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let order = shown[indexPath.row]
        let cell = tableView.dequeueReusableCell(withIdentifier: "order") ?? UITableViewCell(style: .default, reuseIdentifier: "order")
        var content = UIListContentConfiguration.subtitleCell()
        content.text = order.id
        content.secondaryText = order.returned ? "\(order.detail) · returned" : order.detail
        cell.contentConfiguration = content
        let total = cell.accessoryView as? UILabel ?? UILabel()
        total.text = order.total
        total.font = UIFontMetrics(forTextStyle: .body).scaledFont(for: .monospacedDigitSystemFont(ofSize: 17, weight: .regular), compatibleWith: tableView.traitCollection)
        total.textColor = .secondaryLabel
        total.sizeToFit()
        cell.accessoryView = total
        cell.accessibilityIdentifier = order.id
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        if !tableView.isEditing {
            tableView.deselectRow(at: indexPath, animated: true)
        }
        refreshStatus()
    }

    func tableView(_ tableView: UITableView, didDeselectRowAt indexPath: IndexPath) {
        refreshStatus()
    }
}

// MARK: - SRF-51-form

/// The form of SRF-51, from `UKSRFForm.storyboard`. The cells, the field and the switch are in
/// the storyboard; the code adds the settings button, the screen name, the prominent header of
/// the third section and the size row's choices.
final class UKSRFFormController: UITableViewController {
    @IBOutlet private var nameField: UITextField!
    @IBOutlet private var sizeLabel: UILabel!
    @IBOutlet private var updatesSwitch: UISwitch!

    private let sizes = ["S", "M", "L"]

    /// The form, as the storyboard makes it.
    static func fromStoryboard() -> UIViewController {
        UIStoryboard(name: "UKSRFForm", bundle: nil).instantiateInitialViewController() ?? UKNotBuiltController()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        UKSRFScreenSupport.prepare(self, id: "SRF-51-form")
        nameField.addAction(UIAction { [weak self] _ in self?.nameField.resignFirstResponder() }, for: .editingDidEndOnExit)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        UKSRFScreenSupport.willAppear(self)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        UKSRFScreenSupport.didAppear(id: "SRF-51-form")
    }

    override func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        guard section == 2 else { return nil }
        let header = UITableViewHeaderFooterView(reuseIdentifier: nil)
        var content = UIListContentConfiguration.prominentInsetGroupedHeader()
        content.text = "A prominent header"
        header.contentConfiguration = content
        return header
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        if indexPath == IndexPath(row: 1, section: 0) {
            let index = sizes.firstIndex(of: sizeLabel.text ?? "M") ?? 1
            sizeLabel.text = sizes[(index + 1) % sizes.count]
            tableView.deselectRow(at: indexPath, animated: true)
        }
    }
}

/// The second screen of SRF-51's storyboard, shown by the disclosure row's segue.
final class UKSRFAddressesController: UITableViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        UKSRFScreenSupport.prepare(self, id: "SRF-51-addresses")
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        UKSRFScreenSupport.willAppear(self)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        UKSRFScreenSupport.didAppear(id: "SRF-51-addresses")
    }
}
