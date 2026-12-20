import UIKit

/// SHP-08: the bag.
///
/// For a recorder: a table whose rows can be swiped both ways, rows that leave and come back with
/// Undo, numbers that change, a progress bar, a field whose text is not private (a promo code),
/// and a state with nothing in it.
final class UKShopBagController: UKShopScreen, UITableViewDelegate, UITextFieldDelegate {
    private nonisolated enum Item: Hashable {
        case line(Int), freeDelivery, promo, totals
    }

    private let tableView = UITableView(frame: .zero, style: .plain)
    private var dataSource: UITableViewDiffableDataSource<Int, Item>!
    private let header = UKLabel(style: .bodyMedium, color: UKTheme.onSurfaceVariant)
    private let snackbar = UKShopSnackbar()
    private var observer: UKObserver?

    private let checkoutBar = UIView()
    private let barTotal = UKLabel(style: .titleLarge, lines: 1)

    private let freeDelivery = UIView()
    private let freeDeliveryText = UKLabel(style: .bodyMedium)
    private let freeDeliveryProgress = UIProgressView(progressViewStyle: .default)

    private let promo = UIView()
    private let promoField = UITextField()
    private lazy var promoBox = UKShopField(label: "Promo code", content: promoField, trailing: promoApply)
    private lazy var promoApply = UKShopButton("Apply", kind: .text) { [weak self] in self?.applyPromo() }
    private let promoHint = UKLabel(style: .bodySmall, color: UKTheme.onSurfaceVariant)
    private var promoError: String? {
        didSet { updatePromoHint() }
    }
    private var promoEntry: UIView!
    private var promoApplied: UIView!
    private let promoAppliedCode = UKLabel(style: .titleSmall, color: UKTheme.onAccentContainer)
    private let promoAppliedLabel = UKLabel(style: .bodySmall, color: UKTheme.onAccentContainer)

    private let totals = UKShopTotalsView(id: "SHP-08-totals")

    override func viewDidLoad() {
        super.viewDidLoad()
        screenName = "uikit/shop/bag"
        view.accessibilityIdentifier = "SHP-08"
        title = "Bag"
        navigationItem.largeTitleDisplayMode = .never

        makeCheckoutBar()
        makeFreeDelivery()
        makePromo()

        tableView.backgroundColor = .clear
        tableView.separatorColor = UKTheme.outlineVariant
        tableView.keyboardDismissMode = .interactive
        tableView.sectionHeaderTopPadding = 0
        tableView.delegate = self
        tableView.accessibilityIdentifier = "SHP-08-list"
        tableView.register(UKShopBagRowCell.self, forCellReuseIdentifier: "line")
        tableView.register(UKShopBagHostCell.self, forCellReuseIdentifier: "host")
        view.addSubview(tableView)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        view.bringSubviewToFront(checkoutBar)
        snackbar.attach(to: view, above: checkoutBar.topAnchor)

        dataSource = UITableViewDiffableDataSource(tableView: tableView) { [weak self] tableView, indexPath, item in
            guard let self else { return nil }
            switch item {
            case .line(let id):
                let cell = tableView.dequeueReusableCell(withIdentifier: "line", for: indexPath) as? UKShopBagRowCell
                if let line = self.shop.bag.first(where: { $0.id == id }) {
                    cell?.show(line, controller: self)
                }
                return cell
            case .freeDelivery, .promo, .totals:
                let cell = tableView.dequeueReusableCell(withIdentifier: "host", for: indexPath) as? UKShopBagHostCell
                let hosted: UIView = item == .freeDelivery ? self.freeDelivery : item == .promo ? self.promo : self.totals
                cell?.host(hosted, insets: NSDirectionalEdgeInsets(top: item == .totals ? 20 : 12, leading: 16, bottom: item == .totals ? 32 : 12, trailing: 16))
                return cell
            }
        }
        dataSource.defaultRowAnimation = .fade

        observer = UKObserver { [weak self] in self?.update() }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // The list scrolls under the bar; its end stays above it.
        let covered = checkoutBar.isHidden ? 0 : checkoutBar.frame.height - view.safeAreaInsets.bottom
        if tableView.contentInset.bottom != covered {
            tableView.contentInset.bottom = covered
            tableView.verticalScrollIndicatorInsets.bottom = covered
        }
    }

