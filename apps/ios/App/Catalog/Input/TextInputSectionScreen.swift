import SwiftUI

/// Catalog section INP: every way SwiftUI takes typed text.
/// Rows INP-01 to INP-13 are shared with Android; INP-51 to INP-53 exist in SwiftUI only.
/// Every value in a field is made up.
struct TextInputSectionScreen: View {
    var body: some View {
        SectionPage(title: "Text input", code: "INP") {
            PlainFields()
            FormattedFields()
            SecureFields()
            DecoratedFields()
            KeyboardsAndSubmitKeys()
            MultiLineField()
            ShownAndHiddenPassword()
            ContentTypes()
            KeywordCases()
            FocusAndSelection()
            SearchFields()
            SearchWithSuggestions()
            TextEditors()
            KeyboardToolbar()
            SystemTextServices()
        }
    }
}

// MARK: - INP-01

private struct PlainFields: View {
    @State private var name = ""
    @State private var plain = "Plain style"
    @State private var rounded = "Rounded border"
    @State private var city = "Brightwater"
    @State private var email = "robin.ashby@example.com"
    @State private var phone = "+1 555 0142"

    var body: some View {
        Element(id: "INP-01", title: "TextField") {
            Caption("A title and a prompt")
            TextField("Full name", text: $name, prompt: Text("Robin Ashby"))
                .accessibilityIdentifier("INP-01-prompt")
            Caption("textFieldStyle: plain")
            TextField("Plain", text: $plain)
                .textFieldStyle(.plain)
            Caption("textFieldStyle: roundedBorder")
            TextField("Rounded", text: $rounded)
                .textFieldStyle(.roundedBorder)
            Caption("In a LabeledContent")
            LabeledContent("City") {
                TextField("City", text: $city)
                    .multilineTextAlignment(.trailing)
            }
            Caption("In a Form")
            Embedded(height: 124) {
                Form {
                    TextField("Email", text: $email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                    TextField("Phone", text: $phone)
                        .keyboardType(.phonePad)
                }
            }
            Caption("Disabled")
            TextField("Disabled", text: .constant("Cannot be changed"))
                .textFieldStyle(.roundedBorder)
                .disabled(true)
        }
    }
}

// MARK: - INP-03

private struct FormattedFields: View {
    @State private var quantity = 12_500
    @State private var price = 129.5
    @State private var date = Date(timeIntervalSince1970: 1_797_000_000)

    var body: some View {
        Element(
            id: "INP-03",
            title: "TextField with a format",
            note: "The field shows formatted text and stores a number or a date. The value is read again when the field is left or return is pressed."
        ) {
            Caption("A number")
            TextField("Quantity", value: $quantity, format: .number)
                .textFieldStyle(.roundedBorder)
                .keyboardType(.numbersAndPunctuation)
            Readout("stored: \(String(quantity))")
            Caption("A currency")
            TextField("Price", value: $price, format: .currency(code: "USD"))
                .textFieldStyle(.roundedBorder)
                .keyboardType(.numbersAndPunctuation)
            Readout("stored: \(String(price))")
            Caption("A date")
            TextField("Date", value: $date, format: .dateTime.day().month().year())
                .textFieldStyle(.roundedBorder)
            Readout("stored: \(String(Int(date.timeIntervalSince1970))) seconds since 1970")
        }
    }
}

// MARK: - INP-04

private struct SecureFields: View {
    @State private var empty = ""
    @State private var filled = "demo-passphrase"
    @State private var focusable = "demo-passphrase"
    @FocusState private var focused: Bool

    var body: some View {
        Element(id: "INP-04", title: "SecureField") {
            Caption("Empty")
            SecureField("Password", text: $empty)
                .textFieldStyle(.roundedBorder)
            Caption("Filled")
            SecureField("Password", text: $filled)
                .textFieldStyle(.roundedBorder)
            Caption("Focused, when the button is tapped")
            SecureField("Password", text: $focusable)
                .textFieldStyle(.roundedBorder)
                .focused($focused)
                .accessibilityIdentifier("INP-04-focusable")
            Button(focused ? "Take the focus away" : "Focus the field") {
                focused.toggle()
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("INP-04-focus")
        }
    }
}

// MARK: - INP-05

/// A field style of the app's own: a line under the text and an icon before it.
///
/// `TextFieldStyle` has no public requirement to implement. `_body` is the one SwiftUI
/// calls; apps have relied on it since iOS 13 and it is the only way to write such a style.
private struct UnderlinedFieldStyle: TextFieldStyle {
    let symbol: String

