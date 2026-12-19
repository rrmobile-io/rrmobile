import UIKit

// Rows INP-51 to INP-53 and INP-U01 to INP-U04 of the Text input section: text views that are
// edited, the bar above the keyboard, the system's text services, the search bar on its own,
// views in place of the keyboard, the paste control and a view that takes typing by itself.

extension UKTextInputSectionController {
    // MARK: - INP-51

    /// Editable text views of a fixed height that scroll: plain text with the find bar, and
    /// rich text whose selection two buttons style.
    func textEditorRow() -> UKElementRow {
        let row = UKElementRow(id: "INP-51", title: "TextEditor")
        row.caption("A plain text view, with its find interaction")
        let plain = UKINPEditors.textView(id: "INP-51-plain")
        plain.text = "Hand wash cold with like colours. Do not tumble dry. Dry flat in the shade and iron on the reverse while the cloth is still damp."
        plain.isFindInteractionEnabled = true
        row.add(plain, fullWidth: true)
        row.add(ukButton("Find in the text", id: "INP-51-find") { [weak plain] in
            plain?.findInteraction?.presentFindNavigator(showingReplace: false)
        })
        row.caption("Rich text: an attributed string and its selection")
        row.add(UKINPRichEditor(), fullWidth: true)
        return row
    }

    // MARK: - INP-52

    /// A toolbar above the keyboard, as the fields' input accessory view: previous, next, clear
    /// and done.
    func keyboardToolbarRow() -> UKElementRow {
        let row = UKElementRow(
            id: "INP-52",
            title: "The keyboard's toolbar",
            note: "The buttons are the app's, drawn in the keyboard's window. The page also puts the keyboard away when it is dragged down."
        )
        row.add(UKINPToolbarSample(), fullWidth: true)
        return row
    }

    // MARK: - INP-53