    // MARK: State

    private func update() {
        let bag = shop.bag
        let totalsNow = shop.totals()
        header.text = shop.bagCount == 1 ? "1 item" : "\(shop.bagCount) items"
        barTotal.text = formatPrice(totalsNow.total)

        // Free delivery.
        let amount = totalsNow.subtotal - totalsNow.discount
        let missing = ShopAccount.freeDeliveryFrom - amount
        freeDeliveryText.text = missing > 0 ? "Add \(formatPrice(missing)) more for free delivery" : "Your delivery is free"
        let progress = Float(min(max(Double(amount) / Double(ShopAccount.freeDeliveryFrom), 0), 1))
        if freeDeliveryProgress.progress != progress {
            freeDeliveryProgress.setProgress(progress, animated: view.window != nil)
        }
        freeDelivery.accessibilityLabel = freeDeliveryText.text
        freeDelivery.accessibilityValue = "\(Int(progress * 100)) percent"

        // The promo code.
        let code = shop.promoCode
        promoApplied.isHidden = code == nil
        promoEntry.isHidden = code != nil
        promoAppliedCode.text = code?.code
        promoAppliedLabel.text = code?.label
        totals.show(totalsNow, discountLabel: code?.code)

        // The list, or the empty state.
        let empty = bag.isEmpty
        if empty != tableView.isHidden {
            showEmpty(empty)
        }
        var snapshot = NSDiffableDataSourceSnapshot<Int, Item>()
        if !empty {
            snapshot.appendSections([0, 1])
            snapshot.appendItems(bag.map { .line($0.id) }, toSection: 0)
            snapshot.appendItems([.freeDelivery, .promo, .totals], toSection: 1)
            let old = dataSource.snapshot()
            snapshot.reconfigureItems(snapshot.itemIdentifiers.filter { old.indexOfItem($0) != nil })
        }
        dataSource.apply(snapshot, animatingDifferences: view.window != nil && !UIAccessibility.isReduceMotionEnabled)
    }

    private func showEmpty(_ empty: Bool) {
        if emptyView == nil {
            makeEmptyView()
        }
        let change = {
            self.tableView.alpha = empty ? 0 : 1
            self.checkoutBar.alpha = empty ? 0 : 1
            self.emptyView?.alpha = empty ? 1 : 0
        }
        tableView.isHidden = false
        checkoutBar.isHidden = false
        emptyView?.isHidden = false
        let finish = {
            self.tableView.isHidden = empty
            self.checkoutBar.isHidden = empty
            self.emptyView?.isHidden = !empty
            self.view.setNeedsLayout()
        }
        snackbar.move(above: empty ? view.safeAreaLayoutGuide.bottomAnchor : checkoutBar.topAnchor)
        if view.window != nil, !UIAccessibility.isReduceMotionEnabled {
            UIView.animate(withDuration: 0.25, animations: change) { _ in finish() }
        } else {
            change()
            finish()
        }
    }

