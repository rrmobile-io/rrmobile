import UIKit

// Rows INP-01 to INP-11 of the Text input section: text fields in every border style, with
// formats, hidden text, decorations of the app's own, every keyboard, content types, values
// beside words such as "password", and focus and selection.

extension UKTextInputSectionController {
    // MARK: - INP-01

    /// The text field in each border style, with a placeholder, an attributed placeholder and a
    /// clear button, beside a label, in a table and disabled.
    func plainFieldsRow() -> UKElementRow {
        let row = UKElementRow(id: "INP-01", title: "TextField")
        row.caption("A placeholder")
        row.add(UKINPFields.make(placeholder: "Robin Ashby", id: "INP-01-prompt"), fullWidth: true)
        let styles: [(String, String, UITextField.BorderStyle)] = [
            ("borderStyle none", "No border", .none),
            ("borderStyle line", "Line border", .line),
            ("borderStyle bezel", "Bezel border", .bezel),
            ("borderStyle roundedRect", "Rounded border", .roundedRect),
        ]
        for (caption, text, style) in styles {
            row.caption(caption)
            row.add(UKINPFields.make(text, border: style, id: "INP-01-\(caption.split(separator: " ").last!)"), fullWidth: true)
        }
        row.caption("attributedPlaceholder")
        let attributed = UKINPFields.make(id: "INP-01-attributed-placeholder")
        attributed.attributedPlaceholder = NSAttributedString(string: "Search by colour, size or fabric", attributes: [
            .foregroundColor: UKTheme.accent,
            .font: UIFont.preferredFont(forTextStyle: .body).withTraits(.traitItalic),
        ])
        row.add(attributed, fullWidth: true)
        row.caption("clearButtonMode whileEditing, then always")
        for (text, mode, id) in [("Cleared while editing", UITextField.ViewMode.whileEditing, "while-editing"), ("Always a clear button", .always, "always")] {
            let field = UKINPFields.make(text, id: "INP-01-clear-\(id)")
            field.clearButtonMode = mode
            row.add(field, fullWidth: true)
        }
        row.caption("Beside a label")
        let city = UKINPFields.make("Brightwater", border: .none, id: "INP-01-city")
        city.textAlignment = .right
        row.add(UKINPLayout.labeled("City", city), fullWidth: true)
        row.caption("In a table")
        let email = UKINPFields.literal(UKINPFields.make("robin.ashby@example.com", placeholder: "Email", border: .none, id: "INP-01-email"))
        email.keyboardType = .emailAddress
        let phone = UKINPFields.make("+1 555 0142", placeholder: "Phone", border: .none, id: "INP-01-phone")
        phone.keyboardType = .phonePad
        let table = UKINPStaticTable([UKINPStaticTable.cell(holding: email), UKINPStaticTable.cell(holding: phone)])
        row.add(UKEmbedded(table), fullWidth: true)
        row.caption("Disabled")
        let disabled = UKINPFields.make("Cannot be changed", id: "INP-01-disabled")
        disabled.isEnabled = false
        row.add(disabled, fullWidth: true)
        return row
    }

    // MARK: - INP-03

    /// Fields that show a formatted value and keep the value itself. The text is read and
    /// written again only when editing ends, never while the user types.
    func formattedFieldsRow() -> UKElementRow {
        let row = UKElementRow(
            id: "INP-03",
            title: "TextField with a format",
            note: "The field shows formatted text and stores a number, a date or digits. The value is read again when the field is left or return is pressed."
        )
        row.add(UKINPFormattedSample(), fullWidth: true)
        return row
    }

    // MARK: - INP-04

