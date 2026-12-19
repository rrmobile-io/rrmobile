import UIKit

/// Step 3: the card. A demo: no card is charged and nothing is sent. The button fills in a test
/// card number that payment providers publish for testing.
///
/// The fields keep the text as it is typed (`CardForm` checks it when the user goes on). The
/// picture of the card above them shows the number in groups of four instead.
final class UKShopPaymentStep: UKShopCheckoutStep, UITextFieldDelegate {
    private(set) var card = CardForm()

    private let numberField = UITextField()
    private let expiryField = UITextField()
    private let cvvField = UITextField()
    private let nameField = UITextField()
    private lazy var numberBox = UKShopField(label: "Card number", content: numberField, trailing: cardIcon)
    private lazy var expiryBox = UKShopField(label: "Expiry (MM/YY)", content: expiryField)
    private lazy var cvvBox = UKShopField(label: "CVV", content: cvvField)
    private lazy var nameBox = UKShopField(label: "Name on card", content: nameField)
    private let cardIcon = UIImageView(image: UIImage(systemName: "creditcard"))
    private let saveSwitch = UISwitch()
    private let preview = UKShopCardPreview()
    private let scroll = UIScrollView()

    init() {
        super.init(frame: .zero)
        accessibilityIdentifier = "SHP-09-payment"
        cardIcon.tintColor = UKTheme.onSurfaceVariant
        cardIcon.setContentHuggingPriority(.required, for: .horizontal)

        var test = UIButton.Configuration.bordered()
        test.title = "Use the test card"
        test.baseForegroundColor = UKTheme.primary
        test.baseBackgroundColor = UKTheme.surfaceContainerHigh
        let testButton = UIButton(configuration: test, primaryAction: UIAction { [weak self] _ in self?.fillTestCard() })
        testButton.accessibilityIdentifier = "SHP-09-test-card"
        let testRow = UIStackView([UIView(), testButton], axis: .horizontal)
        testButton.setContentHuggingPriority(.required, for: .horizontal)

        setUp(numberField, id: "SHP-09-card-number", keyboard: .numberPad) { $0.number = $1 }
        numberField.textContentType = .creditCardNumber
        numberField.font = UKShopStyle.monospacedDigits(.bodyLarge)
        setUp(expiryField, id: "SHP-09-card-expiry", keyboard: .numberPad) { $0.expiry = $1 }
        expiryField.font = UKShopStyle.monospacedDigits(.bodyLarge)
        setUp(cvvField, id: "SHP-09-card-cvv", keyboard: .numberPad) { $0.cvv = $1 }
        cvvField.isSecureTextEntry = true
        setUp(nameField, id: "SHP-09-card-name", keyboard: .default) { $0.name = $1 }
        nameField.textContentType = .name
        nameField.autocapitalizationType = .words
        nameField.returnKeyType = .done
        nameField.delegate = self
        let expiryCvv = UIStackView([expiryBox, cvvBox], axis: .horizontal, spacing: 12, alignment: .top, distribution: .fillEqually)

        saveSwitch.onTintColor = UKTheme.accent
        saveSwitch.accessibilityLabel = "Save this card for next time"
        saveSwitch.accessibilityIdentifier = "SHP-09-card-save"
        saveSwitch.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.card.save = self.saveSwitch.isOn
        }, for: .valueChanged)
        let saveText = UKLabel("Save this card for next time", style: .bodyLarge)
        saveText.isAccessibilityElement = false
        let saveRow = UKPaddingView(UIStackView([saveText, saveSwitch], axis: .horizontal, spacing: 12, alignment: .center), insets: NSDirectionalEdgeInsets(top: 4, leading: 0, bottom: 0, trailing: 0))

        let lock = UIImageView(image: UIImage(systemName: "lock"))
        lock.tintColor = UKTheme.onSurfaceVariant
        lock.preferredSymbolConfiguration = UIImage.SymbolConfiguration(font: AppTextStyle.bodySmall.uiFont)
        lock.setContentHuggingPriority(.required, for: .horizontal)
        let note = UIStackView([lock, UKLabel("Demo only: no card is charged and nothing is sent.", style: .bodySmall, color: UKTheme.onSurfaceVariant)], axis: .horizontal, spacing: 8, alignment: .center)

        let stack = UIStackView([preview, testRow, numberBox, expiryCvv, nameBox, saveRow, note], spacing: 12)
        scroll.alwaysBounceVertical = true
        scroll.keyboardDismissMode = .interactive
        scroll.addSubview(stack)
        stack.pin(to: scroll.contentLayoutGuide, insets: NSDirectionalEdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16))
        stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -32).isActive = true
        addSubview(scroll)
        scroll.pin(to: self)
        refresh()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func setUp(_ field: UITextField, id: String, keyboard: UIKeyboardType, set: @escaping (inout CardForm, String) -> Void) {
        field.keyboardType = keyboard
        field.autocorrectionType = .no
        field.spellCheckingType = .no
        field.accessibilityIdentifier = id
        field.addAction(UIAction { [weak self, weak field] _ in
            guard let self, let field else { return }
            set(&self.card, field.text ?? "")
            self.refresh()
        }, for: .editingChanged)
        field.addAction(UIAction { [weak self, weak field] _ in
            guard let self, let field else { return }
            Task {
                let rect = field.convert(field.bounds, to: self.scroll).insetBy(dx: 0, dy: -60)
                self.scroll.scrollRectToVisible(rect, animated: true)
            }
        }, for: .editingDidBegin)
    }

    private func fillTestCard() {
        card.number = ShopAccount.testCardNumber
        card.expiry = ShopAccount.testCardExpiry
        card.cvv = ShopAccount.testCardCVV
        card.name = ShopAccount.customer.fullName
        numberField.text = card.number
        expiryField.text = card.expiry
        cvvField.text = card.cvv
        nameField.text = card.name
        endEditing(true)
        refresh()
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return false
    }

    override func refresh() {
        preview.show(card)
        numberBox.error = showErrors ? card.numberProblem : nil
        expiryBox.error = showErrors ? card.expiryProblem : nil
        cvvBox.error = showErrors ? card.cvvProblem : nil
        nameBox.error = showErrors ? card.nameProblem : nil
    }
}