    /// The empty state, in the system's view for it (the counterpart of SwiftUI's
    /// `ContentUnavailableView`).
    private func makeEmptyView() {
        var configuration = UIContentUnavailableConfiguration.empty()
        configuration.image = UIImage(systemName: "bag")
        configuration.imageProperties.tintColor = UKTheme.onSurfaceVariant
        configuration.text = "Your bag is empty"
        configuration.textProperties.font = AppTextStyle.headlineSmall.uiFont
        configuration.textProperties.color = UKTheme.onSurface
        configuration.secondaryText = "Things you add to your bag show up here."
        configuration.secondaryTextProperties.font = AppTextStyle.bodyLarge.uiFont
        configuration.secondaryTextProperties.color = UKTheme.onSurfaceVariant
        var button = UIButton.Configuration.filled()
        button.baseBackgroundColor = UKTheme.primary
        button.baseForegroundColor = UKTheme.onPrimary
        button.cornerStyle = .capsule
        button.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 24, bottom: 12, trailing: 24)
        var title = AttributedString("Start shopping")
        title.font = AppTextStyle.labelLarge.uiFont
        button.attributedTitle = title
        configuration.button = button
        configuration.buttonProperties.primaryAction = UIAction { [weak self] _ in self?.root?.showHome() }
        let emptyView = UIContentUnavailableView(configuration: configuration)
        emptyView.accessibilityIdentifier = "SHP-08-empty"
        emptyView.isHidden = true
        view.insertSubview(emptyView, belowSubview: snackbar)
        emptyView.pin(to: view.safeAreaLayoutGuide)
        emptyView.layoutIfNeeded()
        Self.find(UIButton.self, in: emptyView)?.accessibilityIdentifier = "SHP-08-start-shopping"
        self.emptyView = emptyView
    }

    private var emptyView: UIContentUnavailableView?

    private static func find<T: UIView>(_ type: T.Type, in view: UIView) -> T? {
        for subview in view.subviews {
            if let found = subview as? T { return found }
            if let found = find(type, in: subview) { return found }
        }
        return nil
    }

    // MARK: Parts

    private func makeCheckoutBar() {
        let caption = UKLabel("Total", style: .labelMedium, color: UKTheme.onSurfaceVariant, lines: 1)
        barTotal.font = UKShopStyle.monospacedDigits(.titleLarge)
        barTotal.accessibilityIdentifier = "SHP-08-bar-total"
        let total = UIStackView([caption, barTotal], spacing: 0)
        let checkout = UKShopButton("Check out", symbol: "lock") { [weak self] in
            guard let self else { return }
            self.root?.push(.checkout, from: self)
        }
        checkout.minimumHeight = 52
        checkout.accessibilityIdentifier = "SHP-08-checkout"
        checkout.setContentHuggingPriority(.required, for: .horizontal)
        let filler = UIView()
        filler.setContentHuggingPriority(.init(1), for: .horizontal)
        let row = UIStackView([total, filler, checkout], axis: .horizontal, spacing: 12, alignment: .center)

        checkoutBar.backgroundColor = UKTheme.surfaceContainerLow
        let line = UKShopLine()
        checkoutBar.addSubview(line)
        checkoutBar.addSubview(row)
        view.addSubview(checkoutBar)
        [checkoutBar, line, row].forEach { $0.translatesAutoresizingMaskIntoConstraints = false }
        NSLayoutConstraint.activate([
            checkoutBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            checkoutBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            checkoutBar.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            line.topAnchor.constraint(equalTo: checkoutBar.topAnchor),
            line.leadingAnchor.constraint(equalTo: checkoutBar.leadingAnchor),
            line.trailingAnchor.constraint(equalTo: checkoutBar.trailingAnchor),
            row.topAnchor.constraint(equalTo: checkoutBar.topAnchor, constant: 10),
            row.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            row.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),
            row.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -10),
        ])
    }

    private func makeFreeDelivery() {
        let icon = UIImageView(image: UIImage(systemName: "shippingbox"))
        icon.tintColor = UKTheme.onSurface
        icon.preferredSymbolConfiguration = UIImage.SymbolConfiguration(font: AppTextStyle.bodyMedium.uiFont)
        icon.setContentHuggingPriority(.required, for: .horizontal)
        let label = UIStackView([icon, freeDeliveryText], axis: .horizontal, spacing: 8, alignment: .center)
        freeDeliveryProgress.progressTintColor = UKTheme.primary
        freeDeliveryProgress.trackTintColor = UKTheme.surfaceContainerHighest
        let stack = UIStackView([label, freeDeliveryProgress], spacing: 8)
        freeDelivery.addSubview(stack)
        stack.pin(to: freeDelivery, insets: NSDirectionalEdgeInsets(top: 12, leading: 0, bottom: 12, trailing: 0))
        freeDelivery.isAccessibilityElement = true
        freeDelivery.accessibilityIdentifier = "SHP-08-free-delivery"
    }

    private func makePromo() {
        // A promo code is not private: when the SDK exists, this field is the one the app marks
        // as safe to record.
        promoField.autocapitalizationType = .allCharacters
        promoField.autocorrectionType = .no
        promoField.spellCheckingType = .no
        promoField.returnKeyType = .done
        promoField.delegate = self
        promoField.accessibilityLabel = "Promo code"
        promoField.accessibilityIdentifier = "SHP-08-promo"
        var previous = ""
        promoField.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            let now = self.promoField.text ?? ""
            if now.uppercased() != previous.uppercased(), !now.isEmpty {
                self.promoError = nil
            }
            previous = now
        }, for: .editingChanged)
        promoApply.accessibilityIdentifier = "SHP-08-promo-apply"
        let hintHolder = UKPaddingView(promoHint, insets: NSDirectionalEdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
        promoEntry = UKPaddingView(UIStackView([promoBox, hintHolder], spacing: 4), insets: NSDirectionalEdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
        updatePromoHint()

        let tag = UIImageView(image: UIImage(systemName: "tag"))
        tag.tintColor = UKTheme.onAccentContainer
        tag.setContentHuggingPriority(.required, for: .horizontal)
        let text = UIStackView([promoAppliedCode, promoAppliedLabel], spacing: 0)
        let remove = UKShopButton("Remove", kind: .text) { [weak self] in self?.shop.promoCode = nil }
        remove.foreground = UKTheme.onAccentContainer
        remove.accessibilityIdentifier = "SHP-08-promo-remove"
        remove.setContentHuggingPriority(.required, for: .horizontal)
        let row = UIStackView([tag, text, remove], axis: .horizontal, spacing: 12, alignment: .center)
        let card = UKPaddingView(row, insets: NSDirectionalEdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 12))
        card.backgroundColor = UKTheme.accentContainer
        UKShopStyle.round(card, Radius.medium)
        card.accessibilityIdentifier = "SHP-08-promo-applied"
        promoApplied = UKPaddingView(card, insets: NSDirectionalEdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))

        let stack = UIStackView([promoEntry, promoApplied], spacing: 0)
        promo.addSubview(stack)
        stack.pin(to: promo)
    }

    private func updatePromoHint() {
        promoHint.text = promoError ?? "Try \(ShopAccount.promoCodes[0].code)."
        promoHint.textColor = promoError == nil ? UKTheme.onSurfaceVariant : UKTheme.error
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        applyPromo()
        return false
    }

    private func applyPromo() {
        // The field keeps what was typed. The code is tidied here, when it is used: a field whose
        // text is changed while the user types can lose the keys that follow.
        let code = (promoField.text ?? "").trimmingCharacters(in: .whitespaces).uppercased()
        if code.isEmpty {
            promoError = "Enter a code first."
        } else if let match = ShopAccount.promoCode(code) {
            if match.discount(shop.subtotal) == 0 {
                promoError = "\(match.code) needs a bigger bag: \(match.label)."
            } else {
                shop.promoCode = match
                promoError = nil
                promoField.text = ""
                promoField.resignFirstResponder()
            }
        } else {
            promoError = "“\(code)” is not a valid code."
        }
        // The hint can take another line: the row grows.
        tableView.performBatchUpdates(nil)
    }

    // MARK: Rows

    fileprivate func openDetails(of line: BagLine, from photo: UIView) {
        root?.push(.details(line.productNumber, from: "bag-\(line.id)"), from: self) { [weak photo] in photo }
    }

    /// Takes a row out of the bag, into the wishlist when it is saved, and offers Undo.
    fileprivate func takeOut(lineId: Int, saved: Bool) {
        guard let removed = shop.removeFromBag(lineId: lineId) else { return }
        let line = removed.line
        let wasFavorite = shop.isFavorite(line.productNumber)
        if saved, !wasFavorite {
            shop.toggleFavorite(line.productNumber)
        }
        snackbar.show(ShopNotice(
            message: saved ? "Saved \(line.product.name) for later." : "Removed \(line.product.name).",
            actionTitle: "Undo",
            action: { [shop] in
                shop.restoreToBag(index: removed.index, line: removed.line)
                if saved, !wasFavorite {
                    shop.toggleFavorite(line.productNumber)
                }
            },
            seconds: 6
        ))
    }

    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        guard section == 0 else { return nil }
        // The label is as wide as its text and sits at the leading edge, so that it starts on
        // the right when the layout runs right to left. (A section header's full-width label kept
        // its text on the left there.)
        let row = UIStackView([header], axis: .vertical, alignment: .leading)
        let holder = UKPaddingView(row, insets: NSDirectionalEdgeInsets(top: 28, leading: 16, bottom: 12, trailing: 16))
        holder.backgroundColor = UKTheme.background
        return holder
    }

    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        section == 0 ? UITableView.automaticDimension : 0
    }

    func tableView(_ tableView: UITableView, shouldHighlightRowAt indexPath: IndexPath) -> Bool {
        false
    }

    /// Swipe from the leading edge to save, from the trailing edge to remove (catalog row GES-07).
    func tableView(_ tableView: UITableView, leadingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard case .line(let id) = dataSource.itemIdentifier(for: indexPath) else { return nil }
        let save = UIContextualAction(style: .normal, title: "Save for later") { [weak self] _, _, done in
            self?.takeOut(lineId: id, saved: true)
            done(true)
        }
        save.image = UIImage(systemName: "heart")
        save.backgroundColor = UKTheme.accent
        return UISwipeActionsConfiguration(actions: [save])
    }

    func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard case .line(let id) = dataSource.itemIdentifier(for: indexPath) else { return nil }
        let remove = UIContextualAction(style: .destructive, title: "Remove") { [weak self] _, _, done in
            self?.takeOut(lineId: id, saved: false)
            done(true)
        }
        remove.image = UIImage(systemName: "trash")
        return UISwipeActionsConfiguration(actions: [remove])
    }
}