    /// Fields that hide their text: empty, filled, with no placeholder, and focused by a button.
    func secureFieldsRow() -> UKElementRow {
        let row = UKElementRow(id: "INP-04", title: "SecureField")
        func secure(_ text: String, placeholder: String?, id: String? = nil) -> UITextField {
            let field = UKINPFields.make(text, placeholder: placeholder, id: id)
            field.isSecureTextEntry = true
            return field
        }
        row.caption("Empty, with a placeholder")
        row.add(secure("", placeholder: "Password", id: "INP-04-empty"), fullWidth: true)
        row.caption("Empty, with no placeholder")
        row.add(secure("", placeholder: nil, id: "INP-04-no-placeholder"), fullWidth: true)
        row.caption("Filled")
        row.add(secure("demo-passphrase", placeholder: "Password", id: "INP-04-filled"), fullWidth: true)
        row.caption("Focused, when the button is tapped")
        let focusable = secure("demo-passphrase", placeholder: "Password", id: "INP-04-focusable")
        row.add(focusable, fullWidth: true)
        let button = ukButton("Focus the field", id: "INP-04-focus") { [weak focusable] in
            guard let focusable else { return }
            if focusable.isFirstResponder {
                focusable.resignFirstResponder()
            } else {
                focusable.becomeFirstResponder()
            }
        }
        for (event, title) in [(UIControl.Event.editingDidBegin, "Take the focus away"), (.editingDidEnd, "Focus the field")] {
            focusable.addAction(UIAction { [weak button] _ in button?.configuration?.title = title }, for: event)
        }
        row.add(button)
        return row
    }

    // MARK: - INP-05

