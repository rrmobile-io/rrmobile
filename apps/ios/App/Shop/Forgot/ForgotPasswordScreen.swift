import SwiftUI

/// SHP-03: forgot password, in three steps and a success state.
///
/// A demo screen: any six digits are accepted as the code. For a recorder it has a one-time
/// code typed into one hidden field and drawn as six boxes, a countdown that changes every
/// second, a new password that must be masked, and a transition between steps.
struct ForgotPasswordScreen: View {
    /// Leaves the flow, back to the login screen.
    let onDone: () -> Void

    private enum Step: Int {
        case email = 1, code, newPassword, done
    }

    @State private var step = Step.email
    @State private var goingForward = true
    @State private var email = ""
    @State private var emailError: String?
    @State private var code = ""
    @State private var secondsLeft = 30
    @State private var newPassword = ""
    @State private var passwordVisible = false
    @FocusState private var focus: Field?

    private enum Field: Hashable {
        case email, code, newPassword
    }

    var body: some View {
        VStack(spacing: 0) {
            if step != .done {
                ProgressView(value: Double(step.rawValue) / 3)
                    .tint(Theme.primary)
                    .padding(.horizontal, 24)
                    .animation(.easeInOut(duration: 0.3), value: step)
                    .accessibilityLabel("Step \(step.rawValue) of 3")
                    .accessibilityIdentifier("SHP-03-progress")
            }
            ZStack {
                switch step {
                case .email:
                    emailStep.transition(stepTransition)
                case .code:
                    codeStep.transition(stepTransition)
                case .newPassword:
                    newPasswordStep.transition(stepTransition)
                case .done:
                    doneStep.transition(.scale(scale: 0.9).combined(with: .opacity))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.onSurface)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { SettingsToolbarButton() }
        .accessibilityIdentifier("SHP-03")
        .screenName("shop/forgot-password")
    }

    /// A step slides in from the side it comes from, and the old one leaves the other way.
    private var stepTransition: AnyTransition {
        .asymmetric(
            insertion: .move(edge: goingForward ? .trailing : .leading).combined(with: .opacity),
            removal: .move(edge: goingForward ? .leading : .trailing).combined(with: .opacity)
        )
    }

    private func go(to next: Step) {
        goingForward = next.rawValue > step.rawValue
        focus = nil
        withAnimation(.easeInOut(duration: 0.3)) {
            step = next
        }
    }

    private func header(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .appFont(.displaySmall)
            Text(text)
                .appFont(.bodyLarge)
                .foregroundStyle(Theme.onSurfaceVariant)
        }
        .padding(.top, 24)
        .padding(.bottom, 28)
    }

    // MARK: Step 1, the email

    private var emailStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header("Forgot your\npassword?", "Enter the email you signed up with and we'll send you a six-digit code.")
                ShopField(label: "Email", error: emailError, isFocused: focus == .email) {
                    TextField("Email", text: $email, prompt: Text(verbatim: "you@example.com"))
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                        .focused($focus, equals: .email)
                        .onSubmit(sendCode)
                        .onChange(of: email) { emailError = nil }
                        .accessibilityIdentifier("SHP-03-email")
                }
                Button("Send code", action: sendCode)
                    .buttonStyle(ShopPrimaryButtonStyle())
                    .padding(.top, 16)
                    .accessibilityIdentifier("SHP-03-send")
            }
            .padding(.horizontal, 24)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private func sendCode() {
        guard email.contains("@") else {
            emailError = "Enter a valid email address"
            return
        }
        secondsLeft = 30
        go(to: .code)
    }

    // MARK: Step 2, the code