    /// The system's services on text: find, the style buttons of the edit menu, Writing Tools,
    /// and the formatting panel.
    func textServicesRow() -> UKElementRow {
        let row = UKElementRow(
            id: "INP-53",
            title: "System text services",
            note: "Select a word in each text view to see what its edit menu offers. Writing Tools need Apple Intelligence; where it is off, none are offered."
        )
        row.caption("isFindInteractionEnabled: the edit menu offers Find Selection")
        let find = UKINPEditors.textView(id: "INP-53-find", height: 64)
        find.text = "Select a word: Find Selection looks for it in this text."
        find.isFindInteractionEnabled = true
        row.add(find, fullWidth: true)
        row.caption("allowsEditingTextAttributes: the edit menu offers bold, italic and underline")
        let attributes = UKINPEditors.textView(id: "INP-53-attributes", height: 64)
        attributes.allowsEditingTextAttributes = true
        attributes.attributedText = NSAttributedString(string: "Select a word, then choose a style in the edit menu.", attributes: [
            .font: UIFont.preferredFont(forTextStyle: .body), .foregroundColor: UIColor.label,
        ])
        row.add(attributes, fullWidth: true)
        row.caption("writingToolsBehavior: complete, limited, none")
        if #available(iOS 18, *) {
            let behaviors: [(String, UIWritingToolsBehavior)] = [("complete", .complete), ("limited", .limited), ("none", .none)]
            for (name, behavior) in behaviors {
                let view = UKINPEditors.textView(id: "INP-53-writing-\(name)", height: 64)
                view.text = "Writing Tools: \(name). Select this text to see what is offered."
                view.writingToolsBehavior = behavior
                row.add(view, fullWidth: true)
            }
        } else {
            row.add(UKNeedsNewerSystem(version: "18"), fullWidth: true)
        }
        row.caption("UITextFormattingViewController: the formatting panel, opened by a button")
        if #available(iOS 18, *) {
            row.add(UKINPFormattingSample(), fullWidth: true)
        } else {
            row.add(UKNeedsNewerSystem(version: "18"), fullWidth: true)
        }
        return row
    }

    // MARK: - INP-U01

    /// The search bar outside any search controller, in both styles, with a scope bar and its
    /// extra buttons, and the search text field with tokens on its own.
    func searchBarRow() -> UKElementRow {
        let row = UKElementRow(id: "INP-U01", title: "A search bar on its own")
        row.add(UKINPSearchBarSample(), fullWidth: true)
        return row
    }

    // MARK: - INP-U02

    /// Fields whose keyboard is a view of the app's: a picker, and a pad of digits.
    func inputViewRow() -> UKElementRow {
        let row = UKElementRow(
            id: "INP-U02",
            title: "A view in place of the keyboard",
            note: "Tap a field: the app's view rises where the keyboard would. The view lives in the keyboard's window."
        )
        row.add(UKINPInputViewSample(), fullWidth: true)
        return row
    }

    // MARK: - INP-U03

    /// The paste control, which the system draws in its own process and which pastes into the
    /// field it targets with no question.
    func pasteControlRow() -> UKElementRow {
        let row = UKElementRow(
            id: "INP-U03",
            title: "Paste control",
            note: "The system draws the control and reads the clipboard when it is tapped. It is dimmed while the clipboard holds no text."
        )
        let field = UKINPFields.make(placeholder: "Pasted text goes here", id: "INP-U03-field")
        let modes: [(String, UIPasteControl.DisplayMode, UIButton.Configuration.CornerStyle)] = [
            ("iconAndLabel, capsule", .iconAndLabel, .capsule),
            ("iconOnly, medium corners", .iconOnly, .medium),
            ("labelOnly, in the accent color", .labelOnly, .large),
        ]
        for (caption, mode, corners) in modes {
            row.caption(caption)
            let configuration = UIPasteControl.Configuration()
            configuration.displayMode = mode
            configuration.cornerStyle = corners
            if mode == .labelOnly {
                configuration.baseBackgroundColor = UKTheme.accent
                configuration.baseForegroundColor = UKTheme.onAccent
            }
            let control = UIPasteControl(configuration: configuration)
            control.target = field
            control.accessibilityIdentifier = "INP-U03-\(mode == .iconAndLabel ? "icon-label" : mode == .iconOnly ? "icon" : "label")"
            row.add(control)
        }
        row.caption("The field the controls paste into")
        row.add(field, fullWidth: true)
        return row
    }

    // MARK: - INP-U04

    /// A view of the app's that adopts `UIKeyInput`: it becomes the first responder, the
    /// keyboard types into it, and it shows a dot for each digit. No text field is involved.
    func keyInputRow() -> UKElementRow {
        let row = UKElementRow(
            id: "INP-U04",
            title: "A view that takes typing",
            note: "Tap the dots and type four digits. The view keeps the digits itself and shows only dots; after the fourth it lets the keyboard go."
        )
        row.add(UKINPPinSample(), fullWidth: true)
        return row
    }
}

enum UKINPEditors {
    /// An editable text view of a fixed height on a quiet background, with an outline.
    static func textView(id: String, height: CGFloat = 120) -> UITextView {
        let view = UITextView()
        view.font = .preferredFont(forTextStyle: .body)
        view.adjustsFontForContentSizeCategory = true
        view.textColor = .label
        view.backgroundColor = UKTheme.surfaceContainerLow
        view.textContainerInset = UIEdgeInsets(top: 8, left: 6, bottom: 8, right: 6)
        view.accessibilityIdentifier = id
        view.heightAnchor.constraint(equalToConstant: height).isActive = true
        UKINPOutline.apply(to: view, color: UKTheme.outlineVariant)
        return view
    }
}

/// INP-51: rich text whose selection the Bold and Accent buttons style, and a line that says
/// what is selected.
private final class UKINPRichEditor: UIView, UITextViewDelegate {
    private let textView = UKINPEditors.textView(id: "INP-51-rich")
    private let readout = UKReadout()

