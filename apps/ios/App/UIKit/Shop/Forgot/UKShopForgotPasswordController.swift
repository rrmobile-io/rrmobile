import UIKit

/// SHP-03: forgot password, in three steps and a success state.
///
/// A demo screen: any six digits are accepted as the code. For a recorder it has a one-time code
/// typed into one hidden field and drawn as six boxes, a countdown that changes every second, a
/// new password that must be masked, and a transition between steps.
final class UKShopForgotPasswordController: UKShopScreen, UITextFieldDelegate {
    private enum Step: Int {
        case email = 1, code, newPassword, done
    }

    private var step = Step.email
    private let progress = UIProgressView(progressViewStyle: .default)
    private let stage = UIView()
    private var stepViews: [Step: UIView] = [:]

    private let emailField = UITextField()
    private lazy var emailBox = UKShopField(label: "Email", content: emailField)
    private let codeText = UKLabel(style: .bodyLarge, color: UKTheme.onSurfaceVariant)
    private let codeField = UITextField()
    private var codeBoxes: [UIView] = []
    private var codeDigits: [UILabel] = []
    private let resendButton = UKShopButton("Resend code", kind: .text)
    private let verifyButton = UKShopButton("Verify")
    private var secondsLeft = 30
    private var countdown: Task<Void, Never>?

    private let newPasswordField = UITextField()
    private let passwordLine = UIView()
    private let passwordCount = UKLabel(style: .bodySmall, color: UKTheme.onSurfaceVariant)
    private let saveButton = UKShopButton("Save password")

    override func viewDidLoad() {
        super.viewDidLoad()
        screenName = "uikit/shop/forgot-password"
        view.accessibilityIdentifier = "SHP-03"
        navigationItem.largeTitleDisplayMode = .never

        progress.progressTintColor = UKTheme.primary
        progress.trackTintColor = UKTheme.surfaceContainerHighest
        progress.accessibilityIdentifier = "SHP-03-progress"
        let progressHolder = UKPaddingView(progress, insets: NSDirectionalEdgeInsets(top: 0, leading: 24, bottom: 0, trailing: 24))
        stage.clipsToBounds = true
        let column = UIStackView([progressHolder, stage], spacing: 0)
        view.addSubview(column)
        column.translatesAutoresizingMaskIntoConstraints = false
        view.keyboardLayoutGuide.usesBottomSafeArea = false
        NSLayoutConstraint.activate([
            column.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            column.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            column.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            column.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),
        ])

