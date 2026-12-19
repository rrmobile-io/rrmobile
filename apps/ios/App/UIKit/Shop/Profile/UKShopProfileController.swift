import UIKit

/// SHP-10: the profile.
///
/// For a recorder: a grouped table full of personal details that must be masked, a picture of a
/// person, switches, a pop-up button that opens a menu, and an action sheet.
final class UKShopProfileController: UKShopScreen, UITableViewDataSource, UITableViewDelegate {
    private enum Row {
        case header
        case detail(String, String)
        case order(Order)
        case wishlist
        case dark, language, orderUpdates, newArrivals, offers
        case stores
        case logOut
    }

    private struct Section {
        var title: String?
        var footer: String?
        var id: String?
        var rows: [Row]
    }

    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private var sections: [Section] = []
    private var observer: UKObserver?

    private let darkSwitch = UISwitch()
    private let orderUpdatesSwitch = UISwitch()
    private let newArrivalsSwitch = UISwitch()
    private let offersSwitch = UISwitch()
    private let languageButton = UIButton(type: .system)

    private var customer: Customer { ShopAccount.customer }

    override func viewDidLoad() {
        super.viewDidLoad()
        screenName = "uikit/shop/profile"
        title = "Profile"
        navigationItem.largeTitleDisplayMode = .always
        navigationController?.navigationBar.prefersLargeTitles = true

        tableView.backgroundColor = .clear
        tableView.dataSource = self
        tableView.delegate = self
        tableView.accessibilityIdentifier = "SHP-10-list"
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "row")
        view.addSubview(tableView)
        tableView.pin(to: view)