    /// Fields with no border inside a decoration the app draws: a frame that turns darker while
    /// the field has the focus, and a line under a field with views at its two ends.
    func decoratedFieldsRow() -> UKElementRow {
        let row = UKElementRow(id: "INP-05", title: "A field with its own decoration")
        row.caption("A field with no border in a frame the app draws")
        let field = UKINPFields.literal(UKINPFields.make(placeholder: "you@example.com", border: .none, id: "INP-05-framed"))
        field.keyboardType = .emailAddress
        row.add(UKINPFocusFrame(title: "Email", field: field), fullWidth: true)

        row.caption("leftView always, rightView while editing, and a line under the field")
        let search = UKINPFields.make(placeholder: "Search the shop", border: .none, id: "INP-05-search")
        let icon = UIImageView(image: UIImage(systemName: "magnifyingglass"))
        icon.tintColor = UKTheme.onSurfaceVariant
        icon.contentMode = .center
        icon.frame = CGRect(x: 0, y: 0, width: 32, height: 24)
        search.leftView = icon
        search.leftViewMode = .always
        let readout = UKReadout("scan: not tapped")
        let scans = UKINPCount()
        var scanConfiguration = UIButton.Configuration.plain()
        scanConfiguration.image = UIImage(systemName: "qrcode.viewfinder")
        scanConfiguration.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 8, bottom: 0, trailing: 0)
        let scan = UIButton(configuration: scanConfiguration, primaryAction: UIAction { [weak readout] _ in
            scans.value += 1
            readout?.text = "scan: tapped \(scans.value) times. Nothing is scanned."
        })
        scan.accessibilityLabel = "Scan a code"
        scan.accessibilityIdentifier = "INP-05-scan"
        search.rightView = scan
        search.rightViewMode = .whileEditing
        let line = UIView()
        line.backgroundColor = UKTheme.outline
        line.heightAnchor.constraint(equalToConstant: 1).isActive = true
        search.heightAnchor.constraint(greaterThanOrEqualToConstant: 40).isActive = true
        row.add(UIStackView([search, line], spacing: 0), fullWidth: true)
        row.add(readout)
        return row
    }

    // MARK: - INP-06

    /// Every keyboard type, every return key, every kind of capitals, and a field with no
    /// corrections. Return in the return-key fields moves to the next field.
    func keyboardsRow() -> UKElementRow {
        let row = UKElementRow(
            id: "INP-06",
            title: "Keyboard types and submit keys",
            note: "Each field's placeholder names its setting. A number pad has no return key: scroll the page to put it away."
        )
        row.add(UKINPKeyboardsSample(), fullWidth: true)
        return row
    }

    // MARK: - INP-07

    /// A text view that grows with its text from two lines to five, then scrolls, with a
    /// placeholder of the app's own and a count of the characters.
    func multiLineRow() -> UKElementRow {
        let row = UKElementRow(
            id: "INP-07",
            title: "Multi-line input",
            note: "The text view starts at two lines and grows to five as text is added. Past five lines it scrolls. Empty, it shows a placeholder the app draws."
        )
        row.add(UKINPGrowingTextView(), fullWidth: true)
        return row
    }

    // MARK: - INP-08

    /// A password field with an eye button that shows and hides the text, and a card number
    /// that is grouped beside the field, never in it.
    func shownPasswordRow() -> UKElementRow {
        let row = UKElementRow(
            id: "INP-08",
            title: "Shown and hidden password",
            note: "The card number is grouped beside the field, not in it: on iOS 26 a field whose text the app changes while the user types can lose the keys that follow."
        )
        row.caption("isSecureTextEntry flipped by a button in rightView")
        let password = UKINPFields.literal(UKINPFields.make("demo-passphrase", placeholder: "Password", border: .none, id: "INP-08-password"))
        password.isSecureTextEntry = true
        password.textContentType = .password
        var eyeConfiguration = UIButton.Configuration.plain()
        eyeConfiguration.image = UIImage(systemName: "eye")
        eyeConfiguration.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 8, bottom: 0, trailing: 0)
        let eye = UIButton(configuration: eyeConfiguration)
        eye.accessibilityIdentifier = "INP-08-eye"
        eye.accessibilityLabel = "Show the password"
        eye.addAction(UIAction { [weak password, weak eye] _ in
            guard let password, let eye else { return }
            password.isSecureTextEntry.toggle()
            let shown = !password.isSecureTextEntry
            eye.configuration?.image = UIImage(systemName: shown ? "eye.slash" : "eye")
            eye.accessibilityLabel = shown ? "Hide the password" : "Show the password"
        }, for: .primaryActionTriggered)
        password.rightView = eye
        password.rightViewMode = .always
        let frame = UIView()
        frame.addSubview(password)
        password.pin(to: frame, insets: NSDirectionalEdgeInsets(top: 10, leading: 12, bottom: 10, trailing: 12))
        UKINPOutline.apply(to: frame)
        row.add(frame, fullWidth: true)

        row.caption("A card number, grouped beside the field while it is typed")
        let card = UKINPFields.make(placeholder: "4242424242424242", id: "INP-08-card")
        card.keyboardType = .numberPad
        card.textContentType = .creditCardNumber
        card.font = UIFontMetrics(forTextStyle: .body).scaledFont(for: .monospacedDigitSystemFont(ofSize: 17, weight: .regular))
        row.add(card, fullWidth: true)
        let grouped = UILabel()
        grouped.font = UIFontMetrics(forTextStyle: .title3).scaledFont(for: .monospacedSystemFont(ofSize: 20, weight: .regular))
        grouped.adjustsFontForContentSizeCategory = true
        grouped.accessibilityIdentifier = "INP-08-card-grouped"
        Self.showGrouped("", in: grouped)
        card.addAction(UIAction { [weak grouped] action in
            guard let grouped, let field = action.sender as? UITextField else { return }
            Self.showGrouped(field.text ?? "", in: grouped)
        }, for: .editingChanged)
        row.add(grouped)
        return row
    }

    /// The typed digits in groups of four, "4242 4242 42", or four groups of dots when none.
    private static func showGrouped(_ text: String, in label: UILabel) {
        let digits = Array(text.filter(\.isNumber).prefix(16))
        let groups = stride(from: 0, to: digits.count, by: 4).map { String(digits[$0..<min($0 + 4, digits.count)]) }
        label.text = groups.isEmpty ? "•••• •••• •••• ••••" : groups.joined(separator: " ")
        label.textColor = groups.isEmpty ? UKTheme.onSurfaceVariant : UKTheme.onSurface
    }

    // MARK: - INP-09

    /// Fields that tell the system what they hold, so it can offer a saved password, a strong
    /// new one, or a code from a message.
    func contentTypesRow() -> UKElementRow {
        let row = UKElementRow(
            id: "INP-09",
            title: "textContentType",
            note: "The content type tells the system what a field holds. iOS may offer a saved password, a strong new one or a code from a message; those offers are the system's own."
        )
        let types: [(String, UITextContentType, Bool)] = [
            ("username", .username, false),
            ("password", .password, true),
            ("newPassword", .newPassword, true),
            ("oneTimeCode", .oneTimeCode, false),
            ("creditCardNumber", .creditCardNumber, false),
            ("fullStreetAddress", .fullStreetAddress, false),
            ("postalCode", .postalCode, false),
            ("emailAddress", .emailAddress, false),
            ("telephoneNumber", .telephoneNumber, false),
        ]
        for (name, type, secure) in types {
            let field = UKINPFields.literal(UKINPFields.make(placeholder: name, id: "INP-09-\(name)"))
            field.textContentType = type
            field.isSecureTextEntry = secure
            row.add(UKINPLayout.labeled(name, field, labelWidth: 130, style: .footnote), fullWidth: true)
        }
        return row
    }

    // MARK: - INP-10

    /// Text beside words such as "password", "card number", "CVV" and "SSN" that is not in a
    /// secure field: labels, a sentence, and plain fields named by the same words in different
    /// places. Every value is made up.
    func keywordCasesRow() -> UKElementRow {
        let row = UKElementRow(
            id: "INP-10",
            title: "Keyword masking cases",
            note: "Text that is not a secure field but sits beside a word such as \"password\". Every value is made up: the card is a published test number and no real SSN starts with 000."
        )
        let values = [("Password", "demo-passphrase"), ("Card number", "4242 4242 4242 4242"), ("CVV", "123"), ("SSN", "000-12-3456")]
        row.caption("Plain labels with a value")
        for (name, value) in values {
            let valueLabel = UILabel()
            valueLabel.text = value
            valueLabel.font = .preferredFont(forTextStyle: .body)
            valueLabel.adjustsFontForContentSizeCategory = true
            valueLabel.textColor = UKTheme.onSurfaceVariant
            valueLabel.textAlignment = .right
            valueLabel.numberOfLines = 0
            row.add(UKINPLayout.labeled(name, valueLabel), fullWidth: true)
        }
        row.caption("One sentence that holds the values")
        let sentence = UKLabel("Your password is demo-passphrase and the CVV of your card number 4242 4242 4242 4242 is 123.", style: .bodyLarge)
        row.add(sentence, fullWidth: true)
        row.caption("Plain fields named by the same words")
        for (name, value) in values {
            let field = UKINPFields.literal(UKINPFields.make(value, placeholder: name))
            field.widthAnchor.constraint(lessThanOrEqualToConstant: 210).isActive = true
            row.add(UKINPLayout.labeled(name, field), fullWidth: true)
        }
        row.caption("The word in one place only: the placeholder, the identifier, the accessibility label")
        row.add(UKINPFields.literal(UKINPFields.make(placeholder: "Password")), fullWidth: true)
        row.add(UKINPFields.literal(UKINPFields.make("demo-passphrase", placeholder: "Secret", id: "INP-10-password")), fullWidth: true)
        let labelled = UKINPFields.literal(UKINPFields.make("123", placeholder: "Three digits"))
        labelled.accessibilityLabel = "CVV"
        row.add(labelled, fullWidth: true)
        return row
    }

    // MARK: - INP-11

    /// Focus moved by buttons, a selection set by a button and reported as it changes, and a
    /// cursor in the accent color.
    func focusRow() -> UKElementRow {
        let row = UKElementRow(
            id: "INP-11",
            title: "Focus, cursor and selection",
            note: "Press and hold a word for the edit menu. The menu and the selection handles are the system's and sit in their own window."
        )
        row.add(UKINPFocusSample(), fullWidth: true)
        return row
    }
}