/// A row of the bag's second section, which shows a view the screen keeps: the free delivery
/// hint, the promo code or the totals. It has no line under it.
private final class UKShopBagHostCell: UITableViewCell {
    func host(_ view: UIView, insets: NSDirectionalEdgeInsets) {
        backgroundColor = .clear
        selectionStyle = .none
        separatorInset = UIEdgeInsets(top: 0, left: 0, bottom: 0, right: .greatestFiniteMagnitude)
        guard view.superview !== contentView else { return }
        contentView.subviews.forEach { $0.removeFromSuperview() }
        contentView.addSubview(view)
        view.pin(to: contentView, insets: insets)
    }
}

/// One product in the bag: photo, what it is, its price, a remove button and the quantity.
private final class UKShopBagRowCell: UITableViewCell {
    private let photo = UKShopImageBox(padding: 6)
    private let photoButton = UKPressableControl()
    private let brand = UKLabel(style: .labelSmall, color: UKTheme.onSurfaceVariant, lines: 1)
    private let name = UKLabel(style: .titleSmall, lines: 1)
    private let variant = UKLabel(style: .bodySmall, color: UKTheme.onSurfaceVariant, lines: 1)
    private let total = UKLabel(style: .titleSmall, lines: 1)
    private let remove = UIButton(type: .system)
    private let side = UIStackView([], spacing: 4, alignment: .trailing)
    private var stepper: UKShopQuantityStepper?
    private var lineId: Int?
    private weak var controller: UKShopBagController?
    private var line: BagLine?

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear
        selectionStyle = .none

