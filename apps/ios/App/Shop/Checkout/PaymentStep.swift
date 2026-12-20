import SwiftUI

/// What the payment step collects.
///
/// The fields keep the text as it is typed, and it is checked when the user goes on.
/// Putting spaces or a slash into a field, or refusing a key, means changing the text under
/// the user, and the keys that follow can be lost. The picture of the card above the fields
/// shows the number in groups of four instead.
struct CardForm: Equatable {
    /// As typed: digits, with or without spaces.
    var number = ""
    /// As typed: "1234" or "12/34".
    var expiry = ""
    var cvv = ""
    var name = ""
    var save = false

    var digits: String { number.filter(\.isNumber) }
    var expiryDigits: String { expiry.filter(\.isNumber) }

    var numberProblem: String? {
        if number.trimmingCharacters(in: .whitespaces).isEmpty { return "Required" }
        let isGood = digits.count == 16 && number.allSatisfy { $0.isNumber || $0 == " " }
        return isGood ? nil : "Enter all 16 digits."
    }

    var expiryProblem: String? {
        if expiry.trimmingCharacters(in: .whitespaces).isEmpty { return "Required" }
        let month = Int(expiryDigits.prefix(2)) ?? 0
        let isGood = expiryDigits.count == 4 && (1...12).contains(month) && expiry.allSatisfy { $0.isNumber || $0 == "/" }
        return isGood ? nil : "Use MM/YY"
    }

    var cvvProblem: String? {
        if cvv.isEmpty { return "Required" }
        return (3...4).contains(cvv.count) && cvv.allSatisfy(\.isNumber) ? nil : "3 or 4 digits"
    }

    var nameProblem: String? {
        name.trimmingCharacters(in: .whitespaces).isEmpty ? "Required" : nil
    }

    var isComplete: Bool {
        numberProblem == nil && expiryProblem == nil && cvvProblem == nil && nameProblem == nil
    }

    var last4: String { String(digits.suffix(4)) }

    /// The expiry as "MM/YY", however it was typed.
    var expiryText: String {
        let digits = String(expiryDigits.prefix(4))
        return digits.count > 2 ? digits.prefix(2) + "/" + digits.dropFirst(2) : digits
    }

    /// The digits in groups of four, with dots for those not typed yet: "4242 42•• •••• ••••".
    var previewNumber: String {
        let shown = String(digits.prefix(16))
        let padded = shown + String(repeating: "•", count: 16 - shown.count)
        return stride(from: 0, to: 16, by: 4)
            .map { start in
                let from = padded.index(padded.startIndex, offsetBy: start)
                return String(padded[from..<padded.index(from, offsetBy: 4)])
            }
            .joined(separator: " ")
    }
}

/// Step 3: the card. A demo: no card is charged and nothing is sent. The button fills in a
/// test card number that payment providers publish for testing.
struct PaymentStep: View {
    @Binding var card: CardForm
    let showErrors: Bool

    @FocusState private var focus: Field?

    private enum Field: Hashable {
        case number, expiry, cvv, name
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                preview
                Button("Use the test card") {
                    card.number = ShopAccount.testCardNumber
                    card.expiry = ShopAccount.testCardExpiry
                    card.cvv = ShopAccount.testCardCVV
                    card.name = ShopAccount.customer.fullName
                    focus = nil
                }
                .buttonStyle(.bordered)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .accessibilityIdentifier("SHP-09-test-card")

                numberField
                HStack(alignment: .top, spacing: 12) {
                    expiryField
                    cvvField
                }
                ShopField(label: "Name on card", error: showErrors ? card.nameProblem : nil, isFocused: focus == .name) {
                    TextField("Name on card", text: $card.name, prompt: Text(verbatim: ""))
                        .textContentType(.name)
                        .textInputAutocapitalization(.words)
                        .submitLabel(.done)
                        .focused($focus, equals: .name)
                        .accessibilityIdentifier("SHP-09-card-name")
                }
                Toggle("Save this card for next time", isOn: $card.save)
                    .tint(Theme.accent)
                    .appFont(.bodyLarge)
                    .padding(.top, 4)
                    .accessibilityIdentifier("SHP-09-card-save")
                Label("Demo only: no card is charged and nothing is sent.", systemImage: "lock")
                    .appFont(.bodySmall)
                    .foregroundStyle(Theme.onSurfaceVariant)
            }
            .padding(16)
        }
        .scrollDismissesKeyboard(.interactively)
        .accessibilityIdentifier("SHP-09-payment")
    }

    /// A picture of the card that fills in as the fields are typed. Text, not an input.
    private var preview: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Shop card")
                    .appFont(.titleMedium)
                Spacer()
                Image(systemName: "creditcard")
            }
            Spacer(minLength: 12)
            Text("Card number")
                .appFont(.labelSmall)
                .opacity(0.7)
            Text(card.previewNumber)
                .font(.system(.title3, design: .monospaced).weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityIdentifier("SHP-09-card-preview-number")
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Cardholder")
                        .appFont(.labelSmall)
                        .opacity(0.7)
                    Text(card.name.trimmingCharacters(in: .whitespaces).isEmpty ? "YOUR NAME" : card.name.uppercased())
                        .appFont(.bodyMedium)
                        .lineLimit(1)
                }
                Spacer()
                VStack(alignment: .leading, spacing: 0) {
                    Text("Expires")
                        .appFont(.labelSmall)
                        .opacity(0.7)
                    Text(card.expiry.isEmpty ? "MM/YY" : card.expiryText)
                        .appFont(.bodyMedium)
                        .monospacedDigit()
                }
            }
            .padding(.top, 12)
        }
        .padding(20)
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .aspectRatio(1.586, contentMode: .fit)
        .background(
            LinearGradient(
                colors: [Color(hex: 0x26323F), Color(hex: 0x4A5F73), Color(hex: 0x7D6A55)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: Radius.large, style: .continuous)
        )
        // A card reads left to right in every language.
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("SHP-09-card-preview")
    }

    private var numberField: some View {
        ShopField(label: "Card number", error: showErrors ? card.numberProblem : nil, isFocused: focus == .number) {
            TextField("Card number", text: $card.number, prompt: Text(verbatim: ""))
                .keyboardType(.numberPad)
                .textContentType(.creditCardNumber)
                .monospacedDigit()
                .focused($focus, equals: .number)
                .accessibilityIdentifier("SHP-09-card-number")
        } trailing: {
            Image(systemName: "creditcard")
                .foregroundStyle(Theme.onSurfaceVariant)
        }
    }

    private var expiryField: some View {
        ShopField(label: "Expiry (MM/YY)", error: showErrors ? card.expiryProblem : nil, isFocused: focus == .expiry) {
            TextField("Expiry", text: $card.expiry, prompt: Text(verbatim: ""))
                .keyboardType(.numberPad)
                .monospacedDigit()
                .focused($focus, equals: .expiry)
                .accessibilityIdentifier("SHP-09-card-expiry")
        }
    }

    private var cvvField: some View {
        ShopField(label: "CVV", error: showErrors ? card.cvvProblem : nil, isFocused: focus == .cvv) {
            SecureField("CVV", text: $card.cvv, prompt: Text(verbatim: ""))
                .keyboardType(.numberPad)
                .focused($focus, equals: .cvv)
                .accessibilityIdentifier("SHP-09-card-cvv")
        }
    }
}