        // The app's tint is nearly white in the dark theme, and a switch's knob is white.
        for (toggle, id) in [(darkSwitch, "SHP-10-dark"), (orderUpdatesSwitch, "SHP-10-notify-orders"), (newArrivalsSwitch, "SHP-10-notify-new"), (offersSwitch, "SHP-10-notify-offers")] {
            toggle.onTintColor = UKTheme.accent
            toggle.accessibilityIdentifier = id
        }
        orderUpdatesSwitch.isOn = true
        darkSwitch.accessibilityLabel = "Dark theme"
        orderUpdatesSwitch.accessibilityLabel = "Order updates"
        newArrivalsSwitch.accessibilityLabel = "New arrivals"
        offersSwitch.accessibilityLabel = "Offers by email"
        // On when the app is dark, whether the app or the phone chose it. A tap then fixes the
        // theme to dark or light.
        darkSwitch.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            AppSettings.shared.themeMode = self.darkSwitch.isOn ? .dark : .light
        }, for: .valueChanged)
        makeLanguageButton()

        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (controller: UKShopProfileController, _: UITraitCollection) in
            controller.updateDarkSwitch()
        }
        observer = UKObserver { [weak self] in
            guard let self else { return }
            _ = self.shop.signedIn
            _ = self.shop.orders
            _ = self.shop.favorites
            _ = AppSettings.shared.themeMode
            _ = AppSettings.shared.rightToLeft
            self.rebuild()
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateDarkSwitch()
    }

    private func updateDarkSwitch() {
        let dark = traitCollection.userInterfaceStyle == .dark
        if darkSwitch.isOn != dark { darkSwitch.setOn(dark, animated: view.window != nil) }
    }

    /// A pop-up button in a row: UIKit's counterpart of a picker in a list (catalog row SEL-05).
    private func makeLanguageButton() {
        var configuration = UIButton.Configuration.plain()
        configuration.image = UIImage(systemName: "chevron.up.chevron.down", withConfiguration: UIImage.SymbolConfiguration(pointSize: 12, weight: .semibold))
        configuration.imagePlacement = .trailing
        configuration.imagePadding = 6
        configuration.baseForegroundColor = UKTheme.onSurfaceVariant
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 0)
        // The chevrons above stand for the pop-up's own mark, which would show a second pair.
        configuration.indicator = .none
        languageButton.configuration = configuration
        languageButton.showsMenuAsPrimaryAction = true
        languageButton.changesSelectionAsPrimaryAction = true
        languageButton.accessibilityIdentifier = "SHP-10-language"
        languageButton.accessibilityLabel = "Language"
        updateLanguageMenu()
    }

    private func updateLanguageMenu() {
        let rightToLeft = AppSettings.shared.rightToLeft
        let choice = { (title: String, value: Bool) in
            UIAction(title: title, state: rightToLeft == value ? .on : .off) { _ in
                if AppSettings.shared.rightToLeft != value {
                    AppSettings.shared.rightToLeft = value
                }
            }
        }
        languageButton.menu = UIMenu(options: .singleSelection, children: [choice("English", false), choice("العربية", true)])
    }

    // MARK: Sections

    private func rebuild() {
        var sections: [Section] = []
        sections.append(Section(rows: [.header]))
        if shop.signedIn {
            sections.append(Section(title: "Personal details", id: "SHP-10-details", rows: [
                .detail("Full name", customer.fullName),
                .detail("Email", customer.email),
                .detail("Phone", customer.address.phone),
                .detail("Date of birth", customer.birthDate),
                .detail("Address", customer.address.lines.joined(separator: "\n")),
                .detail("Password", "Last changed 2 Sep 2026"),
            ]))
        }
        let orders = shop.signedIn ? shop.orders + ShopAccount.pastOrders : []
        if !orders.isEmpty {
            sections.append(Section(title: "Orders", rows: orders.map { .order($0) }))
        }
        sections.append(Section(rows: [.wishlist]))
        sections.append(Section(
            title: "Preferences",
            footer: "The demo's text is English only. Arabic turns the layout right to left.",
            rows: [.dark, .language, .orderUpdates, .newArrivals, .offers]
        ))
        sections.append(Section(rows: [.stores]))
        if shop.signedIn {
            sections.append(Section(rows: [.logOut]))
        }
        self.sections = sections
        updateLanguageMenu()
        tableView.reloadData()
    }

    func numberOfSections(in tableView: UITableView) -> Int { sections.count }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { sections[section].rows.count }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? { sections[section].title }

    func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? { sections[section].footer }

    func tableView(_ tableView: UITableView, willDisplayHeaderView view: UIView, forSection section: Int) {
        view.accessibilityIdentifier = sections[section].id
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "row", for: indexPath)
        cell.backgroundColor = UKTheme.surfaceContainerLow
        cell.accessoryView = nil
        cell.accessoryType = .none
        cell.selectionStyle = .none
        cell.accessibilityIdentifier = nil
        cell.isAccessibilityElement = false
        cell.accessibilityLabel = nil
        cell.contentView.subviews.filter { $0.tag == 7 }.forEach { $0.removeFromSuperview() }
        var content = cell.defaultContentConfiguration()
        content.textProperties.color = UKTheme.onSurface
        content.textProperties.font = UIFont.preferredFont(forTextStyle: .body)
        content.secondaryTextProperties.color = UKTheme.onSurfaceVariant
        content.secondaryTextProperties.font = AppTextStyle.bodySmall.uiFont
        content.imageProperties.tintColor = UKTheme.primary
        content.textToSecondaryTextVerticalPadding = 2

        switch sections[indexPath.section].rows[indexPath.row] {
        case .header:
            cell.contentConfiguration = nil
            let header = shop.signedIn ? accountHeader() : guestHeader()
            header.tag = 7
            cell.contentView.addSubview(header)
            header.pin(to: cell.contentView, insets: NSDirectionalEdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
            return cell
        case .detail(let label, let value):
            content.text = label
            content.textProperties.font = AppTextStyle.labelSmall.uiFont
            content.textProperties.color = UKTheme.onSurfaceVariant
            content.secondaryText = value
            content.secondaryTextProperties.font = AppTextStyle.bodyLarge.uiFont
            content.secondaryTextProperties.color = UKTheme.onSurface
            cell.isAccessibilityElement = true
            cell.accessibilityLabel = "\(label), \(value)"
            cell.accessibilityIdentifier = "SHP-10-detail-\(label.lowercased().replacingOccurrences(of: " ", with: "-"))"
        case .order(let order):
            cell.contentConfiguration = nil
            let row = orderRow(order)
            row.tag = 7
            cell.contentView.addSubview(row)
            row.pin(to: cell.contentView, insets: NSDirectionalEdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))
            cell.isAccessibilityElement = true
            cell.accessibilityLabel = "\(order.number), \(order.date), \(order.itemCount == 1 ? "1 item" : "\(order.itemCount) items"), \(formatPrice(order.total)), \(order.status.label)"
            cell.accessibilityIdentifier = "SHP-10-order-\(order.number)"
            return cell
        case .wishlist:
            content.image = UIImage(systemName: "heart")
            content.text = "Wishlist"
            content.secondaryText = shop.favorites.count == 1 ? "1 saved item" : "\(shop.favorites.count) saved items"
            cell.isAccessibilityElement = true
            cell.accessibilityLabel = "Wishlist, \(content.secondaryText ?? "")"
            cell.accessibilityIdentifier = "SHP-10-wishlist"
        case .dark:
            content.image = UIImage(systemName: "moon")
            content.text = "Dark theme"
            content.secondaryText = AppSettings.shared.themeMode == .system ? "Following the phone" : nil
            cell.accessoryView = darkSwitch
            updateDarkSwitch()
        case .language:
            content.image = UIImage(systemName: "globe")
            content.text = "Language"
            languageButton.sizeToFit()
            cell.accessoryView = languageButton
        case .orderUpdates:
            content.image = UIImage(systemName: "bell")
            content.text = "Order updates"
            cell.accessoryView = orderUpdatesSwitch
        case .newArrivals:
            content.image = UIImage(systemName: "bell")
            content.text = "New arrivals"
            cell.accessoryView = newArrivalsSwitch
        case .offers:
            content.image = UIImage(systemName: "tag")
            content.text = "Offers by email"
            content.secondaryText = customer.email
            cell.accessoryView = offersSwitch
        case .stores:
            content.image = UIImage(systemName: "storefront")
            content.text = "Find a store"
            content.secondaryText = "\(ShopAccount.stores.count) stores, opening hours, directions"
            cell.accessoryType = .disclosureIndicator
            cell.selectionStyle = .default
            cell.isAccessibilityElement = true
            cell.accessibilityLabel = "Find a store, \(content.secondaryText ?? "")"
            cell.accessibilityTraits = .button
            cell.accessibilityIdentifier = "SHP-10-stores"
        case .logOut:
            content.image = UIImage(systemName: "rectangle.portrait.and.arrow.right")
            content.imageProperties.tintColor = UKTheme.error
            content.text = "Log out"
            content.textProperties.color = UKTheme.error
            content.textProperties.alignment = .center
            cell.selectionStyle = .default
            cell.isAccessibilityElement = true
            cell.accessibilityLabel = "Log out"
            cell.accessibilityTraits = .button
            cell.accessibilityIdentifier = "SHP-10-logout"
        }
        cell.contentConfiguration = content
        return cell
    }

    func tableView(_ tableView: UITableView, shouldHighlightRowAt indexPath: IndexPath) -> Bool {
        switch sections[indexPath.section].rows[indexPath.row] {
        case .stores, .logOut: true
        default: false
        }
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        switch sections[indexPath.section].rows[indexPath.row] {
        case .stores:
            root?.push(.storeLocator(choosing: false), from: self)
        case .logOut:
            confirmLogOut(from: tableView.cellForRow(at: indexPath))
        default:
            break
        }
    }

    // MARK: Rows

    private func accountHeader() -> UIView {
        let avatar = UKShopAvatar(url: DemoImages.url(customer.avatarSlot), size: 72)
        avatar.isAccessibilityElement = true
        avatar.accessibilityLabel = "Profile picture"
        let text = UIStackView([
            UKLabel(customer.fullName, style: .headlineSmall),
            UKLabel("Member since \(customer.memberSince)", style: .bodyMedium, color: UKTheme.onSurfaceVariant),
        ], spacing: 2)
        let row = UIStackView([avatar, text], axis: .horizontal, spacing: 16, alignment: .center)
        row.accessibilityIdentifier = "SHP-10-header"
        return row
    }

    private func guestHeader() -> UIView {
        let icon = UIImageView(image: UIImage(systemName: "person", withConfiguration: UIImage.SymbolConfiguration(pointSize: 30)))
        icon.tintColor = UKTheme.onSurfaceVariant
        icon.contentMode = .center
        icon.backgroundColor = UKTheme.surfaceVariant
        icon.layer.cornerRadius = 36
        icon.isAccessibilityElement = false
        icon.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            icon.widthAnchor.constraint(equalToConstant: 72),
            icon.heightAnchor.constraint(equalToConstant: 72),
        ])
        let text = UIStackView([
            UKLabel("Guest", style: .headlineSmall),
            UKLabel("Log in to see your orders and details.", style: .bodyMedium, color: UKTheme.onSurfaceVariant),
        ], spacing: 2)
        var configuration = UIButton.Configuration.filled()
        configuration.baseBackgroundColor = UKTheme.primary
        configuration.baseForegroundColor = UKTheme.onPrimary
        configuration.cornerStyle = .capsule
        var title = AttributedString("Log in")
        title.font = AppTextStyle.labelLarge.uiFont
        configuration.attributedTitle = title
        let login = UIButton(configuration: configuration, primaryAction: UIAction { [weak self] _ in self?.root?.leave() })
        login.accessibilityIdentifier = "SHP-10-login"
        login.setContentHuggingPriority(.required, for: .horizontal)
        login.setContentCompressionResistancePriority(.required, for: .horizontal)
        let row = UIStackView([icon, text, login], axis: .horizontal, spacing: 16, alignment: .center)
        row.accessibilityIdentifier = "SHP-10-guest"
        return row
    }

    private func orderRow(_ order: Order) -> UIView {
        let icon = UIImageView(image: UIImage(systemName: "receipt"))
        icon.tintColor = UKTheme.onSurfaceVariant
        icon.setContentHuggingPriority(.required, for: .horizontal)
        let text = UIStackView([
            UKLabel(order.number, style: .bodyLarge),
            UKLabel("\(order.date) · \(order.itemCount == 1 ? "1 item" : "\(order.itemCount) items")", style: .bodySmall, color: UKTheme.onSurfaceVariant),
        ], spacing: 2)
        let total = UKLabel(formatPrice(order.total), style: .titleSmall, lines: 1)
        total.font = UKShopStyle.monospacedDigits(.titleSmall)
        let tag = UKShopTag(order.status.label, accent: order.status == .processing)
        let side = UIStackView([total, tag], spacing: 4, alignment: .trailing)
        side.setContentHuggingPriority(.required, for: .horizontal)
        side.setContentCompressionResistancePriority(.required, for: .horizontal)
        return UIStackView([icon, text, side], axis: .horizontal, spacing: 12, alignment: .center)
    }

    // MARK: Logging out

    /// The system's action sheet, to confirm (catalog row OVL-08).
    private func confirmLogOut(from cell: UIView?) {
        let sheet = UIAlertController(title: "Log out?", message: "Your bag stays on this phone. You can log in again at any time.", preferredStyle: .actionSheet)
        sheet.addAction(UIAlertAction(title: "Log out", style: .destructive) { [weak self] _ in
            self?.shop.signedIn = false
            self?.root?.leave()
        })
        sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        sheet.popoverPresentationController?.sourceView = cell ?? view
        present(sheet, animated: true)
    }
}
