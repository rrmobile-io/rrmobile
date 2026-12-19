import SwiftUI

/// SHP-02: sign-up.
///
/// A demo screen: nothing is sent anywhere. For a recorder it has two password fields that
/// must always be masked, a field that grows with its text, a date picker in a sheet, and a
/// checkbox with three states.
struct SignUpScreen: View {
    let onSignedUp: () -> Void

    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var passwordVisible = false
    @State private var confirm = ""
    @State private var birthDate: Date?
    @State private var notes = ""
    @State private var terms = false
    @State private var news = false
    @State private var showErrors = false
    @State private var loading = false
    @State private var datePickerShown = false
    @FocusState private var focus: Field?

    private enum Field: Hashable {
        case name, email, password, confirm, notes
    }

    private static let maxNotes = 160

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Create your\naccount.")
                    .appFont(.displaySmall)
                Text("Save your sizes, track orders and get early access to new drops.")
                    .appFont(.bodyLarge)
                    .foregroundStyle(Theme.onSurfaceVariant)
                    .padding(.top, 8)
                    .padding(.bottom, 24)

                VStack(alignment: .leading, spacing: 12) {
                    nameField
                    emailField
                    passwordField
                    confirmField
                    birthDateField
                    notesField
                }

                agreements
                    .padding(.top, 12)

                Button(action: submit) {
                    if loading {
                        ProgressView()
                            .tint(Theme.onPrimary)
                    } else {
                        Text("Create account")
                    }
                }
                .buttonStyle(ShopPrimaryButtonStyle())
                .disabled(loading)
                .padding(.top, 16)
                .accessibilityIdentifier("SHP-02-submit")

                Text("Demo screen. Nothing is sent anywhere.")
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
        .toolbar { SettingsToolbarButton() }
        .sheet(isPresented: $datePickerShown) {
            BirthDateSheet(date: $birthDate)
                .appEnvironment()
        }
        .accessibilityIdentifier("SHP-02")
        .screenName("shop/sign-up")
    }

    // MARK: Fields

    private var nameField: some View {
        ShopField(label: "Full name", error: error(name.trimmingCharacters(in: .whitespaces).isEmpty, "Enter your name"), isFocused: focus == .name) {
            TextField("Full name", text: $name)
                .textContentType(.name)
                .textInputAutocapitalization(.words)
                .submitLabel(.next)
                .focused($focus, equals: .name)
                .onSubmit { focus = .email }
                .accessibilityIdentifier("SHP-02-name")
        }
    }

    private var emailField: some View {
        ShopField(label: "Email", error: error(!email.contains("@"), "Enter a valid email address"), isFocused: focus == .email) {
            TextField("Email", text: $email, prompt: Text(verbatim: "you@example.com"))
                .keyboardType(.emailAddress)
                .textContentType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.next)
                .focused($focus, equals: .email)
                .onSubmit { focus = .password }
                .accessibilityIdentifier("SHP-02-email")
        }
    }

    private var passwordField: some View {
        VStack(alignment: .leading, spacing: 6) {
            ShopField(label: "Password", error: error(password.count < 8, "Use at least 8 characters"), isFocused: focus == .password) {
                PasswordInput(title: "Password", text: $password, visible: passwordVisible)
                    .textContentType(.newPassword)
                    .submitLabel(.next)
                    .focused($focus, equals: .password)
                    .onSubmit { focus = .confirm }
                    .accessibilityIdentifier("SHP-02-password")
            } trailing: {
                PasswordEyeButton(visible: $passwordVisible, tag: "SHP-02-password-toggle") {
                    if focus == .password {
                        Task { focus = .password }
                    }
                }
            }
            PasswordStrengthMeter(password: password)
        }
    }

    private var confirmField: some View {
        ShopField(label: "Confirm password", error: error(confirm != password, "The passwords do not match"), isFocused: focus == .confirm) {
            SecureField("Confirm password", text: $confirm)
                .textContentType(.newPassword)
                .submitLabel(.done)
                .focused($focus, equals: .confirm)
                .accessibilityIdentifier("SHP-02-confirm")
        }
    }

    private var birthDateField: some View {
        Button {
            focus = nil
            datePickerShown = true
        } label: {
            ShopField(label: "Date of birth", error: error(birthDate == nil, "Choose your date of birth")) {
                Text(birthDate.map(Self.dateFormatter.string(from:)) ?? "Choose a date")
                    .foregroundStyle(birthDate == nil ? Theme.onSurfaceVariant.opacity(0.6) : Theme.onSurface)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } trailing: {
                Image(systemName: "calendar")
                    .foregroundStyle(Theme.onSurfaceVariant)
                    .frame(width: 44, height: 44)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens the calendar")
        .accessibilityIdentifier("SHP-02-birth-date")
    }

    private var notesField: some View {
        VStack(alignment: .trailing, spacing: 4) {
            ShopField(label: "Style notes (optional)", isFocused: focus == .notes) {
                // A field that grows from two to six lines (catalog row INP-03).
                TextField("Style notes", text: $notes, prompt: Text("Colours you love, fits you avoid…"), axis: .vertical)
                    .lineLimit(2...6)
                    .textInputAutocapitalization(.sentences)
                    .focused($focus, equals: .notes)
                    .onChange(of: notes) {
                        if notes.count > Self.maxNotes {
                            notes = String(notes.prefix(Self.maxNotes))
                        }
                    }
                    .accessibilityIdentifier("SHP-02-notes")
            }
            Text("\(notes.count) / \(Self.maxNotes)")
                .appFont(.bodySmall)
                .foregroundStyle(Theme.onSurfaceVariant)
                .padding(.horizontal, 16)
        }
    }

    // MARK: Agreements

    private var agreements: some View {
        VStack(alignment: .leading, spacing: 0) {
            TriStateCheckbox(state: terms && news ? .on : (terms || news ? .mixed : .off)) {
                let all = !(terms && news)
                terms = all
                news = all
            } label: {
                Text("Agree to all")
                    .appFont(.titleSmall)
            }
            .accessibilityIdentifier("SHP-02-agree-all")

            VStack(alignment: .leading, spacing: 0) {
                Toggle(isOn: $terms) {
                    Text("I accept the terms and privacy notice")
                        .appFont(.bodyMedium)
                }
                .accessibilityIdentifier("SHP-02-terms")
                if showErrors, !terms {
                    Text("Accept the terms to continue")
                        .appFont(.bodySmall)
                        .foregroundStyle(Theme.error)
                        .padding(.leading, 34)
                        .padding(.bottom, 4)
                }
                Toggle(isOn: $news) {
                    Text("Email me about new drops")
                        .appFont(.bodyMedium)
                }
                .accessibilityIdentifier("SHP-02-news")
                Toggle(isOn: .constant(false)) {
                    Text("Join the members' club (opens soon)")
                        .appFont(.bodyMedium)
                        .foregroundStyle(Theme.onSurfaceVariant)
                }
                .disabled(true)
                .opacity(0.6)
                .accessibilityIdentifier("SHP-02-club")
            }
            .toggleStyle(CheckboxToggleStyle())
            .padding(.leading, 28)
        }
    }

    // MARK: Logic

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
            && terms
    }

    private func submit() {
        focus = nil
        showErrors = true
        guard valid else { return }
        loading = true
        Task {
            try? await Task.sleep(for: .milliseconds(1200))
            loading = false
            onSignedUp()
        }
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "d MMMM yyyy"
        return formatter
    }()
}

