import UIKit

// MARK: - Address

/// Step 1: where the order goes, as a grouped table: UIKit's form (catalog row LAY-11). Every
/// field says what it holds with a content type, so the keyboard can offer the user's own address.
final class UKShopAddressStep: UKShopCheckoutStep, UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate {
    private(set) var form = AddressForm()
    /// Called when Done is pressed in the last field.
    var onReturnFromLastField: () -> Void = {}

    private let shop: ShopState
    private let table = UITableView(frame: .zero, style: .insetGrouped)
    private var rows: [UIView] = []
    private var fields: [(tag: String, field: UKShopFormField)] = []

    init(shop: ShopState) {
        self.shop = shop
        super.init(frame: .zero)
        accessibilityIdentifier = "SHP-09-address"
        let name = field("Full name", tag: "name", type: .name, capitals: .words) { $0.fullName = $1 }
        let street = field("Street address", tag: "street", type: .streetAddressLine1, capitals: .words) { $0.street = $1 }
        let apartment = field("Apartment, suite (optional)", tag: "apartment", type: .streetAddressLine2, capitals: .words) { $0.apartment = $1 }
        let city = field("City", tag: "city", type: .addressCity, capitals: .words) { $0.city = $1 }
        let state = field("State", tag: "state", type: .addressState, capitals: .allCharacters) { $0.state = $1 }
        let zip = field("ZIP code", tag: "zip", type: .postalCode, capitals: .none) { $0.zip = $1 }
        zip.textField.keyboardType = .numberPad
        let country = field("Country", tag: "country", type: .countryName, capitals: .words) { $0.country = $1 }
        country.textField.text = form.country
        let phone = field("Phone", tag: "phone", type: .telephoneNumber, capitals: .none) { $0.phone = $1 }
        phone.textField.keyboardType = .phonePad
        phone.textField.returnKeyType = .done

        // Capitals once the field is left, not while it is typed in.
        state.textField.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            let upper = self.form.state.uppercased()
            if upper != self.form.state {
                self.form.state = upper
                state.textField.text = upper
            }
        }, for: .editingDidEnd)

        let divider = UIView()
        divider.backgroundColor = UKTheme.outlineVariant
        divider.translatesAutoresizingMaskIntoConstraints = false
        divider.widthAnchor.constraint(equalToConstant: 1).isActive = true
        let stateZip = UIStackView([state, divider, zip], axis: .horizontal, spacing: 12, alignment: .fill)
        state.widthAnchor.constraint(equalTo: zip.widthAnchor).isActive = true

        if shop.signedIn {
            let saved = UKShopFormButton("Use my saved address", symbol: "mappin.and.ellipse") { [weak self] in
                self?.fillSaved()
            }
            saved.accessibilityIdentifier = "SHP-09-saved-address"
            rows.append(saved)
        }
        rows += [name, street, apartment, city, stateZip, country, phone]

        table.backgroundColor = .clear
        // The card sits 16 points from the edges, as the SwiftUI form's does.
        table.preservesSuperviewLayoutMargins = false
        table.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16)
        table.dataSource = self
        table.delegate = self
        table.keyboardDismissMode = .interactive
        table.register(UITableViewCell.self, forCellReuseIdentifier: "row")
        addSubview(table)
        table.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func field(_ label: String, tag: String, type: UITextContentType, capitals: UITextAutocapitalizationType, set: @escaping (inout AddressForm, String) -> Void) -> UKShopFormField {
        let field = UKShopFormField(label)
        field.textField.textContentType = type
        field.textField.autocapitalizationType = capitals
        field.textField.returnKeyType = .next
        field.textField.delegate = self
        field.textField.accessibilityIdentifier = "SHP-09-address-\(tag)"
        field.textField.addAction(UIAction { [weak self, weak field] _ in
            guard let self, let field else { return }
            set(&self.form, field.textField.text ?? "")
            if self.showErrors { self.refresh() }
        }, for: .editingChanged)
        field.textField.addAction(UIAction { [weak self, weak field] _ in
            guard let self, let field else { return }
            Task { self.reveal(field) }
        }, for: .editingDidBegin)
        fields.append((tag, field))
        return field
    }

    private func reveal(_ view: UIView) {
        let rect = view.convert(view.bounds, to: table).insetBy(dx: 0, dy: -16)
        table.scrollRectToVisible(rect, animated: true)
    }

    private func fillSaved() {
        form.fill(from: ShopAccount.customer.address)
        let values = ["name": form.fullName, "street": form.street, "apartment": form.apartment, "city": form.city, "state": form.state, "zip": form.zip, "country": form.country, "phone": form.phone]
        for (tag, field) in fields {
            field.textField.text = values[tag]
        }
        refresh()
    }

    override func refresh() {
        let problems = showErrors ? form.problems : [:]
        var changed = false
        for (tag, field) in fields where field.problem != problems[tag] {
            field.problem = problems[tag]
            changed = true
        }
        if changed {
            table.performBatchUpdates(nil)
        }
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        guard let index = fields.firstIndex(where: { $0.field.textField === textField }) else { return true }
        if index + 1 < fields.count {
            fields[index + 1].field.textField.becomeFirstResponder()
        } else {
            textField.resignFirstResponder()
            onReturnFromLastField()
        }
        return false
    }

    func numberOfSections(in tableView: UITableView) -> Int { 1 }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { rows.count }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "row", for: indexPath)
        cell.backgroundColor = UKTheme.surfaceContainerLow
        cell.selectionStyle = .none
        let row = rows[indexPath.row]
        if row.superview !== cell.contentView {
            cell.contentView.subviews.forEach { $0.removeFromSuperview() }
            cell.contentView.addSubview(row)
            row.pin(to: cell.contentView, insets: NSDirectionalEdgeInsets(top: 11, leading: 16, bottom: 11, trailing: 16))
        }
        return cell
    }

    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        // The label takes the table's direction before its text, so that the text starts on
        // the right when the layout runs right to left.
        let title = UKLabel(style: .titleLarge)
        title.semanticContentAttribute = tableView.semanticContentAttribute
        title.text = "Where should it go?"
        // The title starts where the text of the rows does.
        return UKPaddingView(title, insets: NSDirectionalEdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
    }

    func tableView(_ tableView: UITableView, shouldHighlightRowAt indexPath: IndexPath) -> Bool { false }
}