    func _body(configuration: TextField<Self._Label>) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .foregroundStyle(Theme.onSurfaceVariant)
            configuration
        }
        .padding(.vertical, 10)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Theme.outline)
                .frame(height: 1)
        }
    }
}

private struct DecoratedFields: View {
    @State private var framed = ""
    @State private var styled = ""
    @FocusState private var framedFocused: Bool

    var body: some View {
        Element(id: "INP-05", title: "A field with its own decoration") {
            Caption("A plain field in a frame the app draws")
            VStack(alignment: .leading, spacing: 2) {
                Text("Email")
                    .appFont(.labelSmall)
                    .foregroundStyle(Theme.onSurfaceVariant)
                TextField("Email", text: $framed, prompt: Text(verbatim: "you@example.com"))
                    .textFieldStyle(.plain)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .focused($framedFocused)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .overlay {
                RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                    .strokeBorder(framedFocused ? Theme.primary : Theme.outline, lineWidth: framedFocused ? 2 : 1)
            }
            Caption("A custom TextFieldStyle")
            TextField("Search the shop", text: $styled)
                .textFieldStyle(UnderlinedFieldStyle(symbol: "magnifyingglass"))
        }
    }
}

// MARK: - INP-06

private struct KeyboardsAndSubmitKeys: View {
    @State private var texts: [String: String] = [:]
    @State private var submitted = "nothing yet"

    private let keyboards: [(String, UIKeyboardType)] = [
        ("default", .default), ("asciiCapable", .asciiCapable),
        ("numbersAndPunctuation", .numbersAndPunctuation), ("URL", .URL),
        ("numberPad", .numberPad), ("phonePad", .phonePad),
        ("namePhonePad", .namePhonePad), ("emailAddress", .emailAddress),
        ("decimalPad", .decimalPad), ("twitter", .twitter),
        ("webSearch", .webSearch), ("asciiCapableNumberPad", .asciiCapableNumberPad),
    ]

    private let submitLabels: [(String, SubmitLabel)] = [
        ("done", .done), ("go", .go), ("send", .send), ("join", .join), ("route", .route),
        ("search", .search), ("return", .return), ("next", .next), ("continue", .continue),
    ]

    private let capitals: [(String, TextInputAutocapitalization)] = [
        ("never", .never), ("words", .words), ("sentences", .sentences), ("characters", .characters),
    ]

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible())]

    var body: some View {
        Element(
            id: "INP-06",
            title: "Keyboard types and submit keys",
            note: "Each field's prompt names the value it was given. A number pad has no return key: scroll the page to put it away."
        ) {
            Caption("keyboardType")
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(keyboards, id: \.0) { name, type in
                    field(name, key: "keyboard-\(name)")
                        .keyboardType(type)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            }
            Caption("submitLabel, with onSubmit")
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(submitLabels, id: \.0) { name, label in
                    field(name, key: "submit-\(name)")
                        .submitLabel(label)
                        .onSubmit { submitted = name }
                }
            }
            Readout("onSubmit ran for: \(submitted)")
            Caption("textInputAutocapitalization")
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(capitals, id: \.0) { name, capitalization in
                    field(name, key: "capitals-\(name)")
                        .textInputAutocapitalization(capitalization)
                }
            }
            Caption("autocorrectionDisabled")
            field("no corrections", key: "no-autocorrection")
                .autocorrectionDisabled()
        }
    }

    private func field(_ name: String, key: String) -> some View {
        TextField(name, text: Binding(get: { texts[key, default: ""] }, set: { texts[key] = $0 }))
            .textFieldStyle(.roundedBorder)
            .font(.footnote)
            .accessibilityIdentifier("INP-06-\(key)")
    }
}