/// How strong a password is, as a bar and a word.
private struct PasswordStrengthMeter: View {
    let password: String

    /// One point each for: eight characters, a digit, both cases, a symbol.
    private var score: Int {
        var score = 0
        if password.count >= 8 { score += 1 }
        if password.contains(where: \.isNumber) { score += 1 }
        if password.contains(where: \.isUppercase), password.contains(where: \.isLowercase) { score += 1 }
        if password.contains(where: { !$0.isLetter && !$0.isNumber }) { score += 1 }
        return score
    }

    private var label: String {
        if password.isEmpty { return "" }
        switch score {
        case ...1: return "Weak"
        case 2: return "Fair"
        case 3: return "Good"
        default: return "Strong"
        }
    }

    private var color: Color {
        switch score {
        case ...1: Theme.error
        case 2: Theme.accent
        default: Theme.primary
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            ProgressView(value: password.isEmpty ? 0 : Double(score) / 4)
                .tint(color)
                .animation(.easeOut(duration: 0.2), value: score)
                .accessibilityLabel("Password strength")
                .accessibilityValue(label.isEmpty ? "None" : label)
                .accessibilityIdentifier("SHP-02-strength")
            Text(label)
                .appFont(.labelMedium)
                .foregroundStyle(Theme.onSurfaceVariant)
                .frame(width: 52, alignment: .leading)
        }
        .padding(.horizontal, 4)
    }
}

/// A checkbox with a third state for "some of them" (catalog row SEL-02).
private struct TriStateCheckbox<Label: View>: View {
    enum CheckState {
        case off, mixed, on
    }

    let state: CheckState
    let action: () -> Void
    @ViewBuilder var label: Label

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(state == .off ? Color.clear : Theme.primary)
                    .overlay {
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .strokeBorder(state == .off ? Theme.outline : Theme.primary, lineWidth: 2)
                    }
                    .overlay {
                        if state != .off {
                            Image(systemName: state == .on ? "checkmark" : "minus")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(Theme.onPrimary)
                        }
                    }
                    .frame(width: 22, height: 22)
                label
            }
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(state == .on ? "All" : (state == .mixed ? "Some" : "None"))
    }
}

/// The date of birth, chosen on a calendar in a sheet (catalog row SEL-05).
private struct BirthDateSheet: View {
    @Binding var date: Date?
    @Environment(\.dismiss) private var dismiss
    @State private var draft: Date

    /// Born between 1926 and 2012.
    private static let range: ClosedRange<Date> = {
        let calendar = Calendar(identifier: .gregorian)
        let first = calendar.date(from: DateComponents(year: 1926, month: 1, day: 1)) ?? .distantPast
        let last = calendar.date(from: DateComponents(year: 2012, month: 12, day: 31)) ?? .now
        return first...last
    }()

    init(date: Binding<Date?>) {
        _date = date
        let start = Calendar(identifier: .gregorian).date(from: DateComponents(year: 2000, month: 1, day: 1)) ?? .now
        _draft = State(initialValue: date.wrappedValue ?? start)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                DatePicker("Date of birth", selection: $draft, in: Self.range, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .padding(.horizontal, 16)
                    .accessibilityIdentifier("SHP-02-date-picker")
            }
            .background(Theme.background)
            .navigationTitle("Date of birth")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("OK") {
                        date = draft
                        dismiss()
                    }
                    .accessibilityIdentifier("SHP-02-date-picker-ok")
                }
            }
        }
        .presentationDetents([.fraction(0.7), .large])
    }
}
