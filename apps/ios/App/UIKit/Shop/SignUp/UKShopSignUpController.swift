import UIKit

/// SHP-02: sign-up.
///
/// A demo screen: nothing is sent anywhere. For a recorder it has two password fields that must
/// always be masked, a text view that grows with its text, a date picker in a sheet, and a
/// checkbox with three states.
final class UKShopSignUpController: UKShopScreen, UITextFieldDelegate, UITextViewDelegate {
    private static let maxNotes = 160

    private let scroll = UIScrollView()
    private let nameField = UITextField()
    private let emailField = UITextField()
    private let passwordField = UITextField()
    private let confirmField = UITextField()
    private let notesView = UITextView()
    private let notesPlaceholder = UKLabel("Colours you love, fits you avoid…", style: .bodyLarge, color: UKTheme.onSurfaceVariant.withAlphaComponent(0.6))
    private let notesCount = UKLabel(style: .bodySmall, color: UKTheme.onSurfaceVariant, lines: 1)
    private var notesHeight: NSLayoutConstraint!
    private let birthDateText = UKLabel(style: .bodyLarge, lines: 1)

    private lazy var nameBox = UKShopField(label: "Full name", content: nameField)
    private lazy var emailBox = UKShopField(label: "Email", content: emailField)
    private lazy var passwordBox = UKShopField(label: "Password", content: passwordField, trailing: UKShopEyeButton(for: passwordField, id: "SHP-02-password-toggle"))
    private lazy var confirmBox = UKShopField(label: "Confirm password", content: confirmField)
    private lazy var birthDateBox = UKShopField(label: "Date of birth", content: birthDateText, trailing: calendarIcon())
    private lazy var notesBox = UKShopField(label: "Style notes (optional)", content: notesHolder())
    private let strength = UKShopStrengthMeter()

    private let agreeAll = UKShopCheckbox("Agree to all", style: .titleSmall)
    private let terms = UKShopCheckbox("I accept the terms and privacy notice")
    private let termsError = UKLabel("Accept the terms to continue", style: .bodySmall, color: UKTheme.error)
    private lazy var termsErrorHolder = UKPaddingView(termsError, insets: NSDirectionalEdgeInsets(top: 0, leading: 34, bottom: 4, trailing: 0))
    private let news = UKShopCheckbox("Email me about new drops")
    private let club = UKShopCheckbox("Join the members' club (opens soon)", color: UKTheme.onSurfaceVariant)
    private let submitButton = UKShopButton("Create account")

    private var birthDate: Date?
    private var showErrors = false
    private var loading = false