/// INP-05: the frame the app draws around a field with no border. Its outline turns darker and
/// thicker while the field has the focus.
private final class UKINPFocusFrame: UIView {
    private var hasFocus = false {
        didSet { restyle() }
    }

    init(title: String, field: UITextField) {
        super.init(frame: .zero)
        let label = UKLabel(title, style: .labelSmall, color: UKTheme.onSurfaceVariant)
        let column = UIStackView([label, field], spacing: 2)
        addSubview(column)
        column.pin(to: self, insets: NSDirectionalEdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))
        layer.cornerRadius = Radius.medium
        layer.cornerCurve = .continuous
        field.addAction(UIAction { [weak self] _ in self?.hasFocus = true }, for: .editingDidBegin)
        field.addAction(UIAction { [weak self] _ in self?.hasFocus = false }, for: .editingDidEnd)
        restyle()
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: UKINPFocusFrame, _: UITraitCollection) in
            view.restyle()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func restyle() {
        layer.borderWidth = hasFocus ? 2 : 1
        layer.borderColor = (hasFocus ? UKTheme.primary : UKTheme.outline).resolvedColor(with: traitCollection).cgColor
    }
}

private extension UIFont {
    func withTraits(_ traits: UIFontDescriptor.SymbolicTraits) -> UIFont {
        fontDescriptor.withSymbolicTraits(traits).map { UIFont(descriptor: $0, size: 0) } ?? self
    }
}