/// A picture of the card that fills in as the fields are typed. Text, not an input. A card reads
/// left to right in every language, so it is laid out left to right.
private final class UKShopCardPreview: UIView {
    private let gradient = CAGradientLayer()
    private let number = UILabel()
    private let holder = UKLabel(style: .bodyMedium, color: .white, lines: 1)
    private let expiry = UKLabel(style: .bodyMedium, color: .white, lines: 1)

    init() {
        super.init(frame: .zero)
        semanticContentAttribute = .forceLeftToRight
        gradient.colors = [UIColor(hex: 0x26323F).cgColor, UIColor(hex: 0x4A5F73).cgColor, UIColor(hex: 0x7D6A55).cgColor]
        gradient.startPoint = CGPoint(x: 0, y: 0)
        gradient.endPoint = CGPoint(x: 1, y: 1)
        layer.addSublayer(gradient)
        UKShopStyle.round(self, Radius.large)
        clipsToBounds = true

        let title = UKLabel("Shop card", style: .titleMedium, color: .white, lines: 1)
        let icon = UIImageView(image: UIImage(systemName: "creditcard"))
        icon.tintColor = .white
        let top = UIStackView([title, UIView(), icon], axis: .horizontal, alignment: .center)

        number.font = UIFontMetrics(forTextStyle: .title3).scaledFont(for: .monospacedSystemFont(ofSize: 20, weight: .semibold))
        number.adjustsFontForContentSizeCategory = true
        number.textColor = .white
        number.adjustsFontSizeToFitWidth = true
        number.minimumScaleFactor = 0.6
        number.accessibilityIdentifier = "SHP-09-card-preview-number"
        expiry.font = UKShopStyle.monospacedDigits(.bodyMedium)

        let numberColumn = UIStackView([caption("Card number"), number], spacing: 0)
        let holderColumn = UIStackView([caption("Cardholder"), holder], spacing: 0)
        let expiryColumn = UIStackView([caption("Expires"), expiry], spacing: 0)
        let bottom = UIStackView([holderColumn, UIView(), expiryColumn], axis: .horizontal, spacing: 8, alignment: .top)
        holderColumn.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let filler = UIView()
        let stack = UIStackView([top, filler, numberColumn, bottom], spacing: 0)
        stack.setCustomSpacing(12, after: numberColumn)
        filler.heightAnchor.constraint(greaterThanOrEqualToConstant: 12).isActive = true
        for view in [stack, top, bottom, numberColumn, holderColumn, expiryColumn] {
            view.semanticContentAttribute = .forceLeftToRight
        }
        addSubview(stack)
        stack.pin(to: self, insets: NSDirectionalEdgeInsets(top: 20, leading: 20, bottom: 20, trailing: 20))
        heightAnchor.constraint(greaterThanOrEqualTo: widthAnchor, multiplier: 1 / 1.586).isActive = true

        isAccessibilityElement = true
        accessibilityIdentifier = "SHP-09-card-preview"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func caption(_ text: String) -> UILabel {
        let label = UKLabel(text, style: .labelSmall, color: UIColor.white.withAlphaComponent(0.7), lines: 1)
        label.semanticContentAttribute = .forceLeftToRight
        return label
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradient.frame = bounds
    }

    func show(_ card: CardForm) {
        number.text = card.previewNumber
        holder.text = card.name.trimmingCharacters(in: .whitespaces).isEmpty ? "YOUR NAME" : card.name.uppercased()
        expiry.text = card.expiry.isEmpty ? "MM/YY" : card.expiryText
        accessibilityLabel = "Shop card, card number \(card.previewNumber), cardholder \(holder.text ?? ""), expires \(expiry.text ?? "")"
    }
}