    init() {
        super.init(frame: .zero)
        textView.allowsEditingTextAttributes = true
        let text = NSMutableAttributedString(string: "Care notes. ", attributes: [.font: UIFont.preferredFont(forTextStyle: .headline), .foregroundColor: UIColor.label])
        text.append(NSAttributedString(string: "Wash cold. ", attributes: [.font: UIFont.preferredFont(forTextStyle: .body), .foregroundColor: UIColor.label]))
        let italic = UIFont.preferredFont(forTextStyle: .body).fontDescriptor.withSymbolicTraits(.traitItalic).map { UIFont(descriptor: $0, size: 0) }
        text.append(NSAttributedString(string: "Do not bleach.", attributes: [.font: italic ?? UIFont.preferredFont(forTextStyle: .body), .foregroundColor: UIColor.systemRed]))
        textView.attributedText = text
        textView.delegate = self

        var bold = UIButton.Configuration.bordered()
        bold.image = UIImage(systemName: "bold")
        bold.title = "Bold"
        var accent = UIButton.Configuration.bordered()
        accent.image = UIImage(systemName: "paintbrush")
        accent.title = "Accent"
        let boldButton = UIButton(configuration: bold, primaryAction: UIAction { [weak self] _ in
            self?.style(.font, UIFont.preferredFont(forTextStyle: .body).fontDescriptor.withSymbolicTraits(.traitBold).map { UIFont(descriptor: $0, size: 0) })
        })
        boldButton.accessibilityIdentifier = "INP-51-bold"
        let accentButton = UIButton(configuration: accent, primaryAction: UIAction { [weak self] _ in
            self?.style(.foregroundColor, UKTheme.accent)
        })
        accentButton.accessibilityIdentifier = "INP-51-accent"
        let buttons = UIStackView([boldButton, accentButton], axis: .horizontal, spacing: 8)
        let column = UIStackView([textView, UIStackView([buttons], alignment: .leading), readout], spacing: 4)
        addSubview(column)
        column.pin(to: self)
        report()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    /// Gives the selected text one attribute. The text is not typed: a button changes it.
    private func style(_ key: NSAttributedString.Key, _ value: Any?) {
        let range = textView.selectedRange
        guard range.length > 0, let value else { return }
        textView.textStorage.addAttribute(key, value: value, range: range)
    }

    func textViewDidChangeSelection(_ textView: UITextView) {
        report()
    }

    private func report() {
        let length = textView.selectedRange.length
        readout.text = textView.isFirstResponder ? "selection: \(length == 0 ? "a cursor" : "\(length) characters")" : "selection: none, the text view is not focused"
    }

    func textViewDidEndEditing(_ textView: UITextView) {
        report()
    }
}

/// INP-52: two fields that share a toolbar above the keyboard.
private final class UKINPToolbarSample: UIView {
    private let fields = [
        UKINPFields.make(placeholder: "0.00", id: "INP-52-field"),
        UKINPFields.make(placeholder: "0.00", id: "INP-52-tip"),
    ]

    init() {
        super.init(frame: .zero)
        let column = UIStackView([], spacing: 4)
        var labels: [UIView] = []
        for (field, name) in zip(fields, ["Amount", "Tip"]) {
            field.keyboardType = .decimalPad
            field.inputAccessoryView = toolbar(for: field)
            let line = UKINPLayout.labeled(name, field)
            labels.append(line.arrangedSubviews[0])
            column.addArrangedSubview(line)
        }
        // Both labels take the width of the wider one, so the fields line up.
        labels[1].widthAnchor.constraint(equalTo: labels[0].widthAnchor).isActive = true
        addSubview(column)
        column.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func toolbar(for field: UITextField) -> UIToolbar {
        let index = fields.firstIndex(of: field) ?? 0
        let bar = UIToolbar(frame: CGRect(x: 0, y: 0, width: 320, height: 44))
        bar.tintColor = .systemBlue
        let previous = UIBarButtonItem(image: UIImage(systemName: "chevron.up"), primaryAction: UIAction { [weak self] _ in
            self?.fields[index - 1].becomeFirstResponder()
        })
        previous.accessibilityLabel = "Previous field"
        previous.accessibilityIdentifier = "INP-52-previous"
        previous.isEnabled = index > 0
        let next = UIBarButtonItem(image: UIImage(systemName: "chevron.down"), primaryAction: UIAction { [weak self] _ in
            self?.fields[index + 1].becomeFirstResponder()
        })
        next.accessibilityLabel = "Next field"
        next.accessibilityIdentifier = "INP-52-next"
        next.isEnabled = index + 1 < fields.count
        let clear = UIBarButtonItem(title: "Clear", primaryAction: UIAction { [weak field] _ in
            // A tap on Clear empties the field, as the field's own clear button does.
            field?.text = ""
        })
        clear.accessibilityIdentifier = "INP-52-clear"
        let done = UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak field] _ in
            field?.resignFirstResponder()
        })
        done.accessibilityIdentifier = "INP-52-done"
        bar.items = [previous, next, .flexibleSpace(), clear, done]
        bar.sizeToFit()
        return bar
    }
}