/// One field of the address form: a small label, the text, and what is wrong with it, if anything.
final class UKShopFormField: UIView {
    let textField = UITextField()
    private let label: UKLabel
    private let problemLabel = UKLabel(style: .bodySmall, color: UKTheme.error)

    var problem: String? {
        didSet {
            problemLabel.text = problem
            problemLabel.isHidden = problem == nil
            label.textColor = problem == nil ? UKTheme.onSurfaceVariant : UKTheme.error
        }
    }

    init(_ title: String) {
        label = UKLabel(title, style: .labelSmall, color: UKTheme.onSurfaceVariant)
        super.init(frame: .zero)
        textField.accessibilityLabel = title
        textField.font = UIFont.preferredFont(forTextStyle: .body)
        textField.adjustsFontForContentSizeCategory = true
        textField.textColor = UKTheme.onSurface
        textField.autocorrectionType = .no
        textField.heightAnchor.constraint(greaterThanOrEqualToConstant: 30).isActive = true
        problemLabel.isHidden = true
        let stack = UIStackView([label, textField, problemLabel], spacing: 2)
        addSubview(stack)
        stack.pin(to: self)
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(focus)))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    @objc private func focus() {
        textField.becomeFirstResponder()
    }
}

/// A row of a form that is a button: a symbol and a title in ink.
final class UKShopFormButton: UKPressableControl {
    init(_ title: String, symbol: String, action: @escaping () -> Void) {
        super.init(frame: .zero)
        let icon = UIImageView(image: UIImage(systemName: symbol))
        icon.tintColor = UKTheme.primary
        icon.setContentHuggingPriority(.required, for: .horizontal)
        let label = UKLabel(title, style: .bodyLarge, color: UKTheme.primary)
        let row = UIStackView([icon, label], axis: .horizontal, spacing: 12, alignment: .center)
        row.isUserInteractionEnabled = false
        addSubview(row)
        row.pin(to: self, insets: NSDirectionalEdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
        isAccessibilityElement = true
        accessibilityLabel = title
        accessibilityTraits = .button
        addAction(UIAction { _ in action() }, for: .primaryActionTriggered)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

// MARK: - Delivery

/// Step 2: three radio rows, and the store when the order is picked up (catalog row SEL-03).
final class UKShopDeliveryStep: UKShopCheckoutStep {
    private(set) var option = DeliveryOption.standard
    var store: Store? {
        didSet { refresh() }
    }

    private let shop: ShopState
    private var radios: [(option: DeliveryOption, row: UKShopRadioRow)] = []
    private let storeRow = UIView()
    private let storeName = UKLabel(style: .bodyLarge)
    private let chooseButton: UKShopButton

    init(shop: ShopState, chooseStore: @escaping () -> Void) {
        self.shop = shop
        chooseButton = UKShopButton("Choose", kind: .text, action: chooseStore)
        super.init(frame: .zero)
        let title = UKLabel("How should it arrive?", style: .titleLarge)
        for choice in DeliveryOption.allCases {
            let row = UKShopRadioRow(title: choice.title, detail: choice.detail) { [weak self] in
                guard let self else { return }
                self.option = choice
                self.refresh(animated: true)
            }
            row.accessibilityIdentifier = "SHP-09-delivery-\(choice.rawValue.lowercased())"
            radios.append((choice, row))
        }
        let group = UIStackView(radios.map(\.row), spacing: 12)
        group.accessibilityIdentifier = "SHP-09-delivery"

        let icon = UIImageView(image: UIImage(systemName: "storefront"))
        icon.tintColor = UKTheme.onSurface
        icon.setContentHuggingPriority(.required, for: .horizontal)
        storeName.accessibilityIdentifier = "SHP-09-store"
        chooseButton.accessibilityIdentifier = "SHP-09-choose-store"
        chooseButton.setContentHuggingPriority(.required, for: .horizontal)
        let storeLine = UIStackView([icon, storeName, chooseButton], axis: .horizontal, spacing: 12, alignment: .center)
        storeRow.addSubview(storeLine)
        storeLine.pin(to: storeRow, insets: NSDirectionalEdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
        UKShopStyle.round(storeRow, Radius.medium)
        storeRow.layer.borderWidth = 1
        UKShopStyle.onThemeChange(of: storeRow) { view in
            view.layer.borderColor = UKTheme.outlineVariant.resolvedColor(with: view.traitCollection).cgColor
        }

        let stack = UIStackView([title, group, storeRow], spacing: 12)
        let scroll = UIScrollView()
        scroll.alwaysBounceVertical = true
        scroll.addSubview(stack)
        stack.pin(to: scroll.contentLayoutGuide, insets: NSDirectionalEdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16))
        stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -32).isActive = true
        addSubview(scroll)
        scroll.pin(to: self)
        refresh()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func refresh() {
        refresh(animated: false)
    }

    private func refresh(animated: Bool) {
        for (choice, row) in radios {
            let price = choice == .standard ? shop.totals(option: .standard).delivery : choice.price
            row.price = price == 0 ? "Free" : formatPrice(price)
            row.isOn = choice == option
        }
        storeName.text = store?.name ?? "No store chosen yet"
        storeName.textColor = store == nil && showErrors ? UKTheme.error : UKTheme.onSurface
        chooseButton.title = store == nil ? "Choose" : "Change"
        let hidden = option != .pickUp
        guard storeRow.isHidden != hidden else { return }
        if animated, !UIAccessibility.isReduceMotionEnabled {
            UIView.animate(withDuration: 0.2) {
                self.storeRow.isHidden = hidden
                self.storeRow.alpha = hidden ? 0 : 1
                self.storeRow.superview?.layoutIfNeeded()
            }
        } else {
            storeRow.isHidden = hidden
            storeRow.alpha = hidden ? 0 : 1
        }
    }
}

/// A radio row: a circle, a title with a line below it, and a price at the end.
final class UKShopRadioRow: UKPressableControl {
    var isOn = false {
        didSet { update() }
    }

    var price = "" {
        didSet {
            priceLabel.text = price
            accessibilityValue = price
        }
    }

    private let circle = UIImageView()
    private let priceLabel = UKLabel(style: .titleSmall, lines: 1)

    init(title: String, detail: String, action: @escaping () -> Void) {
        super.init(frame: .zero)
        circle.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 22)
        circle.setContentHuggingPriority(.required, for: .horizontal)
        let text = UIStackView([
            UKLabel(title, style: .titleMedium),
            UKLabel(detail, style: .bodyMedium, color: UKTheme.onSurfaceVariant),
        ], spacing: 2)
        priceLabel.setContentHuggingPriority(.required, for: .horizontal)
        priceLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
        let row = UIStackView([circle, text, priceLabel], axis: .horizontal, spacing: 12, alignment: .center)
        row.isUserInteractionEnabled = false
        addSubview(row)
        row.pin(to: self, insets: NSDirectionalEdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
        UKShopStyle.round(self, Radius.medium)
        isAccessibilityElement = true
        accessibilityLabel = "\(title), \(detail)"
        addAction(UIAction { _ in action() }, for: .primaryActionTriggered)
        UKShopStyle.onThemeChange(of: self) { [weak self] _ in self?.update() }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func update() {
        circle.image = UIImage(systemName: isOn ? "largecircle.fill.circle" : "circle")
        circle.tintColor = isOn ? UKTheme.primary : UKTheme.outline
        layer.borderWidth = isOn ? 2 : 1
        layer.borderColor = (isOn ? UKTheme.primary : UKTheme.outlineVariant).resolvedColor(with: traitCollection).cgColor
        accessibilityTraits = isOn ? [.button, .selected] : .button
    }
}

// MARK: - Review

/// Step 4: everything once more, each part with a way back to its step.
final class UKShopReviewStep: UKShopCheckoutStep {
    private let shop: ShopState
    private let onEdit: (UKShopCheckoutController.Step) -> Void
    private let stack = UIStackView([], spacing: 12)
    private let totals = UKShopTotalsView(id: "SHP-09-totals")

    init(shop: ShopState, onEdit: @escaping (UKShopCheckoutController.Step) -> Void) {
        self.shop = shop
        self.onEdit = onEdit
        super.init(frame: .zero)
        accessibilityIdentifier = "SHP-09-review"
        let scroll = UIScrollView()
        scroll.alwaysBounceVertical = true
        scroll.addSubview(stack)
        stack.pin(to: scroll.contentLayoutGuide, insets: NSDirectionalEdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16))
        stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -32).isActive = true
        addSubview(scroll)
        scroll.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func update(address: AddressForm, delivery: DeliveryOption, store: Store?, card: CardForm, totals: Totals) {
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        stack.addArrangedSubview(UKLabel("Check your order", style: .titleLarge))

        // The address and the card are private: when the SDK exists, these two blocks are the
        // ones the app asks it to mask.
        let addressLines = UIStackView([UKLabel(address.fullName, style: .bodyLarge)] + address.lines.map { UKLabel($0, style: .bodyMedium) } + [UKLabel(address.phone, style: .bodyMedium)], spacing: 2)
        addressLines.accessibilityIdentifier = "SHP-09-review-address"
        stack.addArrangedSubview(section(delivery == .pickUp ? "Billing address" : "Ship to", edit: .address, content: addressLines))

        let deliveryLines = UIStackView([
            UKLabel(delivery.title, style: .bodyLarge),
            UKLabel(delivery == .pickUp ? (store?.name ?? "") : delivery.detail, style: .bodyMedium),
        ], spacing: 2)
        stack.addArrangedSubview(section("Delivery", edit: .delivery, content: deliveryLines))

        let cardLines = UIStackView([
            UKLabel("Card ending in \(card.last4)", style: .bodyLarge),
            UKLabel("Expires \(card.expiryText) · \(card.name)", style: .bodyMedium),
        ], spacing: 2)
        cardLines.accessibilityIdentifier = "SHP-09-review-card"
        stack.addArrangedSubview(section("Payment", edit: .payment, content: cardLines))

        let items = UIStackView(shop.bag.map { line in
            let text = UKLabel("\(line.quantity) × \(line.product.name), \(line.color), \(line.size)", style: .bodyMedium)
            let price = UKLabel(formatPrice(line.total), style: .bodyMedium, lines: 1)
            price.font = UKShopStyle.monospacedDigits(.bodyMedium)
            price.setContentHuggingPriority(.required, for: .horizontal)
            price.setContentCompressionResistancePriority(.required, for: .horizontal)
            return UIStackView([text, price], axis: .horizontal, spacing: 8, alignment: .top)
        }, spacing: 4)
        stack.addArrangedSubview(section("Items (\(shop.bagCount))", edit: nil, content: items))

        self.totals.show(totals, discountLabel: shop.promoCode?.code)
        stack.addArrangedSubview(UKPaddingView(self.totals, insets: NSDirectionalEdgeInsets(top: 4, leading: 0, bottom: 0, trailing: 0)))
    }

    private func section(_ title: String, edit: UKShopCheckoutController.Step?, content: UIView) -> UIView {
        let label = UKLabel(title, style: .labelLarge, color: UKTheme.onSurfaceVariant)
        let filler = UIView()
        filler.setContentHuggingPriority(.init(1), for: .horizontal)
        var headerViews: [UIView] = [label, filler]
        if let edit {
            let button = UKShopButton("Edit", kind: .text) { [weak self] in self?.onEdit(edit) }
            button.accessibilityLabel = "Edit \(title.lowercased())"
            headerViews.append(button)
        }
        let header = UIStackView(headerViews, axis: .horizontal, alignment: .center)
        header.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        let column = UIStackView([header, content], spacing: 0)
        let box = UKPaddingView(column, insets: NSDirectionalEdgeInsets(top: 4, leading: 16, bottom: 16, trailing: 8))
        UKShopStyle.round(box, Radius.medium)
        box.layer.borderWidth = 1
        UKShopStyle.onThemeChange(of: box) { view in
            view.layer.borderColor = UKTheme.outlineVariant.resolvedColor(with: view.traitCollection).cgColor
        }
        return box
    }
}
