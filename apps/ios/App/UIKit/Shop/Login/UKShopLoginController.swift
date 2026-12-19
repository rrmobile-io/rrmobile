import UIKit

/// SHP-01: shop login, from a storyboard (`UKShopLogin.storyboard`).
///
/// A demo screen: any email and a password of six characters or more "logs in". Nothing is sent
/// anywhere. What a recorder must get right here is masking: the password is always masked, and
/// the email is typed input. The screen comes from a storyboard, as many UIKit apps build their
/// login, so the recorder sees views decoded from a nib, with the identifiers the storyboard gave.
///
/// The password is one `UITextField` whose `isSecureTextEntry` the eye button turns off and on
/// (catalog row INP-08), which is how UIKit apps build a show and hide button.
final class UKShopLoginController: UKShopScreen, UITextFieldDelegate {
    @IBOutlet private var scrollView: UIScrollView!
    @IBOutlet private var scrollBottom: NSLayoutConstraint!
    @IBOutlet private var content: UIStackView!
    @IBOutlet private var wordmark: UIStackView!
    @IBOutlet private var dot: UIView!
    @IBOutlet private var heading: UILabel!
    @IBOutlet private var intro: UILabel!
    @IBOutlet private var emailBox: UIView!
    @IBOutlet private var emailLabel: UILabel!
    @IBOutlet private var emailField: UITextField!
    @IBOutlet private var emailErrorHolder: UIView!
    @IBOutlet private var emailError: UILabel!
    @IBOutlet private var passwordBox: UIView!
    @IBOutlet private var passwordLabel: UILabel!
    @IBOutlet private var passwordField: UITextField!
    @IBOutlet private var passwordErrorHolder: UIView!
    @IBOutlet private var passwordError: UILabel!
    @IBOutlet private var eyeButton: UIButton!
    @IBOutlet private var rememberRow: UIStackView!
    @IBOutlet private var rememberMe: UKShopCheckbox!
    @IBOutlet private var loginButton: UKShopButton!
    @IBOutlet private var orRow: UIStackView!
    @IBOutlet private var lines: [UIView]!
    @IBOutlet private var guestButton: UKShopButton!
    @IBOutlet private var signUpRow: UIStackView!

    private var loading = false

    /// The login, made from its storyboard.
    static func make(root: UKShopController) -> UKShopLoginController {
        let storyboard = UIStoryboard(name: "UKShopLogin", bundle: nil)
        guard let login = storyboard.instantiateInitialViewController(creator: { coder in
            UKShopLoginController(coder: coder, root: root)
        }) else {
            fatalError("UKShopLogin.storyboard has no login")
        }
        return login
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        screenName = "uikit/shop/login"
        navigationItem.largeTitleDisplayMode = .never
        navigationItem.leftBarButtonItem = backItem(label: "Back to the home screen", id: "SHP-01-back") { [weak self] in
            self?.root?.leaveShop()
        }

        // The fields stay above the keyboard.
        scrollBottom.isActive = false
        view.keyboardLayoutGuide.usesBottomSafeArea = false
        scrollView.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor).isActive = true

        // The spacing the SwiftUI login has between its parts.
        content.setCustomSpacing(32, after: wordmark)
        content.setCustomSpacing(12, after: heading)
        content.setCustomSpacing(32, after: intro)
        content.setCustomSpacing(12, after: emailBox.superview ?? emailBox)
        content.setCustomSpacing(4, after: passwordBox.superview ?? passwordBox)
        content.setCustomSpacing(12, after: rememberRow)
        content.setCustomSpacing(20, after: loginButton)
        content.setCustomSpacing(20, after: orRow)
        content.setCustomSpacing(12, after: guestButton)
        content.setCustomSpacing(8, after: signUpRow)

        dot.backgroundColor = UKTheme.accent
        dot.layer.cornerRadius = 4
        lines.forEach { $0.backgroundColor = UKTheme.outlineVariant }
        wordmark.isAccessibilityElement = true
        wordmark.accessibilityLabel = "Shop"
        rememberMe.isOn = true

        for field in [emailField!, passwordField!] {
            field.font = AppTextStyle.bodyLarge.uiFont
            field.adjustsFontForContentSizeCategory = true
            field.textColor = UKTheme.onSurface
            field.addAction(UIAction { [weak self] _ in self?.updateFields() }, for: [.editingDidBegin, .editingDidEnd])
        }
        emailField.addAction(UIAction { [weak self] _ in self?.setEmailError(nil) }, for: .editingChanged)
        passwordField.addAction(UIAction { [weak self] _ in self?.setPasswordError(nil) }, for: .editingChanged)

        var eye = UIButton.Configuration.plain()
        eye.baseForegroundColor = UKTheme.onSurfaceVariant
        eyeButton.configuration = eye
        updateEye()

        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (login: UKShopLoginController, _: UITraitCollection) in
            login.updateFields()
        }
        updateFields()
    }

    // MARK: Fields

    private func updateFields() {
        UKShopField.style(box: emailBox, label: emailLabel, focused: emailField.isFirstResponder, error: !emailErrorHolder.isHidden)
        UKShopField.style(box: passwordBox, label: passwordLabel, focused: passwordField.isFirstResponder, error: !passwordErrorHolder.isHidden)
    }

    private func setEmailError(_ message: String?) {
        guard message != nil || !emailErrorHolder.isHidden else { return }
        emailError.text = message
        emailErrorHolder.isHidden = message == nil
        updateFields()
    }

    private func setPasswordError(_ message: String?) {
        guard message != nil || !passwordErrorHolder.isHidden else { return }
        passwordError.text = message
        passwordErrorHolder.isHidden = message == nil
        updateFields()
    }

    private func updateEye() {
        let look = UKShopEyeButton.look(for: passwordField)
        eyeButton.configuration?.image = UIImage(systemName: look.symbol)
        eyeButton.accessibilityLabel = look.label
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField === emailField {
            passwordField.becomeFirstResponder()
        } else {
            submit(textField)
        }
        return false
    }

    // MARK: Actions

    @IBAction private func togglePassword(_ sender: Any) {
        UKShopEyeButton.toggle(passwordField)
        updateEye()
    }

    @IBAction private func forgotPassword(_ sender: Any) {
        root?.push(.forgotPassword, from: self)
    }

    @IBAction private func continueAsGuest(_ sender: Any) {
        root?.enter(signedIn: false)
    }

    @IBAction private func signUp(_ sender: Any) {
        root?.push(.signUp, from: self)
    }

    @IBAction private func submit(_ sender: Any) {
        guard !loading else { return }
        view.endEditing(true)
        let email = emailField.text ?? ""
        let password = passwordField.text ?? ""
        let emailProblem = email.contains("@") ? nil : "Enter a valid email address"
        let passwordProblem = password.count >= 6 ? nil : "Use at least 6 characters"
        setEmailError(emailProblem)
        setPasswordError(passwordProblem)
        guard emailProblem == nil, passwordProblem == nil else { return }
        setLoading(true)
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(900))
            guard let self else { return }
            self.setLoading(false)
            self.root?.enter(signedIn: true)
        }
    }

    private func setLoading(_ on: Bool) {
        loading = on
        loginButton.isLoading = on
        loginButton.isEnabled = !on
        guestButton.isEnabled = !on
    }
}