/// INP-53: a text view whose text the system's formatting panel styles. The panel only reports
/// each change; the app applies it to the selection, or to all the text when nothing is selected.
@available(iOS 18, *)
private final class UKINPFormattingSample: UIView, UITextFormattingViewController.Delegate {
    private let textView = UKINPEditors.textView(id: "INP-53-formatting", height: 64)
    private let readout = UKReadout("last change: none")

    init() {
        super.init(frame: .zero)
        textView.allowsEditingTextAttributes = true
        textView.attributedText = NSAttributedString(string: "Select a word, then open the formatting panel.", attributes: [
            .font: UIFont.preferredFont(forTextStyle: .body), .foregroundColor: UIColor.label,
        ])
        let open = ukButton("Open the formatting panel", id: "INP-53-format") { [weak self] in self?.present() }
        let column = UIStackView([textView, UIStackView([open], alignment: .leading), readout], spacing: 4)
        addSubview(column)
        column.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func present() {
        guard let presenter = window?.rootViewController else { return }
        let panel = UITextFormattingViewController()
        panel.delegate = self
        panel.modalPresentationStyle = .pageSheet
        panel.sheetPresentationController?.detents = [.medium()]
        panel.view.tintColor = .systemBlue
        var top = presenter
        while let presented = top.presentedViewController { top = presented }
        top.present(panel, animated: true)
    }

    private var range: NSRange {
        let selected = textView.selectedRange
        return selected.length > 0 ? selected : NSRange(location: 0, length: textView.textStorage.length)
    }

    private func changeTraits(_ trait: UIFontDescriptor.SymbolicTraits, on: Bool) {
        let storage = textView.textStorage
        storage.enumerateAttribute(.font, in: range) { value, part, _ in
            let font = (value as? UIFont) ?? .preferredFont(forTextStyle: .body)
            var traits = font.fontDescriptor.symbolicTraits
            if on { traits.insert(trait) } else { traits.remove(trait) }
            if let descriptor = font.fontDescriptor.withSymbolicTraits(traits) {
                storage.addAttribute(.font, value: UIFont(descriptor: descriptor, size: 0), range: part)
            }
        }
    }

    func textFormattingViewController(_ viewController: UITextFormattingViewController, didChangeValue changeValue: UITextFormattingViewController.ChangeValue) {
        let storage = textView.textStorage
        switch changeValue {
        case .bold(let on):
            changeTraits(.traitBold, on: on)
            readout.text = "last change: bold \(on ? "on" : "off")"
        case .italic(let on):
            changeTraits(.traitItalic, on: on)
            readout.text = "last change: italic \(on ? "on" : "off")"
        case .underline(let on):
            storage.addAttribute(.underlineStyle, value: on ? NSUnderlineStyle.single.rawValue : 0, range: range)
            readout.text = "last change: underline \(on ? "on" : "off")"
        case .strikethrough(let on):
            storage.addAttribute(.strikethroughStyle, value: on ? NSUnderlineStyle.single.rawValue : 0, range: range)
            readout.text = "last change: strikethrough \(on ? "on" : "off")"
        case .textColor(let color):
            storage.addAttribute(.foregroundColor, value: color, range: range)
            readout.text = "last change: text color"
        default:
            readout.text = "last change: one this sample does not apply"
        }
    }
}

/// INP-U01: a search bar in each style, and a search text field with tokens.
private final class UKINPSearchBarSample: UIView, UISearchBarDelegate {
    private let readout = UKReadout("last action: none")