    override func viewDidLoad() {
        super.viewDidLoad()
        screenName = "uikit/shop/sign-up"
        view.accessibilityIdentifier = "SHP-02"
        navigationItem.largeTitleDisplayMode = .never

        scroll.alwaysBounceVertical = true
        scroll.keyboardDismissMode = .interactive
        view.addSubview(scroll)
        scroll.translatesAutoresizingMaskIntoConstraints = false
        view.keyboardLayoutGuide.usesBottomSafeArea = false
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),
        ])

        setUpFields()
        setUpAgreements()

        let heading = UKLabel("Create your\naccount.", style: .displaySmall)
        let intro = UKLabel("Save your sizes, track orders and get early access to new drops.", style: .bodyLarge, color: UKTheme.onSurfaceVariant)
        let passwordGroup = UIStackView([passwordBox, strength], spacing: 6)
        // The count sits at the trailing end, under the field.
        let filler = UIView()
        filler.setContentHuggingPriority(.init(1), for: .horizontal)
        let countRow = UIStackView([filler, notesCount], axis: .horizontal)
        let notesGroup = UIStackView([notesBox, UKPaddingView(countRow, insets: NSDirectionalEdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))], spacing: 4)
        let birthButton = UKShopTapArea(birthDateBox, id: "SHP-02-birth-date") { [weak self] in self?.chooseBirthDate() }
        birthButton.accessibilityHint = "Opens the calendar"
        let fields = UIStackView([nameBox, emailBox, passwordGroup, confirmBox, birthButton, notesGroup], spacing: 12)

        let indented = UIStackView([terms, termsErrorHolder, news, club], spacing: 0)
        let indentHolder = UKPaddingView(indented, insets: NSDirectionalEdgeInsets(top: 0, leading: 28, bottom: 0, trailing: 0))
        let agreements = UIStackView([agreeAll, indentHolder], spacing: 0)

        submitButton.accessibilityIdentifier = "SHP-02-submit"
        submitButton.addAction(UIAction { [weak self] _ in self?.submit() }, for: .primaryActionTriggered)
        let note = UKLabel("Demo screen. Nothing is sent anywhere.", style: .bodySmall, color: UKTheme.onSurfaceVariant)

        let stack = UIStackView([heading, intro, fields, agreements, submitButton, note], spacing: 0)
        stack.setCustomSpacing(8, after: heading)
        stack.setCustomSpacing(24, after: intro)
        stack.setCustomSpacing(12, after: fields)
        stack.setCustomSpacing(16, after: agreements)
        stack.setCustomSpacing(8, after: submitButton)
        scroll.addSubview(stack)
        stack.pin(to: scroll.contentLayoutGuide, insets: NSDirectionalEdgeInsets(top: 8, leading: 24, bottom: 24, trailing: 24))
        stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -48).isActive = true

        update()
    }

    // MARK: Fields

    private func setUpFields() {
        nameField.placeholder = "Full name"
        nameField.textContentType = .name
        nameField.autocapitalizationType = .words
        nameField.returnKeyType = .next
        nameField.accessibilityIdentifier = "SHP-02-name"

        emailField.placeholder = "you@example.com"
        emailField.keyboardType = .emailAddress
        emailField.textContentType = .emailAddress
        emailField.autocapitalizationType = .none
        emailField.autocorrectionType = .no
        emailField.returnKeyType = .next
        emailField.accessibilityIdentifier = "SHP-02-email"

        passwordField.placeholder = "Password"
        passwordField.isSecureTextEntry = true
        passwordField.textContentType = .newPassword
        passwordField.autocapitalizationType = .none
        passwordField.autocorrectionType = .no
        passwordField.returnKeyType = .next
        passwordField.accessibilityIdentifier = "SHP-02-password"

        confirmField.placeholder = "Confirm password"
        confirmField.isSecureTextEntry = true
        confirmField.textContentType = .newPassword
        confirmField.returnKeyType = .done
        confirmField.accessibilityIdentifier = "SHP-02-confirm"

        for field in [nameField, emailField, passwordField, confirmField] {
            field.delegate = self
            field.addAction(UIAction { [weak self] _ in self?.update() }, for: .editingChanged)
        }
    }

    private func calendarIcon() -> UIView {
        let icon = UIImageView(image: UIImage(systemName: "calendar"))
        icon.tintColor = UKTheme.onSurfaceVariant
        icon.contentMode = .center
        NSLayoutConstraint.activate([
            icon.widthAnchor.constraint(equalToConstant: 44),
            icon.heightAnchor.constraint(equalToConstant: 44),
        ])
        return icon
    }

    /// The notes: a text view that grows from two to six lines, then scrolls (catalog row INP-03).
    private func notesHolder() -> UIView {
        notesView.font = AppTextStyle.bodyLarge.uiFont
        notesView.adjustsFontForContentSizeCategory = true
        notesView.textColor = UKTheme.onSurface
        notesView.backgroundColor = .clear
        notesView.textContainerInset = .zero
        notesView.textContainer.lineFragmentPadding = 0
        notesView.isScrollEnabled = false
        notesView.autocapitalizationType = .sentences
        notesView.delegate = self
        notesView.accessibilityIdentifier = "SHP-02-notes"
        notesView.accessibilityLabel = "Style notes"
        notesPlaceholder.isUserInteractionEnabled = false
        notesPlaceholder.isAccessibilityElement = false

        let holder = UIView()
        holder.addSubview(notesView)
        notesView.pin(to: holder)
        holder.addSubview(notesPlaceholder)
        notesPlaceholder.translatesAutoresizingMaskIntoConstraints = false
        notesHeight = notesView.heightAnchor.constraint(equalToConstant: 44)
        NSLayoutConstraint.activate([
            notesPlaceholder.topAnchor.constraint(equalTo: holder.topAnchor),
            notesPlaceholder.leadingAnchor.constraint(equalTo: holder.leadingAnchor),
            notesPlaceholder.trailingAnchor.constraint(lessThanOrEqualTo: holder.trailingAnchor),
            notesHeight,
        ])
        notesView.registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { [weak self] (_: UITextView, _: UITraitCollection) in
            self?.sizeNotes()
        }
        return holder
    }

    /// Two lines tall at least and six at most; past six the text view scrolls.
    private func sizeNotes() {
        guard let font = notesView.font else { return }
        let width = notesView.bounds.width > 0 ? notesView.bounds.width : view.bounds.width - 80
        let fitting = notesView.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude)).height
        let lowest = ceil(font.lineHeight * 2)
        let highest = ceil(font.lineHeight * 6)
        let height = min(max(fitting, lowest), highest)
        notesView.isScrollEnabled = fitting > highest
        if abs(notesHeight.constant - height) > 0.5 {
            notesHeight.constant = height
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        sizeNotes()
    }

    func textViewDidBeginEditing(_ textView: UITextView) {
        notesBox.isTypedIn = true
    }

    func textViewDidEndEditing(_ textView: UITextView) {
        notesBox.isTypedIn = false
    }

    func textViewDidChange(_ textView: UITextView) {
        sizeNotes()
        update()
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        switch textField {
        case nameField: emailField.becomeFirstResponder()
        case emailField: passwordField.becomeFirstResponder()
        case passwordField: confirmField.becomeFirstResponder()
        default: textField.resignFirstResponder()
        }
        return false
    }

    // MARK: Agreements

    private func setUpAgreements() {
        agreeAll.togglesItself = false
        agreeAll.accessibilityIdentifier = "SHP-02-agree-all"
        agreeAll.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            let all = !(self.terms.isOn && self.news.isOn)
            self.terms.isOn = all
            self.news.isOn = all
            self.update()
        }, for: .primaryActionTriggered)
        terms.accessibilityIdentifier = "SHP-02-terms"
        news.accessibilityIdentifier = "SHP-02-news"
        club.accessibilityIdentifier = "SHP-02-club"
        club.isEnabled = false
        for box in [terms, news] {
            box.addAction(UIAction { [weak self] _ in self?.update() }, for: .valueChanged)
        }
        termsErrorHolder.isHidden = true
    }

    // MARK: State

    private var name: String { nameField.text ?? "" }
    private var email: String { emailField.text ?? "" }
    private var password: String { passwordField.text ?? "" }
    private var confirm: String { confirmField.text ?? "" }
    private var notesCountValue: Int { notesView.text.count }

    /// The message, when errors are shown and the field is wrong.
    private func error(_ wrong: Bool, _ message: String) -> String? {
        showErrors && wrong ? message : nil
    }

    private var valid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
            && email.contains("@")
            && password.count >= 8
            && confirm == password
            && birthDate != nil
            && terms.isOn
            && notesCountValue <= Self.maxNotes
    }

    private func update() {
        nameBox.error = error(name.trimmingCharacters(in: .whitespaces).isEmpty, "Enter your name")
        emailBox.error = error(!email.contains("@"), "Enter a valid email address")
        passwordBox.error = error(password.count < 8, "Use at least 8 characters")
        confirmBox.error = error(confirm != password, "The passwords do not match")
        birthDateBox.error = error(birthDate == nil, "Choose your date of birth")
        // The notes keep what is typed, even past the limit: the count turns red instead.
        notesBox.error = error(notesCountValue > Self.maxNotes, "Use \(Self.maxNotes) characters or fewer")
        strength.show(password)

        birthDateText.text = birthDate.map(Self.dateFormatter.string(from:)) ?? "Choose a date"
        birthDateText.textColor = birthDate == nil ? UKTheme.onSurfaceVariant.withAlphaComponent(0.6) : UKTheme.onSurface
        notesPlaceholder.isHidden = !notesView.text.isEmpty
        notesCount.text = "\(notesCountValue) / \(Self.maxNotes)"
        notesCount.textColor = notesCountValue > Self.maxNotes ? UKTheme.error : UKTheme.onSurfaceVariant

        agreeAll.checkState = terms.isOn && news.isOn ? .on : (terms.isOn || news.isOn ? .mixed : .off)
        let showTermsError = showErrors && !terms.isOn
        if termsErrorHolder.isHidden == showTermsError {
            termsErrorHolder.isHidden = !showTermsError
        }
    }

    // MARK: Date of birth

    private func chooseBirthDate() {
        view.endEditing(true)
        let picker = UKShopBirthDateController(date: birthDate) { [weak self] date in
            self?.birthDate = date
            self?.update()
        }
        let sheet = UINavigationController(rootViewController: picker)
        if let controller = sheet.sheetPresentationController {
            controller.detents = [.custom(identifier: .init("seventy")) { $0.maximumDetentValue * 0.7 }, .large()]
        }
        present(sheet, animated: true)
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "d MMMM yyyy"
        return formatter
    }()

    // MARK: Submit

    private func submit() {
        guard !loading else { return }
        view.endEditing(true)
        showErrors = true
        update()
        guard valid else { return }
        loading = true
        submitButton.isLoading = true
        submitButton.isEnabled = false
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(1200))
            guard let self else { return }
            self.loading = false
            self.submitButton.isLoading = false
            self.submitButton.isEnabled = true
            self.root?.enter(signedIn: true)
        }
    }
}