/// INP-03: a quantity, a price, a date and a phone number. Each field's text is read when
/// editing ends: a value that reads is stored and written back in its format; one that does
/// not leaves the field as it was typed, and the line under it says what to use.
private final class UKINPFormattedSample: UIView {
    private var quantity = 12_500
    private var price = 129.5
    private var date = Date(timeIntervalSince1970: 1_797_000_000)
    private var phone = "4155550142"

    private let dateStyle = Date.FormatStyle.dateTime.day().month().year()

    init() {
        super.init(frame: .zero)
        let column = UIStackView([], spacing: 4, alignment: .fill)
        addSubview(column)
        column.pin(to: self)

        let quantityReadout = UKReadout()
        let quantityField = field(quantity.formatted(.number), placeholder: "Quantity", id: "INP-03-quantity", keyboard: .numbersAndPunctuation, readout: quantityReadout) { sample, text in
            guard let value = try? Int(text, format: .number) else { return nil }
            sample.quantity = value
            return value.formatted(.number)
        } report: { sample in
            "stored: \(sample.quantity)"
        }
        column.addArrangedSubview(UKCaption("A number"))
        column.addArrangedSubview(quantityField)
        column.addArrangedSubview(quantityReadout)

        let priceReadout = UKReadout()
        let priceField = field(price.formatted(.currency(code: "USD")), placeholder: "Price", id: "INP-03-price", keyboard: .numbersAndPunctuation, readout: priceReadout) { sample, text in
            guard let value = (try? Double(text, format: .currency(code: "USD"))) ?? (try? Double(text, format: .number)) else { return nil }
            sample.price = value
            return value.formatted(.currency(code: "USD"))
        } report: { sample in
            "stored: \(sample.price)"
        }
        column.addArrangedSubview(UKCaption("A currency"))
        column.addArrangedSubview(priceField)
        column.addArrangedSubview(priceReadout)

        let dateReadout = UKReadout()
        let dateField = field(date.formatted(dateStyle), placeholder: "Date", id: "INP-03-date", keyboard: .default, readout: dateReadout) { sample, text in
            guard let value = try? sample.dateStyle.parseStrategy.parse(text) else { return nil }
            sample.date = value
            return value.formatted(sample.dateStyle)
        } report: { sample in
            "stored: \(Int(sample.date.timeIntervalSince1970)) seconds since 1970"
        }
        column.addArrangedSubview(UKCaption("A date"))
        column.addArrangedSubview(dateField)
        column.addArrangedSubview(dateReadout)

        let phoneReadout = UKReadout()
        let phoneField = field(Self.formatPhone(phone) ?? phone, placeholder: "Phone", id: "INP-03-phone", keyboard: .phonePad, readout: phoneReadout) { sample, text in
            let digits = text.filter(\.isNumber)
            guard let formatted = Self.formatPhone(digits) else { return nil }
            sample.phone = digits.count == 11 ? String(digits.dropFirst()) : digits
            return formatted
        } report: { sample in
            "stored: \(sample.phone)"
        }
        phoneField.textContentType = .telephoneNumber
        column.addArrangedSubview(UKCaption("A phone number, with a phone pad: scroll the page to end editing"))
        column.addArrangedSubview(phoneField)
        column.addArrangedSubview(phoneReadout)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    /// A field whose text `read` turns into a value when editing ends. `read` stores the value
    /// and returns the text to show, or nil when the text is not a value.
    private func field(
        _ text: String,
        placeholder: String,
        id: String,
        keyboard: UIKeyboardType,
        readout: UKReadout,
        read: @escaping (UKINPFormattedSample, String) -> String?,
        report: @escaping (UKINPFormattedSample) -> String
    ) -> UITextField {
        let field = UKINPFields.make(text, placeholder: placeholder, id: id)
        field.keyboardType = keyboard
        readout.text = report(self)
        field.addAction(UIAction { [weak self, weak readout] action in
            guard let self, let field = action.sender as? UITextField else { return }
            if let formatted = read(self, field.text ?? "") {
                field.text = formatted
                readout?.text = report(self)
            } else {
                readout?.text = "\(report(self)). \"\(field.text ?? "")\" is not a \(placeholder.lowercased()) and was not read."
            }
        }, for: .editingDidEnd)
        return field
    }

    /// "(415) 555-0142" from ten digits, or from eleven that start with 1. Nil otherwise.
    private static func formatPhone(_ digits: String) -> String? {
        var digits = Array(digits)
        if digits.count == 11, digits.first == "1" { digits.removeFirst() }
        guard digits.count == 10 else { return nil }
        return "(\(String(digits[0..<3]))) \(String(digits[3..<6]))-\(String(digits[6..<10]))"
    }
}

/// INP-06: a field for each keyboard type, each return key and each kind of capitals.
private final class UKINPKeyboardsSample: UIView, UITextFieldDelegate {
    private var returnFields: [UITextField] = []
    private let submitted = UKReadout("return pressed in: nothing yet")