    init() {
        super.init(frame: .zero)
        let prominent = UISearchBar()
        prominent.searchBarStyle = .prominent
        prominent.placeholder = "Search the shop"
        prominent.showsBookmarkButton = true
        prominent.showsCancelButton = true
        prominent.delegate = self
        prominent.accessibilityIdentifier = "INP-U01-prominent"

        let minimal = UISearchBar()
        minimal.searchBarStyle = .minimal
        minimal.placeholder = "Search fabrics"
        minimal.scopeButtonTitles = ["All", "Shirts", "Shoes"]
        minimal.showsScopeBar = true
        minimal.delegate = self
        minimal.accessibilityIdentifier = "INP-U01-minimal"

        let tokens = UISearchTextField()
        tokens.placeholder = "Search"
        tokens.font = .preferredFont(forTextStyle: .body)
        tokens.adjustsFontForContentSizeCategory = true
        tokens.tokens = [
            UISearchToken(icon: UIImage(systemName: "leaf"), text: "Plant"),
            UISearchToken(icon: nil, text: "Linen"),
        ]
        tokens.accessibilityIdentifier = "INP-U01-tokens"
        tokens.addAction(UIAction { _ in }, for: .editingDidEndOnExit)

        let column = UIStackView([
            UKCaption("searchBarStyle prominent, with the bookmark and cancel buttons"), prominent,
            UKCaption("searchBarStyle minimal, with a scope bar"), minimal,
            UKCaption("UISearchTextField with two tokens, outside any search bar"), tokens,
            readout,
        ], spacing: 4)
        addSubview(column)
        column.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        readout.text = "last action: searched for \"\(searchBar.text ?? "")\""
        searchBar.resignFirstResponder()
    }

    func searchBarBookmarkButtonClicked(_ searchBar: UISearchBar) {
        readout.text = "last action: bookmark button"
    }

    func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
        readout.text = "last action: cancel button"
        searchBar.resignFirstResponder()
    }

    func searchBar(_ searchBar: UISearchBar, selectedScopeButtonIndexDidChange selectedScope: Int) {
        readout.text = "last action: scope \(searchBar.scopeButtonTitles?[selectedScope] ?? "")"
    }
}

/// INP-U02: a field whose input view is a picker, and one whose input view is a pad of digits.
private final class UKINPInputViewSample: UIView, UIPickerViewDataSource, UIPickerViewDelegate {
    private let sizes = ["XS", "S", "M", "L", "XL"]
    private let sizeField = UKINPFields.make("M", placeholder: "Size", id: "INP-U02-picker")
    private let codeField = UKINPFields.make(placeholder: "0000", id: "INP-U02-digits")

    init() {
        super.init(frame: .zero)
        let picker = UIPickerView(frame: CGRect(x: 0, y: 0, width: 320, height: 216))
        picker.dataSource = self
        picker.delegate = self
        picker.selectRow(2, inComponent: 0, animated: false)
        picker.accessibilityIdentifier = "INP-U02-picker-view"
        sizeField.inputView = picker
        sizeField.tintColor = .clear

        codeField.inputView = digitPad()

        let column = UIStackView([
            UKCaption("inputView: a picker view"), UKINPLayout.labeled("Size", sizeField),
            UKCaption("inputView: a UIInputView with digit buttons"), UKINPLayout.labeled("Code", codeField),
        ], spacing: 4)
        addSubview(column)
        column.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    /// The pad of digits. Its buttons type into the field as keys do, through `UIKeyInput`.
    private func digitPad() -> UIInputView {
        let pad = UIInputView(frame: CGRect(x: 0, y: 0, width: 320, height: 240), inputViewStyle: .keyboard)
        pad.accessibilityIdentifier = "INP-U02-pad"
        func key(_ title: String?, symbol: String? = nil, label: String? = nil, action: @escaping () -> Void) -> UIView {
            guard title != nil || symbol != nil else { return UIView() }
            var configuration = UIButton.Configuration.gray()
            configuration.title = title
            configuration.image = symbol.map { UIImage(systemName: $0) } ?? nil
            configuration.baseForegroundColor = .label
            let button = UIButton(configuration: configuration, primaryAction: UIAction { _ in action() })
            button.accessibilityLabel = label ?? title
            return button
        }
        var keys: [UIView] = (1...9).map { digit in
            key("\(digit)") { [weak self] in self?.codeField.insertText("\(digit)") }
        }
        keys.append(key(nil) {})
        keys.append(key("0") { [weak self] in self?.codeField.insertText("0") })
        keys.append(key(nil, symbol: "delete.left", label: "Delete") { [weak self] in self?.codeField.deleteBackward() })
        let rows = stride(from: 0, to: keys.count, by: 3).map { start in
            UIStackView(Array(keys[start..<start + 3]), axis: .horizontal, spacing: 6, distribution: .fillEqually)
        }
        let grid = UIStackView(rows, spacing: 6, distribution: .fillEqually)
        pad.addSubview(grid)
        grid.pin(to: pad.safeAreaLayoutGuide, insets: NSDirectionalEdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
        return pad
    }

    func numberOfComponents(in pickerView: UIPickerView) -> Int { 1 }

    func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int { sizes.count }

    func pickerView(_ pickerView: UIPickerView, titleForRow row: Int, forComponent component: Int) -> String? { sizes[row] }

    func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
        // The field has no keyboard: the user picks, and the field shows the pick.
        sizeField.text = sizes[row]
    }
}

/// INP-U04: four dots that fill as digits are typed into the view itself.
private final class UKINPPinSample: UIView {
    private let pin = UKINPPinView()
    private let readout = UKReadout()