// MARK: - INP-07

private struct MultiLineField: View {
    @State private var note = "Leave the parcel with the neighbour at number 29 if nobody answers."
    private let limit = 200

    var body: some View {
        Element(
            id: "INP-07",
            title: "Multi-line input",
            note: "The field starts at two lines and grows to five as text is added."
        ) {
            TextField("Delivery note", text: $note, axis: .vertical)
                .lineLimit(2...5)
                .textFieldStyle(.roundedBorder)
                .accessibilityIdentifier("INP-07-field")
            Text("\(note.count) / \(limit)")
                .appFont(.bodySmall)
                .monospacedDigit()
                .foregroundStyle(note.count > limit ? Theme.error : Theme.onSurfaceVariant)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }
}

// MARK: - INP-08

private struct ShownAndHiddenPassword: View {
    @State private var password = "demo-passphrase"
    @State private var shown = false
    @State private var card = ""

    /// The typed digits in groups of four: "4242 4242 42".
    private var grouped: String {
        let digits = Array(card.filter(\.isNumber).prefix(16))
        return stride(from: 0, to: digits.count, by: 4)
            .map { String(digits[$0..<min($0 + 4, digits.count)]) }
            .joined(separator: " ")
    }

    var body: some View {
        Element(
            id: "INP-08",
            title: "Shown and hidden password",
            note: "The card number is grouped beside the field, not in it: on iOS 26 a field whose text the app changes while the user types can lose the keys that follow."
        ) {
            Caption("A SecureField swapped for a TextField")
            HStack {
                Group {
                    if shown {
                        TextField("Password", text: $password)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    } else {
                        SecureField("Password", text: $password)
                    }
                }
                .textContentType(.password)
                .accessibilityIdentifier("INP-08-password")
                Button {
                    shown.toggle()
                } label: {
                    Image(systemName: shown ? "eye.slash" : "eye")
                }
                .accessibilityLabel(shown ? "Hide the password" : "Show the password")
                .accessibilityIdentifier("INP-08-eye")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .overlay {
                RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                    .strokeBorder(Theme.outline)
            }
            Caption("A card number, grouped while it is typed")
            TextField("Card number", text: $card, prompt: Text(verbatim: "4242424242424242"))
                .textFieldStyle(.roundedBorder)
                .keyboardType(.numberPad)
                .textContentType(.creditCardNumber)
                .monospacedDigit()
                .accessibilityIdentifier("INP-08-card")
            Text(verbatim: grouped.isEmpty ? "•••• •••• •••• ••••" : grouped)
                .font(.system(.title3, design: .monospaced))
                .foregroundStyle(grouped.isEmpty ? Theme.onSurfaceVariant : Theme.onSurface)
                .accessibilityIdentifier("INP-08-card-grouped")
        }
    }
}

// MARK: - INP-09

private struct ContentTypes: View {
    @State private var texts: [String: String] = [:]

    private let types: [(String, UITextContentType, Bool)] = [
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

    var body: some View {
        Element(
            id: "INP-09",
            title: "textContentType",
            note: "The content type tells the system what a field holds. iOS may offer a saved password, a strong new one or a code from a message; those offers are the system's own."
        ) {
            ForEach(types, id: \.0) { name, type, secure in
                let text = Binding(get: { texts[name, default: ""] }, set: { texts[name] = $0 })
                LabeledContent {
                    Group {
                        if secure {
                            SecureField(name, text: text)
                        } else {
                            TextField(name, text: text)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                        }
                    }
                    .textContentType(type)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("INP-09-\(name)")
                } label: {
                    Text(name)
                        .font(.footnote)
                        .foregroundStyle(Theme.onSurfaceVariant)
                        .frame(width: 130, alignment: .leading)
                }
            }
        }
    }
}

// MARK: - INP-10

private struct KeywordCases: View {
    @State private var password = "demo-passphrase"
    @State private var card = "4242 4242 4242 4242"
    @State private var cvv = "123"
    @State private var ssn = "000-12-3456"