    init() {
        super.init(frame: .zero)
        let keyboards: [(String, UIKeyboardType)] = [
            ("default", .default), ("asciiCapable", .asciiCapable),
            ("numbersAndPunctuation", .numbersAndPunctuation), ("URL", .URL),
            ("numberPad", .numberPad), ("phonePad", .phonePad),
            ("namePhonePad", .namePhonePad), ("emailAddress", .emailAddress),
            ("decimalPad", .decimalPad), ("twitter", .twitter),
            ("webSearch", .webSearch), ("asciiCapableNumberPad", .asciiCapableNumberPad),
        ]
        let returnKeys: [(String, UIReturnKeyType)] = [
            ("default", .default), ("go", .go), ("google", .google), ("join", .join),
            ("next", .next), ("route", .route), ("search", .search), ("send", .send),
            ("yahoo", .yahoo), ("done", .done), ("emergencyCall", .emergencyCall), ("continue", .continue),
        ]
        let capitals: [(String, UITextAutocapitalizationType)] = [
            ("none", .none), ("words", .words), ("sentences", .sentences), ("allCharacters", .allCharacters),
        ]

        let keyboardFields = keyboards.map { name, type in
            let input = UKINPFields.literal(field(name, id: "keyboard-\(name)"))
            input.keyboardType = type
            return input
        }
        returnFields = returnKeys.map { name, type in
            let input = field(name, id: "submit-\(name)")
            input.returnKeyType = type
            input.delegate = self
            return input
        }
        let capitalFields = capitals.map { name, type in
            let input = field(name, id: "capitals-\(name)")
            input.autocapitalizationType = type
            return input
        }
        let noCorrection = field("no corrections", id: "no-autocorrection")
        noCorrection.autocorrectionType = .no
        noCorrection.spellCheckingType = .no

        let column = UIStackView([
            UKCaption("keyboardType"), UKINPLayout.twoColumns(keyboardFields),
            UKCaption("returnKeyType: return moves to the next field"), UKINPLayout.twoColumns(returnFields), submitted,
            UKCaption("autocapitalizationType"), UKINPLayout.twoColumns(capitalFields),
            UKCaption("autocorrectionType no"), noCorrection,
        ], spacing: 4)
        addSubview(column)
        column.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func field(_ name: String, id: String) -> UITextField {
        UKINPFields.make(placeholder: name, style: .footnote, id: "INP-06-\(id)")
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        guard let index = returnFields.firstIndex(of: textField) else { return true }
        submitted.text = "return pressed in: \(textField.placeholder ?? "")"
        if index + 1 < returnFields.count {
            returnFields[index + 1].becomeFirstResponder()
        } else {
            textField.resignFirstResponder()
        }
        return false
    }
}

/// INP-07: a text view that grows with its text from two lines to five, then scrolls inside.
private final class UKINPGrowingTextView: UIView, UITextViewDelegate {
    private let textView = UITextView()
    private let placeholder = UILabel()
    private let counter = UILabel()
    private var height: NSLayoutConstraint!
    private let limit = 200