/// How strong a password is, as a bar and a word.
private final class UKShopStrengthMeter: UIView {
    private let bar = UIProgressView(progressViewStyle: .default)
    private let word = UKLabel(style: .labelMedium, color: UKTheme.onSurfaceVariant, lines: 1)

    init() {
        super.init(frame: .zero)
        bar.trackTintColor = UKTheme.surfaceContainerHighest
        bar.accessibilityLabel = "Password strength"
        bar.accessibilityIdentifier = "SHP-02-strength"
        word.widthAnchor.constraint(equalToConstant: 52).isActive = true
        word.isAccessibilityElement = false
        let row = UIStackView([bar, word], axis: .horizontal, spacing: 12, alignment: .center)
        addSubview(row)
        row.pin(to: self, insets: NSDirectionalEdgeInsets(top: 0, leading: 4, bottom: 0, trailing: 4))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    /// One point each for: eight characters, a digit, both cases, a symbol.
    func show(_ password: String) {
        var score = 0
        if password.count >= 8 { score += 1 }
        if password.contains(where: \.isNumber) { score += 1 }
        if password.contains(where: \.isUppercase), password.contains(where: \.isLowercase) { score += 1 }
        if password.contains(where: { !$0.isLetter && !$0.isNumber }) { score += 1 }
        let label: String
        if password.isEmpty {
            label = ""
        } else {
            switch score {
            case ...1: label = "Weak"
            case 2: label = "Fair"
            case 3: label = "Good"
            default: label = "Strong"
            }
        }
        let progress = password.isEmpty ? 0 : Float(score) / 4
        if bar.progress != progress {
            bar.setProgress(progress, animated: true)
        }
        bar.progressTintColor = score <= 1 ? UKTheme.error : (score == 2 ? UKTheme.accent : UKTheme.primary)
        bar.accessibilityValue = label.isEmpty ? "None" : label
        word.text = label
    }
}

/// A view that acts as one button, such as a field that opens a sheet. The view inside it takes
/// no touches of its own.
final class UKShopTapArea: UKPressableControl {
    init(_ content: UIView, id: String, action: @escaping () -> Void) {
        super.init(frame: .zero)
        content.isUserInteractionEnabled = false
        addSubview(content)
        content.pin(to: self)
        accessibilityIdentifier = id
        isAccessibilityElement = true
        accessibilityTraits = .button
        addAction(UIAction { _ in action() }, for: .primaryActionTriggered)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override var accessibilityLabel: String? {
        get {
            let labels = subviews.flatMap { Self.texts(in: $0) }
            return labels.joined(separator: ", ")
        }
        set {}
    }

    private static func texts(in view: UIView) -> [String] {
        if view.isHidden { return [] }
        if let label = view as? UILabel, let text = label.text, !text.isEmpty { return [text] }
        return view.subviews.flatMap { texts(in: $0) }
    }
}

/// The date of birth, chosen on a calendar in a sheet (catalog row SEL-05).
private final class UKShopBirthDateController: UIViewController {
    private let picker = UIDatePicker()
    private let onChosen: (Date) -> Void