    var body: some View {
        Element(
            id: "INP-10",
            title: "Keyword masking cases",
            note: "Text that is not an input but sits beside a word such as \"password\". Every value is made up: the card is a published test number and no real SSN starts with 000."
        ) {
            Caption("Plain labels with a value")
            LabeledContent("Password", value: "demo-passphrase")
            LabeledContent("Card number", value: "4242 4242 4242 4242")
            LabeledContent("CVV", value: "123")
            LabeledContent("SSN", value: "000-12-3456")
            Caption("One sentence that holds the values")
            Text("Your password is demo-passphrase and the CVV of your card number 4242 4242 4242 4242 is 123.")
            Caption("Plain fields named by the same words")
            keywordField("Password", text: $password)
            keywordField("Card number", text: $card)
            keywordField("CVV", text: $cvv)
            keywordField("SSN", text: $ssn)
        }
    }

    private func keywordField(_ label: String, text: Binding<String>) -> some View {
        LabeledContent(label) {
            TextField(label, text: text)
                .textFieldStyle(.roundedBorder)
                .autocorrectionDisabled()
                .frame(maxWidth: 210)
        }
    }
}

// MARK: - INP-11

private struct FocusAndSelection: View {
    private enum Field: String {
        case first, second
    }

    @State private var first = "First field"
    @State private var second = "Second field"
    @FocusState private var focus: Field?

    var body: some View {
        Element(
            id: "INP-11",
            title: "Focus, cursor and selection",
            note: "Press and hold a word for the edit menu. The menu and the selection handles are the system's and sit in their own window."
        ) {
            Caption("@FocusState and focused")
            TextField("First", text: $first)
                .textFieldStyle(.roundedBorder)
                .focused($focus, equals: .first)
                .accessibilityIdentifier("INP-11-first")
            TextField("Second", text: $second)
                .textFieldStyle(.roundedBorder)
                .focused($focus, equals: .second)
                .accessibilityIdentifier("INP-11-second")
            HStack {
                Button("First") { focus = .first }
                    .accessibilityIdentifier("INP-11-focus-first")
                Button("Second") { focus = .second }
                    .accessibilityIdentifier("INP-11-focus-second")
                Button("None") { focus = nil }
                    .accessibilityIdentifier("INP-11-focus-none")
            }
            .buttonStyle(.bordered)
            Readout("focused: \(focus?.rawValue ?? "none")")
            Caption("defaultFocus: the second field is the one a hardware keyboard starts in")
            DefaultFocusFields()
            Caption("A TextSelection binding")
            if #available(iOS 18, *) {
                SelectionField()
            } else {
                NeedsNewerSystem(version: "18")
            }
        }
    }
}

private struct DefaultFocusFields: View {
    @State private var first = ""
    @State private var second = ""
    @FocusState private var focus: Int?

    var body: some View {
        VStack(spacing: 4) {
            TextField("Not the default", text: $first)
                .focused($focus, equals: 1)
            TextField("The default focus", text: $second)
                .focused($focus, equals: 2)
        }
        .textFieldStyle(.roundedBorder)
        .defaultFocus($focus, 2)
    }
}

@available(iOS 18, *)
private struct SelectionField: View {
    @State private var text = "Select a part of this sentence."
    @State private var selection: TextSelection?

    private var report: String {
        guard let selection else { return "no selection: the field is not focused" }
        switch selection.indices {
        case .selection(let range):
            guard range.upperBound <= text.endIndex else { return "…" }
            let start = text.distance(from: text.startIndex, to: range.lowerBound)
            let length = text.distance(from: range.lowerBound, to: range.upperBound)
            return length == 0 ? "cursor at \(start)" : "\(length) characters from \(start)"
        case .multiSelection:
            return "several ranges"
        @unknown default:
            return "…"
        }
    }

    var body: some View {
        TextField("Selection", text: $text, selection: $selection)
            .textFieldStyle(.roundedBorder)
            .accessibilityIdentifier("INP-11-selection")
        Button("Select the first word") {
            if let space = text.firstIndex(of: " ") {
                selection = TextSelection(range: text.startIndex..<space)
            }
        }
        .buttonStyle(.bordered)
        .accessibilityIdentifier("INP-11-select-word")
        Readout("selection: \(report)")
    }
}