    init() {
        super.init(frame: .zero)
        textView.font = .preferredFont(forTextStyle: .body)
        textView.adjustsFontForContentSizeCategory = true
        textView.text = "Leave the parcel with the neighbour at number 29 if nobody answers."
        // The text view always scrolls, inside a height this view sets: a text view that turns
        // scrolling on and off as it grows can keep showing only the lines it had laid out.
        textView.isScrollEnabled = true
        textView.alwaysBounceVertical = false
        textView.backgroundColor = UKTheme.surfaceContainerLowest
        textView.textContainerInset = UIEdgeInsets(top: 8, left: 6, bottom: 8, right: 6)
        textView.delegate = self
        textView.accessibilityIdentifier = "INP-07-field"
        UKINPOutline.apply(to: textView, color: UKTheme.outlineVariant)

        placeholder.text = "Delivery note"
        placeholder.font = .preferredFont(forTextStyle: .body)
        placeholder.adjustsFontForContentSizeCategory = true
        placeholder.textColor = .placeholderText
        placeholder.isAccessibilityElement = false
        textView.addSubview(placeholder)
        placeholder.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            placeholder.topAnchor.constraint(equalTo: textView.topAnchor, constant: 8),
            placeholder.leadingAnchor.constraint(equalTo: textView.frameLayoutGuide.leadingAnchor, constant: 6 + textView.textContainer.lineFragmentPadding),
        ])

        counter.font = UIFontMetrics(forTextStyle: .footnote).scaledFont(for: .monospacedDigitSystemFont(ofSize: 13, weight: .regular))
        counter.adjustsFontForContentSizeCategory = true
        counter.accessibilityIdentifier = "INP-07-count"

        let column = UIStackView([textView, UIStackView([counter], alignment: .trailing)], spacing: 4)
        addSubview(column)
        column.pin(to: self)
        height = textView.heightAnchor.constraint(equalToConstant: 60)
        height.isActive = true
        update()
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (view: UKINPGrowingTextView, _: UITraitCollection) in
            view.setNeedsLayout()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private var lastWidth: CGFloat = 0

    override func layoutSubviews() {
        super.layoutSubviews()
        if textView.bounds.width != lastWidth {
            lastWidth = textView.bounds.width
            updateHeight()
        }
    }

    func textViewDidChange(_ textView: UITextView) {
        update()
    }

    private func update() {
        placeholder.isHidden = !textView.text.isEmpty
        counter.text = "\(textView.text.count) / \(limit)"
        counter.textColor = textView.text.count > limit ? UKTheme.error : UKTheme.onSurfaceVariant
        updateHeight()
    }