        UKShopStyle.round(photo, Radius.medium)
        photo.isUserInteractionEnabled = false
        photoButton.addSubview(photo)
        photo.pin(to: photoButton)
        photoButton.isAccessibilityElement = true
        photoButton.accessibilityTraits = .button
        photoButton.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            photoButton.widthAnchor.constraint(equalToConstant: 88),
            photoButton.heightAnchor.constraint(equalToConstant: 88),
        ])
        photoButton.addAction(UIAction { [weak self] _ in
            guard let self, let line = self.line else { return }
            self.controller?.openDetails(of: line, from: self.photo)
        }, for: .primaryActionTriggered)

        total.font = UKShopStyle.monospacedDigits(.titleSmall)
        let totalHolder = UKPaddingView(total, insets: NSDirectionalEdgeInsets(top: 4, leading: 0, bottom: 0, trailing: 0))
        let text = UIStackView([brand, name, variant, totalHolder], spacing: 2)

        var configuration = UIButton.Configuration.plain()
        configuration.image = UIImage(systemName: "trash")
        configuration.baseForegroundColor = UKTheme.onSurfaceVariant
        remove.configuration = configuration
        remove.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            // At least 40 points, and more when the text size makes the icon bigger.
            remove.widthAnchor.constraint(greaterThanOrEqualToConstant: 40),
            remove.heightAnchor.constraint(greaterThanOrEqualToConstant: 40),
        ])
        remove.addAction(UIAction { [weak self] _ in
            guard let self, let id = self.lineId else { return }
            self.controller?.takeOut(lineId: id, saved: false)
        }, for: .primaryActionTriggered)
        side.addArrangedSubview(remove)
        side.setContentHuggingPriority(.required, for: .horizontal)
        side.setContentCompressionResistancePriority(.required, for: .horizontal)

        let row = UIStackView([photoButton, text, side], axis: .horizontal, spacing: 12, alignment: .top)
        contentView.addSubview(row)
        // The row's own space and a list row's, as in the SwiftUI bag.
        row.pin(to: contentView, insets: NSDirectionalEdgeInsets(top: 24, leading: 16, bottom: 24, trailing: 16))
        // The line under a row starts where its text does.
        separatorInset = UIEdgeInsets(top: 0, left: 16 + 88 + 12, bottom: 0, right: 16)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func show(_ line: BagLine, controller: UKShopBagController) {
        self.controller = controller
        self.line = line
        let product = line.product
        photo.url = product.photos[0]
        photoButton.accessibilityLabel = product.name
        brand.text = product.brand.uppercased()
        name.text = product.name
        variant.text = "\(line.color) · \(line.size)"
        total.text = formatPrice(line.total)
        total.accessibilityIdentifier = "SHP-08-row-\(line.id)-total"
        remove.accessibilityLabel = "Remove \(product.name)"
        remove.accessibilityIdentifier = "SHP-08-row-\(line.id)-remove"
        accessibilityIdentifier = "SHP-08-row-\(line.id)"

        // A new row gets a new stepper, so its number does not roll from another row's.
        if lineId != line.id || stepper == nil {
            stepper?.removeFromSuperview()
            let stepper = UKShopQuantityStepper(quantity: line.quantity, id: "SHP-08-row-\(line.id)-quantity")
            side.addArrangedSubview(stepper)
            self.stepper = stepper
        } else {
            stepper?.quantity = line.quantity
        }
        let shop = controller.shop
        let id = line.id
        stepper?.onChange = { quantity in shop.setQuantity(lineId: id, quantity: quantity) }
        lineId = line.id
    }
}