        stepViews = [.email: emailStep(), .code: codeStep(), .newPassword: newPasswordStep()]
        show(.email, animated: false)
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        if navigationController == nil || isMovingFromParent {
            countdown?.cancel()
        }
    }

    // MARK: Steps

    private func show(_ next: Step, animated: Bool) {
        let forward = next.rawValue > step.rawValue
        let old = stepViews[step]
        step = next
        view.endEditing(true)
        if next == .done, stepViews[.done] == nil {
            stepViews[.done] = doneStep()
        }
        guard let new = stepViews[next] else { return }
        if new.superview == nil {
            stage.addSubview(new)
            new.pin(to: stage)
        }
        progress.superview?.isHidden = next == .done
        progress.accessibilityLabel = "Step \(next.rawValue) of 3"
        progress.setProgress(Float(min(next.rawValue, 3)) / 3, animated: animated)
        if next == .code { startCountdown() } else { countdown?.cancel() }

        guard animated, let old, old !== new, !UIAccessibility.isReduceMotionEnabled else {
            stepViews.values.forEach { $0.isHidden = $0 !== new }
            return
        }
        // A step slides in from the side it comes from, and the old one leaves the other way.
        let rightToLeft = view.effectiveUserInterfaceLayoutDirection == .rightToLeft
        let distance = stage.bounds.width * (forward ? 1 : -1) * (rightToLeft ? -1 : 1)
        new.isHidden = false
        if next == .done {
            new.transform = CGAffineTransform(scaleX: 0.9, y: 0.9)
        } else {
            new.transform = CGAffineTransform(translationX: distance, y: 0)
        }
        new.alpha = 0
        UIView.animate(withDuration: 0.3, delay: 0, options: .curveEaseInOut) {
            new.transform = .identity
            new.alpha = 1
            old.transform = CGAffineTransform(translationX: -distance, y: 0)
            old.alpha = 0
        } completion: { _ in
            old.isHidden = true
            old.transform = .identity
            old.alpha = 1
        }
    }

    private func header(_ title: String, _ text: UILabel) -> UIView {
        let heading = UKLabel(title, style: .displaySmall)
        let stack = UIStackView([heading, text], spacing: 8)
        return UKPaddingView(stack, insets: NSDirectionalEdgeInsets(top: 24, leading: 0, bottom: 28, trailing: 0))
    }

    private func scrollingStep(_ views: [UIView]) -> UIView {
        let scroll = UIScrollView()
        scroll.alwaysBounceVertical = true
        scroll.keyboardDismissMode = .interactive
        let stack = UIStackView(views, spacing: 0)
        scroll.addSubview(stack)
        stack.pin(to: scroll.contentLayoutGuide, insets: NSDirectionalEdgeInsets(top: 0, leading: 24, bottom: 24, trailing: 24))
        stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -48).isActive = true
        return scroll
    }

    // MARK: Step 1, the email

    private func emailStep() -> UIView {
        emailField.placeholder = "you@example.com"
        emailField.keyboardType = .emailAddress
        emailField.textContentType = .emailAddress
        emailField.autocapitalizationType = .none
        emailField.autocorrectionType = .no
        emailField.returnKeyType = .done
        emailField.delegate = self
        emailField.accessibilityIdentifier = "SHP-03-email"
        emailField.addAction(UIAction { [weak self] _ in
            if self?.emailBox.error != nil { self?.emailBox.error = nil }
        }, for: .editingChanged)
        let send = UKShopButton("Send code") { [weak self] in self?.sendCode() }
        send.accessibilityIdentifier = "SHP-03-send"
        let intro = UKLabel("Enter the email you signed up with and we'll send you a six-digit code.", style: .bodyLarge, color: UKTheme.onSurfaceVariant)
        let stack = [header("Forgot your\npassword?", intro), emailBox, send]
        let step = scrollingStep(stack)
        (send.superview as? UIStackView)?.setCustomSpacing(16, after: emailBox)
        return step
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField === emailField {
            sendCode()
        } else {
            textField.resignFirstResponder()
        }
        return false
    }

    private func sendCode() {
        guard (emailField.text ?? "").contains("@") else {
            emailBox.error = "Enter a valid email address"
            return
        }
        secondsLeft = 30
        codeText.text = "We sent a code to \(emailField.text ?? ""). Demo screen: any six digits work."
        show(.code, animated: true)
    }

    // MARK: Step 2, the code

    private func codeStep() -> UIView {
        let boxes = UIStackView([], axis: .horizontal, spacing: 8, distribution: .fillEqually)
        for _ in 0..<6 {
            let box = UIView()
            UKShopStyle.round(box, Radius.small)
            let digit = UKLabel(style: .headlineMedium, lines: 1)
            digit.textAlignment = .center
            box.addSubview(digit)
            digit.pin(to: box)
            box.heightAnchor.constraint(equalTo: box.widthAnchor, multiplier: 1 / 0.85).isActive = true
            boxes.addArrangedSubview(box)
            codeBoxes.append(box)
            codeDigits.append(digit)
        }
        boxes.isUserInteractionEnabled = false
        boxes.accessibilityElementsHidden = true

        // One field takes the typing and the code iOS offers from a message; the boxes over it
        // show the digits (catalog row INP-10). It keeps what is typed; the boxes show the first six.
        codeField.keyboardType = .numberPad
        codeField.textContentType = .oneTimeCode
        codeField.textColor = .clear
        codeField.tintColor = .clear
        codeField.accessibilityLabel = "Six-digit code"
        codeField.accessibilityIdentifier = "SHP-03-code"
        codeField.addAction(UIAction { [weak self] _ in self?.updateCode() }, for: [.editingChanged, .editingDidBegin, .editingDidEnd])
        let codeHolder = UIView()
        codeHolder.addSubview(codeField)
        codeField.pin(to: codeHolder)
        codeHolder.addSubview(boxes)
        boxes.pin(to: codeHolder)
        codeHolder.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(focusCode)))

        resendButton.accessibilityIdentifier = "SHP-03-resend"
        resendButton.addAction(UIAction { [weak self] _ in
            self?.secondsLeft = 30
            self?.startCountdown()
        }, for: .primaryActionTriggered)
        let change = UKShopButton("Change email", kind: .text) { [weak self] in self?.show(.email, animated: true) }
        let filler = UIView()
        filler.setContentHuggingPriority(.init(1), for: .horizontal)
        let row = UIStackView([resendButton, filler, change], axis: .horizontal, spacing: 8, alignment: .center)

        verifyButton.accessibilityIdentifier = "SHP-03-verify"
        verifyButton.addAction(UIAction { [weak self] _ in self?.show(.newPassword, animated: true) }, for: .primaryActionTriggered)

        let step = scrollingStep([header("Check your\ninbox.", codeText), codeHolder, row, verifyButton])
        (row.superview as? UIStackView)?.setCustomSpacing(16, after: codeHolder)
        (row.superview as? UIStackView)?.setCustomSpacing(8, after: row)
        UKShopStyle.onThemeChange(of: codeHolder) { [weak self] _ in self?.updateCode() }
        updateCode()
        return step
    }

    @objc private func focusCode() {
        codeField.becomeFirstResponder()
    }

    private var digits: [Character] {
        Array((codeField.text ?? "").filter(\.isNumber).prefix(6))
    }

    private func updateCode() {
        let digits = digits
        let focused = codeField.isFirstResponder
        for (index, box) in codeBoxes.enumerated() {
            codeDigits[index].text = index < digits.count ? String(digits[index]) : ""
            let active = focused && index == min(digits.count, 5)
            box.layer.borderColor = (active ? UKTheme.accent : UKTheme.outline).resolvedColor(with: box.traitCollection).cgColor
            box.layer.borderWidth = active ? 2 : 1
        }
        verifyButton.isEnabled = digits.count == 6
    }

    /// The countdown: one second at a time, started again when it is set back to 30.
    private func startCountdown() {
        countdown?.cancel()
        updateResend()
        guard secondsLeft > 0 else { return }
        countdown = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled, let self else { return }
                self.secondsLeft -= 1
                self.updateResend()
                if self.secondsLeft <= 0 { return }
            }
        }
    }

    private func updateResend() {
        resendButton.title = secondsLeft > 0 ? "Resend in 0:" + String(format: "%02d", secondsLeft) : "Resend code"
        resendButton.isEnabled = secondsLeft <= 0
    }

    // MARK: Step 3, the new password

    private func newPasswordStep() -> UIView {
        let label = UKLabel("NEW PASSWORD", style: .labelMedium, color: UKTheme.onSurfaceVariant)
        newPasswordField.placeholder = "New password"
        newPasswordField.isSecureTextEntry = true
        newPasswordField.textContentType = .newPassword
        newPasswordField.autocapitalizationType = .none
        newPasswordField.autocorrectionType = .no
        newPasswordField.returnKeyType = .done
        newPasswordField.font = AppTextStyle.headlineSmall.uiFont
        newPasswordField.adjustsFontForContentSizeCategory = true
        newPasswordField.textColor = UKTheme.onSurface
        newPasswordField.delegate = self
        newPasswordField.accessibilityIdentifier = "SHP-03-new-password"
        newPasswordField.addAction(UIAction { [weak self] _ in self?.updatePassword() }, for: .editingChanged)
        let eye = UKShopEyeButton(for: newPasswordField, id: "SHP-03-password-toggle")
        let fieldRow = UIStackView([newPasswordField, eye], axis: .horizontal, spacing: 8, alignment: .center)
        let fieldHolder = UKPaddingView(fieldRow, insets: NSDirectionalEdgeInsets(top: 12, leading: 0, bottom: 12, trailing: 0))
        passwordLine.translatesAutoresizingMaskIntoConstraints = false
        passwordLine.heightAnchor.constraint(equalToConstant: 2).isActive = true
        saveButton.accessibilityIdentifier = "SHP-03-save"
        saveButton.addAction(UIAction { [weak self] _ in self?.show(.done, animated: true) }, for: .primaryActionTriggered)
        let intro = UKLabel("Use at least 8 characters. You'll use it next time you log in.", style: .bodyLarge, color: UKTheme.onSurfaceVariant)
        let step = scrollingStep([header("Set a new\npassword.", intro), label, fieldHolder, passwordLine, passwordCount, saveButton])
        (label.superview as? UIStackView)?.setCustomSpacing(8, after: passwordLine)
        (label.superview as? UIStackView)?.setCustomSpacing(24, after: passwordCount)
        updatePassword()
        return step
    }

    private func updatePassword() {
        let count = newPasswordField.text?.count ?? 0
        passwordLine.backgroundColor = count < 8 ? UKTheme.outline : UKTheme.accent
        passwordCount.text = "\(count) characters"
        saveButton.isEnabled = count >= 8
    }

    // MARK: Done

    private func doneStep() -> UIView {
        let check = UIImageView(image: UIImage(systemName: "checkmark.circle.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 88)))
        check.tintColor = UKTheme.accent
        check.contentMode = .center
        check.isAccessibilityElement = false
        let title = UKLabel("Password changed.", style: .headlineMedium)
        title.textAlignment = .center
        let text = UKLabel("You can log in with your new password now.", style: .bodyLarge, color: UKTheme.onSurfaceVariant)
        text.textAlignment = .center
        let back = UKShopButton("Back to log in") { [weak self] in
            self?.navigationController?.popToRootViewController(animated: true)
        }
        back.accessibilityIdentifier = "SHP-03-back-to-login"
        back.widthAnchor.constraint(equalToConstant: 220).isActive = true
        let stack = UIStackView([check, title, text, back], spacing: 0, alignment: .center)
        stack.setCustomSpacing(24, after: check)
        stack.setCustomSpacing(8, after: title)
        stack.setCustomSpacing(32, after: text)
        stack.accessibilityIdentifier = "SHP-03-done"
        let holder = UIView()
        holder.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: holder.topAnchor, constant: 64),
            stack.leadingAnchor.constraint(equalTo: holder.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: holder.trailingAnchor, constant: -24),
        ])
        return holder
    }
}