    private var codeStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header("Check your\ninbox.", "We sent a code to \(email). Demo screen: any six digits work.")
                codeField
                HStack {
                    Button(secondsLeft > 0 ? "Resend in 0:" + String(format: "%02d", secondsLeft) : "Resend code") {
                        secondsLeft = 30
                    }
                    .disabled(secondsLeft > 0)
                    .opacity(secondsLeft > 0 ? 0.5 : 1)
                    .monospacedDigit()
                    .accessibilityIdentifier("SHP-03-resend")
                    Spacer()
                    Button("Change email") { go(to: .email) }
                }
                .buttonStyle(ShopTextButtonStyle())
                .padding(.top, 16)
                Button("Verify") { go(to: .newPassword) }
                    .buttonStyle(ShopPrimaryButtonStyle())
                    .disabled(code.count != 6)
                    .padding(.top, 8)
                    .accessibilityIdentifier("SHP-03-verify")
            }
            .padding(.horizontal, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        // The countdown: one second at a time, restarted when it is set back to 30.
        .task(id: secondsLeft) {
            guard secondsLeft > 0 else { return }
            try? await Task.sleep(for: .seconds(1))
            if !Task.isCancelled {
                secondsLeft -= 1
            }
        }
    }

    /// Six boxes drawn over one text field. The field takes the typing and the code that iOS
    /// offers from a message; the boxes show it (catalog row INP-10).
    private var codeField: some View {
        HStack(spacing: 8) {
            ForEach(0..<6, id: \.self) { index in
                let digit = index < code.count ? String(Array(code)[index]) : ""
                let active = focus == .code && index == min(code.count, 5)
                RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                    .strokeBorder(active ? Theme.accent : Theme.outline, lineWidth: active ? 2 : 1)
                    .aspectRatio(0.85, contentMode: .fit)
                    .overlay {
                        Text(digit)
                            .appFont(.headlineMedium)
                    }
            }
        }
        .background {
            // No title: it would show through the boxes as a placeholder.
            TextField("", text: $code)
                .accessibilityLabel("Six-digit code")
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
                .focused($focus, equals: .code)
                .foregroundStyle(.clear)
                .tint(.clear)
                .onChange(of: code) {
                    let digits = String(code.filter(\.isNumber).prefix(6))
                    if digits != code {
                        code = digits
                    }
                }
                .accessibilityIdentifier("SHP-03-code")
        }
        .contentShape(Rectangle())
        .onTapGesture { focus = .code }
    }

    // MARK: Step 3, the new password

    private var newPasswordStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header("Set a new\npassword.", "Use at least 8 characters. You'll use it next time you log in.")
                Text("NEW PASSWORD")
                    .appFont(.labelMedium)
                    .foregroundStyle(Theme.onSurfaceVariant)
                HStack {
                    PasswordInput(title: "New password", text: $newPassword, visible: passwordVisible)
                        .appFont(.headlineSmall)
                        .textContentType(.newPassword)
                        .submitLabel(.done)
                        .focused($focus, equals: .newPassword)
                        .padding(.vertical, 12)
                        .accessibilityIdentifier("SHP-03-new-password")
                    PasswordEyeButton(visible: $passwordVisible, tag: "SHP-03-password-toggle") {
                        if focus == .newPassword {
                            Task { focus = .newPassword }
                        }
                    }
                }
                Rectangle()
                    .fill(newPassword.count < 8 ? Theme.outline : Theme.accent)
                    .frame(height: 2)
                Text("\(newPassword.count) characters")
                    .appFont(.bodySmall)
                    .foregroundStyle(Theme.onSurfaceVariant)
                    .padding(.top, 8)
                Button("Save password") { go(to: .done) }
                    .buttonStyle(ShopPrimaryButtonStyle())
                    .disabled(newPassword.count < 8)
                    .padding(.top, 24)
                    .accessibilityIdentifier("SHP-03-save")
            }
            .padding(.horizontal, 24)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    // MARK: Done

    private var doneStep: some View {
        VStack(spacing: 0) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 88))
                .foregroundStyle(Theme.accent)
                .accessibilityHidden(true)
            Text("Password changed.")
                .appFont(.headlineMedium)
                .padding(.top, 24)
            Text("You can log in with your new password now.")
                .appFont(.bodyLarge)
                .foregroundStyle(Theme.onSurfaceVariant)
                .multilineTextAlignment(.center)
                .padding(.top, 8)
            Button("Back to log in", action: onDone)
                .buttonStyle(ShopPrimaryButtonStyle())
                .frame(width: 220)
                .padding(.top, 32)
                .accessibilityIdentifier("SHP-03-back-to-login")
        }
        .padding(.top, 64)
        .padding(.horizontal, 24)
        .accessibilityIdentifier("SHP-03-done")
    }
}