    /// Two lines at least, five at most; past five the text scrolls inside the view.
    private func updateHeight() {
        guard textView.bounds.width > 0, let font = textView.font else { return }
        let insets = textView.textContainerInset.top + textView.textContainerInset.bottom
        let needed = textView.sizeThatFits(CGSize(width: textView.bounds.width, height: .greatestFiniteMagnitude)).height
        let lowest = ceil(font.lineHeight * 2 + insets)
        let highest = ceil(font.lineHeight * 5 + insets)
        let new = min(max(needed, lowest), highest)
        if abs(height.constant - new) > 0.5 { height.constant = new }
        // While all the text fits, nothing is scrolled out of sight.
        if needed <= highest, textView.contentOffset != .zero { textView.contentOffset = .zero }
    }
}

/// INP-11: two fields whose focus buttons move, a field whose selection a button sets and a
/// line reports, and a field and a text view whose cursor takes the accent color.
private final class UKINPFocusSample: UIView, UITextFieldDelegate {
    private let first = UKINPFields.make("First field", placeholder: "First", id: "INP-11-first")
    private let second = UKINPFields.make("Second field", placeholder: "Second", id: "INP-11-second")
    private let focusReadout = UKReadout()
    private let selection = UKINPFields.make("Select a part of this sentence.", placeholder: "Selection", id: "INP-11-selection")
    private let selectionReadout = UKReadout()

    init() {
        super.init(frame: .zero)
        for field in [first, second] {
            for event in [UIControl.Event.editingDidBegin, .editingDidEnd] {
                field.addAction(UIAction { [weak self] _ in self?.reportFocus() }, for: event)
            }
        }
        let buttons = UIStackView([
            ukButton("First", id: "INP-11-focus-first") { [weak self] in self?.first.becomeFirstResponder() },
            ukButton("Second", id: "INP-11-focus-second") { [weak self] in self?.second.becomeFirstResponder() },
            ukButton("None", id: "INP-11-focus-none") { [weak self] in self?.endEditing(true) },
        ], axis: .horizontal, spacing: 8)

        selection.delegate = self
        selection.addAction(UIAction { [weak self] _ in self?.reportSelection() }, for: .editingDidEnd)
        let selectWord = ukButton("Select the first word", id: "INP-11-select-word") { [weak self] in
            guard let self else { return }
            selection.becomeFirstResponder()
            let text = selection.text ?? ""
            let length = text.firstIndex(of: " ").map { text.distance(from: text.startIndex, to: $0) } ?? text.count
            if let end = selection.position(from: selection.beginningOfDocument, offset: length) {
                selection.selectedTextRange = selection.textRange(from: selection.beginningOfDocument, to: end)
            }
        }

        let tinted = UKINPFields.make("The cursor and the selection in the accent color", id: "INP-11-tinted")
        tinted.tintColor = UKTheme.accent
        let tintedView = UITextView()
        tintedView.font = .preferredFont(forTextStyle: .body)
        tintedView.adjustsFontForContentSizeCategory = true
        tintedView.text = "A text view with the same tint: its cursor, its selection and its handles."
        tintedView.isScrollEnabled = false
        tintedView.tintColor = UKTheme.accent
        tintedView.backgroundColor = UKTheme.surfaceContainerLowest
        tintedView.accessibilityIdentifier = "INP-11-tinted-view"
        UKINPOutline.apply(to: tintedView, color: UKTheme.outlineVariant)

        let column = UIStackView([
            UKCaption("becomeFirstResponder from a button"), first, second, UIStackView([buttons], alignment: .leading), focusReadout,
            UKCaption("selectedTextRange, set from a button and reported as it changes"), selection, UIStackView([selectWord], alignment: .leading), selectionReadout,
            UKCaption("tintColor: the cursor's color"), tinted, tintedView,
        ], spacing: 4)
        addSubview(column)
        column.pin(to: self)
        reportFocus()
        reportSelection()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func reportFocus() {
        focusReadout.text = "focused: \(first.isFirstResponder ? "first" : second.isFirstResponder ? "second" : "none")"
    }

    func textFieldDidChangeSelection(_ textField: UITextField) {
        reportSelection()
    }

    private func reportSelection() {
        guard selection.isFirstResponder, let range = selection.selectedTextRange else {
            selectionReadout.text = "selection: none, the field is not focused"
            return
        }
        let start = selection.offset(from: selection.beginningOfDocument, to: range.start)
        let length = selection.offset(from: range.start, to: range.end)
        selectionReadout.text = length == 0 ? "selection: cursor at \(start)" : "selection: \(length) characters from \(start)"
    }
}
