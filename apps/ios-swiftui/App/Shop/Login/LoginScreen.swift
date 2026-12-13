import SwiftUI

/// SHP-01: shop login.
///
/// A demo screen: any email and a password of six characters or more "logs in".
/// Nothing is sent anywhere. What a recorder must get right here is masking:
/// the password is always masked, and the email is typed input.
///
/// The password is a `SecureField` that is swapped for a `TextField` while it is shown
/// (catalog row INP-08), which is how most iOS apps build a show and hide button.
struct LoginScreen: View {
    let onLoggedIn: () -> Void
    let onContinueAsGuest: () -> Void
    let onSignUp: () -> Void
    let onForgotPassword: () -> Void

    @Environment(AppRouter.self) private var router

    @State private var email = ""
    @State private var password = ""
    @State private var passwordVisible = false
    @State private var rememberMe = true
    @State private var emailError: String?
    @State private var passwordError: String?
    @State private var loading = false
    @FocusState private var focus: Field?

    private enum Field: Hashable {
        case email, password
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ShopWordmark()
                Text("Welcome\nback.")
                    .appFont(.displayMedium)
                    .padding(.top, 32)
                Text("Log in to see your orders, saved sizes and wishlist.")
                    .appFont(.bodyLarge)
                    .foregroundStyle(Theme.onSurfaceVariant)
                    .padding(.top, 12)

                emailField
                    .padding(.top, 32)
                passwordField
                    .padding(.top, 12)

                HStack {
                    Toggle(isOn: $rememberMe) {
                        Text("Remember me")
                            .appFont(.bodyMedium)
                    }
                    .toggleStyle(CheckboxToggleStyle())
                    .accessibilityIdentifier("SHP-01-remember")
                    Spacer()
                    Button("Forgot password?", action: onForgotPassword)
                        .buttonStyle(ShopTextButtonStyle())
                        .accessibilityIdentifier("SHP-01-forgot")
                }
                .padding(.top, 4)

                Button(action: submit) {
                    if loading {
                        ProgressView()
                            .tint(Theme.onPrimary)
                    } else {
                        Text("Log in")
                    }
                }
                .buttonStyle(ShopPrimaryButtonStyle())
                .disabled(loading)
                .padding(.top, 12)
                .accessibilityIdentifier("SHP-01-submit")

                LabeledDivider(text: "or")
                    .padding(.vertical, 20)

                Button("Continue as guest", action: onContinueAsGuest)
                    .buttonStyle(ShopOutlinedButtonStyle())
                    .disabled(loading)
                    .accessibilityIdentifier("SHP-01-guest")

                HStack(spacing: 4) {
                    Text("New here?")
                        .appFont(.bodyMedium)
                        .foregroundStyle(Theme.onSurfaceVariant)
                    Button("Create an account", action: onSignUp)
                        .buttonStyle(ShopTextButtonStyle())
                        .accessibilityIdentifier("SHP-01-sign-up")
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 12)

                Text("Demo screen. Any email and a password of 6 or more characters work. Nothing is sent anywhere.")
                    .appFont(.bodySmall)
                    .foregroundStyle(Theme.onSurfaceVariant)
                    .padding(.top, 8)
                    .padding(.bottom, 24)
            }
            .padding(.horizontal, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.background)
        .foregroundStyle(Theme.onSurface)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    router.openHome()
                } label: {
                    Image(systemName: "chevron.backward")
                }
                .accessibilityLabel("Back to the home screen")
                .accessibilityIdentifier("SHP-01-back")
            }
            SettingsToolbarButton()
        }
        .accessibilityIdentifier("SHP-01")
        .screenName("shop/login")
    }

    private var emailField: some View {
        ShopField(label: "Email", error: emailError, isFocused: focus == .email) {
            // Verbatim: a string literal would be read as Markdown and turn the address into a link.
            TextField("Email", text: $email, prompt: Text(verbatim: "you@example.com"))
                .keyboardType(.emailAddress)
                .textContentType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.next)
                .focused($focus, equals: .email)
                .onSubmit { focus = .password }
                .onChange(of: email) { emailError = nil }
                .accessibilityIdentifier("SHP-01-email")
        }
    }

    private var passwordField: some View {
        ShopField(label: "Password", error: passwordError, isFocused: focus == .password) {
            Group {
                if passwordVisible {
                    TextField("Password", text: $password)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } else {
                    SecureField("Password", text: $password)
                }
            }
            .textContentType(.password)
            .submitLabel(.done)
            .focused($focus, equals: .password)
            .onSubmit(submit)
            .onChange(of: password) { passwordError = nil }
            .accessibilityIdentifier("SHP-01-password")
        } trailing: {
            Button {
                let wasFocused = focus == .password
                passwordVisible.toggle()
                // The field is replaced by another one, so the focus has to be given again.
                if wasFocused {
                    Task { focus = .password }
                }
            } label: {
                Image(systemName: passwordVisible ? "eye.slash" : "eye")
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(Theme.onSurfaceVariant)
            .accessibilityLabel(passwordVisible ? "Hide password" : "Show password")
            .accessibilityIdentifier("SHP-01-password-toggle")
        }
    }

    private func submit() {
        focus = nil
        emailError = email.contains("@") ? nil : "Enter a valid email address"
        passwordError = password.count >= 6 ? nil : "Use at least 6 characters"
        guard emailError == nil, passwordError == nil else { return }
        loading = true
        Task {
            try? await Task.sleep(for: .milliseconds(900))
            loading = false
            onLoggedIn()
        }
    }
}