    init(date: Date?, onChosen: @escaping (Date) -> Void) {
        self.onChosen = onChosen
        super.init(nibName: nil, bundle: nil)
        let calendar = Calendar(identifier: .gregorian)
        picker.datePickerMode = .date
        picker.preferredDatePickerStyle = .inline
        picker.minimumDate = calendar.date(from: DateComponents(year: 1926, month: 1, day: 1))
        picker.maximumDate = calendar.date(from: DateComponents(year: 2012, month: 12, day: 31))
        picker.date = date ?? calendar.date(from: DateComponents(year: 2000, month: 1, day: 1)) ?? .now
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Date of birth"
        view.backgroundColor = UKTheme.background
        navigationItem.largeTitleDisplayMode = .never
        navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .cancel, primaryAction: UIAction { [weak self] _ in
            self?.dismiss(animated: true)
        })
        let ok = UIBarButtonItem(title: "OK", primaryAction: UIAction { [weak self] _ in
            guard let self else { return }
            self.onChosen(self.picker.date)
            self.dismiss(animated: true)
        })
        ok.style = .done
        ok.accessibilityIdentifier = "SHP-02-date-picker-ok"
        navigationItem.rightBarButtonItem = ok
        navigationController?.navigationBar.tintColor = UKTheme.primary

        picker.accessibilityIdentifier = "SHP-02-date-picker"
        let scroll = UIScrollView()
        view.addSubview(scroll)
        scroll.pin(to: view)
        scroll.addSubview(picker)
        picker.pin(to: scroll.contentLayoutGuide, insets: NSDirectionalEdgeInsets(top: 0, leading: 16, bottom: 16, trailing: 16))
        picker.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -32).isActive = true
    }
}