    init() {
        super.init(frame: .zero)
        pin.onChange = { [weak self] in self?.report() }
        let again = ukButton("Start again", id: "INP-U04-reset") { [weak self] in
            self?.pin.reset()
        }
        let column = UIStackView([pin, readout, again], spacing: 8, alignment: .leading)
        addSubview(column)
        column.pin(to: self)
        report()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func report() {
        readout.text = "typed: \(pin.count) of 4 digits\(pin.count == 4 ? ", done" : "")"
    }
}

/// A PIN view that adopts `UIKeyInput`: the keyboard types into it with no text field.
private final class UKINPPinView: UIControl, UIKeyInput {
    private var digits = ""
    private let dots: [UIView] = (0..<4).map { _ in UIView() }
    var onChange: () -> Void = {}

    var count: Int { digits.count }

    // UITextInputTraits: a number pad, and no suggestions above it.
    var keyboardType: UIKeyboardType = .numberPad
    var textContentType: UITextContentType! = .oneTimeCode
    var isSecureTextEntry: Bool = true

    init() {
        super.init(frame: .zero)
        accessibilityIdentifier = "INP-U04-pin"
        isAccessibilityElement = true
        accessibilityLabel = "PIN"
        accessibilityTraits = .button
        for dot in dots {
            dot.layer.cornerRadius = 9
            dot.layer.borderWidth = 2
            NSLayoutConstraint.activate([dot.widthAnchor.constraint(equalToConstant: 18), dot.heightAnchor.constraint(equalToConstant: 18)])
        }
        let row = UIStackView(dots, axis: .horizontal, spacing: 20)
        row.isUserInteractionEnabled = false
        addSubview(row)
        row.pin(to: self, insets: NSDirectionalEdgeInsets(top: 14, leading: 20, bottom: 14, trailing: 20))
        backgroundColor = UKTheme.surfaceContainer
        layer.cornerRadius = Radius.medium
        layer.cornerCurve = .continuous
        addAction(UIAction { [weak self] _ in self?.becomeFirstResponder() }, for: .touchUpInside)
        restyle()
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: UKINPPinView, _: UITraitCollection) in
            view.restyle()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override var canBecomeFirstResponder: Bool { true }

    override func becomeFirstResponder() -> Bool {
        let became = super.becomeFirstResponder()
        restyle()
        return became
    }

    override func resignFirstResponder() -> Bool {
        let resigned = super.resignFirstResponder()
        restyle()
        return resigned
    }

    var hasText: Bool { !digits.isEmpty }

    func insertText(_ text: String) {
        digits += text
        changed()
        if digits.count >= 4 { resignFirstResponder() }
    }

    func deleteBackward() {
        guard !digits.isEmpty else { return }
        digits.removeLast()
        changed()
    }

    func reset() {
        digits = ""
        changed()
    }

    private func changed() {
        accessibilityValue = "\(digits.count) of 4 digits"
        restyle()
        onChange()
    }

    private func restyle() {
        let ink = (isFirstResponder ? UKTheme.accent : UKTheme.primary).resolvedColor(with: traitCollection)
        for (index, dot) in dots.enumerated() {
            dot.layer.borderColor = ink.cgColor
            dot.backgroundColor = index < digits.count ? ink : .clear
        }
    }
}
