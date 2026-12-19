import SwiftUI

/// SHP-09: checkout, in four steps, and the confirmation after it.
///
/// For a recorder this is the screen where masking matters most: an address, a phone number
/// and a card. It also has a `Form`, a group of radio rows, an alert, a wait behind a scrim
/// and a Lottie animation.
struct CheckoutScreen: View {
    @Environment(ShopState.self) private var shop
    @Environment(ShopNavigator.self) private var navigator
    @Environment(\.dismiss) private var dismiss

    enum Step: Int, CaseIterable {
        case address, delivery, payment, review

        var title: String {
            switch self {
            case .address: "Address"
            case .delivery: "Delivery"
            case .payment: "Payment"
            case .review: "Review"
            }
        }

        /// What the button at the bottom says on this step.
        var next: String {
            switch self {
            case .address: "Continue to delivery"
            case .delivery: "Continue to payment"
            case .payment: "Review order"
            case .review: "Place order"
            }
        }
    }

    @State private var step = Step.address
    @State private var goingForward = true
    @State private var showErrors = false
    @State private var address = AddressForm()
    @State private var delivery = DeliveryOption.standard
    @State private var card = CardForm()
    @State private var confirmShown = false
    @State private var placing = false
    @State private var placedOrder: Order?

    private var pickUpStore: Store? {
        ShopAccount.stores.first { $0.id == shop.pickUpStoreId }
    }

    private var totals: Totals {
        shop.totals(option: delivery)
    }

    private var stepIsValid: Bool {
        switch step {
        case .address: address.isComplete
        case .delivery: delivery != .pickUp || pickUpStore != nil
        case .payment: card.isComplete
        case .review: true
        }
    }

    var body: some View {
        Group {
            if let placedOrder {
                OrderConfirmation(order: placedOrder)
                    .transition(.opacity)
            } else if shop.bag.isEmpty {
                emptyCheckout
            } else {
                VStack(spacing: 0) {
                    StepIndicator(current: step) { earlier in
                        go(to: earlier)
                    }
                    ZStack {
                        switch step {
                        case .address:
                            AddressStep(form: $address, showErrors: showErrors)
                                .transition(stepTransition)
                        case .delivery:
                            DeliveryStep(option: $delivery, store: pickUpStore, showErrors: showErrors)
                                .transition(stepTransition)
                        case .payment:
                            PaymentStep(card: $card, showErrors: showErrors)
                                .transition(stepTransition)
                        case .review:
                            ReviewStep(address: address, delivery: delivery, store: pickUpStore, card: card, totals: totals) { earlier in
                                go(to: earlier)
                            }
                            .transition(stepTransition)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .background(Theme.background)
        .foregroundStyle(Theme.onSurface)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if placedOrder == nil, !shop.bag.isEmpty {
                continueBar
            }
        }
        .overlay {
            if placing {
                placingOverlay
            }
        }
        .animation(.easeInOut(duration: 0.2), value: placing)
        .navigationTitle(placedOrder == nil ? "Checkout" : "Order placed")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(action: goBack) {
                    Image(systemName: placedOrder == nil ? "chevron.backward" : "xmark")
                }
                .accessibilityLabel(placedOrder == nil ? "Back" : "Close")
                .accessibilityIdentifier("SHP-09-back")
            }
            SettingsToolbarButton()
        }
        // The system's alert, to confirm the order (catalog row OVL-07).
        .alert("Place your order?", isPresented: $confirmShown) {
            Button("Place order", action: placeOrder)
            Button("Not yet", role: .cancel) {}
        } message: {
            Text("You will pay \(formatPrice(totals.total)) with the card ending in \(card.last4). This is a demo: nothing is charged.")
        }
        .accessibilityIdentifier("SHP-09")
        .screenName("shop/checkout")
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
        showErrors = false
        withAnimation(.easeInOut(duration: 0.3)) {
            step = next
        }
    }

    private func goBack() {
        if placedOrder != nil {
            continueShopping()
        } else if let earlier = Step(rawValue: step.rawValue - 1) {
            go(to: earlier)
        } else {
            dismiss()
        }
    }

    private func goForward() {
        guard stepIsValid else {
            showErrors = true
            return
        }
        if let next = Step(rawValue: step.rawValue + 1) {
            go(to: next)
        } else {
            confirmShown = true
        }
    }

    /// The fake payment: a short wait behind a scrim, then the order exists.
    private func placeOrder() {
        placing = true
        Task {
            try? await Task.sleep(for: .milliseconds(1200))
            placing = false
            // Placing the order empties the bag. Both changes go in one update, so the
            // steps fade straight into the confirmation.
            withAnimation(.easeInOut(duration: 0.3)) {
                placedOrder = shop.placeOrder(total: totals.total)
            }
        }
    }

    private func continueShopping() {
        navigator.bagPath = []
        navigator.showHome()
    }

    private var continueBar: some View {
        Button(step == .review ? "Place order · \(formatPrice(totals.total))" : step.next, action: goForward)
            .buttonStyle(ShopPrimaryButtonStyle())
            .disabled(placing)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background {
                Theme.surfaceContainerLow
                    .ignoresSafeArea(edges: .bottom)
                    .overlay(alignment: .top) {
                        Rectangle().fill(Theme.outlineVariant).frame(height: 1)
                    }
            }
            .accessibilityIdentifier("SHP-09-continue")
    }

    private var placingOverlay: some View {
        Color.black.opacity(0.4)
            .ignoresSafeArea()
            .overlay {
                HStack(spacing: 16) {
                    ProgressView()
                        .controlSize(.large)
                    Text("Placing your order…")
                        .appFont(.bodyLarge)
                }
                .padding(24)
                .foregroundStyle(Theme.onSurface)
                .background(Theme.surfaceContainerHigh, in: RoundedRectangle(cornerRadius: Radius.large, style: .continuous))
            }
            .transition(.opacity)
            .accessibilityIdentifier("SHP-09-placing")
    }

    private var emptyCheckout: some View {
        ContentUnavailableView {
            Text("Nothing to check out")
                .appFont(.headlineSmall)
        } description: {
            Text("Your bag is empty.")
        } actions: {
            Button("Back") { dismiss() }
                .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// The four steps in a row: done, active and still to come. A finished step can be tapped
/// to go back to it (catalog row PRG-04).
private struct StepIndicator: View {
    let current: CheckoutScreen.Step
    let onSelect: (CheckoutScreen.Step) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach(CheckoutScreen.Step.allCases, id: \.self) { step in
                let done = step.rawValue < current.rawValue
                let active = step == current
                Button {
                    onSelect(step)
                } label: {
                    VStack(spacing: 6) {
                        Circle()
                            .fill(done || active ? Theme.primary : Theme.surfaceVariant)
                            .frame(width: 24, height: 24)
                            .overlay {
                                if done {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(Theme.onPrimary)
                                } else {
                                    Text("\(step.rawValue + 1)")
                                        .appFont(.labelMedium)
                                        .foregroundStyle(active ? Theme.onPrimary : Theme.onSurfaceVariant)
                                }
                            }
                        Text(step.title)
                            .appFont(.labelMedium)
                            .lineLimit(1)
                            .foregroundStyle(active ? Theme.onSurface : Theme.onSurfaceVariant)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .allowsHitTesting(done)
                .accessibilityLabel("Step \(step.rawValue + 1), \(step.title)" + (done ? ", done" : ""))
                .accessibilityAddTraits(active ? .isSelected : [])
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .animation(.easeInOut(duration: 0.2), value: current)
        .accessibilityIdentifier("SHP-09-steps")
    }
}

// MARK: - Address

/// What the address step collects.
struct AddressForm: Equatable {
    var fullName = ""
    var street = ""
    var apartment = ""
    var city = ""
    var state = ""
    var zip = ""
    var country = "United States"
    var phone = ""

    var isComplete: Bool {
        problems.isEmpty
    }

    /// What is wrong with each field that is not filled in well enough, by the field's name.
    ///
    /// The fields take whatever is typed and are checked here. Refusing a key while the
    /// user types means changing the field's text under them, and the keys that follow can
    /// be lost.
    var problems: [String: String] {
        var problems: [String: String] = [:]
        func check(_ tag: String, _ value: String, _ rule: String, _ isGood: (String) -> Bool) {
            let value = value.trimmingCharacters(in: .whitespaces)
            if value.isEmpty {
                problems[tag] = "Required"
            } else if !isGood(value) {
                problems[tag] = rule
            }
        }
        check("name", fullName, "") { _ in true }
        check("street", street, "") { _ in true }
        check("city", city, "") { _ in true }
        check("state", state, "Use 2 letters") { $0.count == 2 && $0.allSatisfy(\.isLetter) }
        check("zip", zip, "Use 5 digits") { $0.count == 5 && $0.allSatisfy(\.isNumber) }
        check("phone", phone, "Not a phone number") { phone in
            (7...15).contains(phone.filter(\.isNumber).count) && phone.allSatisfy { $0.isNumber || "+ ()-".contains($0) }
        }
        return problems
    }

    var lines: [String] {
        func tidy(_ value: String) -> String { value.trimmingCharacters(in: .whitespaces) }
        return Address(fullName: tidy(fullName), street: tidy(street), apartment: tidy(apartment), city: tidy(city), region: tidy(state).uppercased(), postalCode: tidy(zip), country: tidy(country), phone: tidy(phone)).lines
    }

    mutating func fill(from saved: Address) {
        fullName = saved.fullName
        street = saved.street
        apartment = saved.apartment
        city = saved.city
        state = saved.region
        zip = saved.postalCode
        country = saved.country
        phone = saved.phone
    }
}

/// Step 1: where the order goes, as a `Form` (catalog row LAY-11). Every field says what it
/// holds with a content type, so the keyboard can offer the user's own address.
private struct AddressStep: View {
    @Binding var form: AddressForm
    let showErrors: Bool

    @Environment(ShopState.self) private var shop
    @FocusState private var focus: String?

    var body: some View {
        Form {
            Section {
                if shop.signedIn {
                    Button {
                        form.fill(from: ShopAccount.customer.address)
                    } label: {
                        Label("Use my saved address", systemImage: "mappin.and.ellipse")
                    }
                    .accessibilityIdentifier("SHP-09-saved-address")
                }
                field("Full name", text: $form.fullName, tag: "name", type: .name, next: "street")
                    .textInputAutocapitalization(.words)
                field("Street address", text: $form.street, tag: "street", type: .streetAddressLine1, next: "apartment")
                    .textInputAutocapitalization(.words)
                field("Apartment, suite (optional)", text: $form.apartment, tag: "apartment", type: .streetAddressLine2, next: "city")
                    .textInputAutocapitalization(.words)
                field("City", text: $form.city, tag: "city", type: .addressCity, next: "state")
                    .textInputAutocapitalization(.words)
                HStack(spacing: 12) {
                    field("State", text: $form.state, tag: "state", type: .addressState, next: "zip")
                        .textInputAutocapitalization(.characters)
                    Divider()
                    field("ZIP code", text: $form.zip, tag: "zip", type: .postalCode, next: "country")
                        .keyboardType(.numberPad)
                }
                field("Country", text: $form.country, tag: "country", type: .countryName, next: "phone")
                    .textInputAutocapitalization(.words)
                field("Phone", text: $form.phone, tag: "phone", type: .telephoneNumber, next: nil)
                    .keyboardType(.phonePad)
            } header: {
                Text("Where should it go?")
                    .appFont(.titleLarge)
                    .foregroundStyle(Theme.onSurface)
                    .textCase(nil)
                    .padding(.bottom, 8)
            }
            .listRowBackground(Theme.surfaceContainerLow)
        }
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .onChange(of: focus) {
            // Capitals once the field is left, not while it is typed in.
            if focus != "state" {
                form.state = form.state.uppercased()
            }
        }
        .accessibilityIdentifier("SHP-09-address")
    }

    /// One field of the form: a small label, the text, and what is wrong with it, if anything.
    private func field(_ label: String, text: Binding<String>, tag: String, type: UITextContentType, next: String?) -> some View {
        let problem = showErrors ? form.problems[tag] : nil
        let missing = problem != nil
        return VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .appFont(.labelSmall)
                .foregroundStyle(missing ? Theme.error : Theme.onSurfaceVariant)
            TextField(label, text: text, prompt: Text(verbatim: ""))
                .textContentType(type)
                .submitLabel(next == nil ? .done : .next)
                .focused($focus, equals: tag)
                .onSubmit { focus = next }
                .accessibilityIdentifier("SHP-09-address-\(tag)")
            if let problem {
                Text(problem)
                    .appFont(.bodySmall)
                    .foregroundStyle(Theme.error)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Delivery

/// Step 2: three radio rows, and the store when the order is picked up (catalog row SEL-03).
private struct DeliveryStep: View {
    @Binding var option: DeliveryOption
    let store: Store?
    let showErrors: Bool

    @Environment(ShopState.self) private var shop
    @Environment(ShopNavigator.self) private var navigator

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("How should it arrive?")
                    .appFont(.titleLarge)
                VStack(spacing: 12) {
                    ForEach(DeliveryOption.allCases) { choice in
                        row(choice)
                    }
                }
                .accessibilityIdentifier("SHP-09-delivery")
                if option == .pickUp {
                    HStack(spacing: 12) {
                        Image(systemName: "storefront")
                        Text(store?.name ?? "No store chosen yet")
                            .appFont(.bodyLarge)
                            .foregroundStyle(store == nil && showErrors ? Theme.error : Theme.onSurface)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .accessibilityIdentifier("SHP-09-store")
                        Button(store == nil ? "Choose" : "Change") {
                            navigator.bagPath.append(.storeLocator(choosing: true))
                        }
                        .buttonStyle(ShopTextButtonStyle())
                        .accessibilityIdentifier("SHP-09-choose-store")
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 4)
                    .overlay {
                        RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                            .strokeBorder(Theme.outlineVariant, lineWidth: 1)
                    }
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .padding(16)
            .animation(.easeInOut(duration: 0.2), value: option)
        }
    }

    private func row(_ choice: DeliveryOption) -> some View {
        let selected = choice == option
        let price = choice == .standard ? shop.totals(option: .standard).delivery : choice.price
        return Button {
            option = choice
        } label: {
            HStack(spacing: 12) {
                Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                    .font(.system(size: 22))
                    .foregroundStyle(selected ? Theme.primary : Theme.outline)
                VStack(alignment: .leading, spacing: 2) {
                    Text(choice.title)
                        .appFont(.titleMedium)
                    Text(choice.detail)
                        .appFont(.bodyMedium)
                        .foregroundStyle(Theme.onSurfaceVariant)
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(price == 0 ? "Free" : formatPrice(price))
                    .appFont(.titleSmall)
            }
            .padding(12)
            .overlay {
                RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                    .strokeBorder(selected ? Theme.primary : Theme.outlineVariant, lineWidth: selected ? 2 : 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("SHP-09-delivery-\(choice.rawValue.lowercased())")
    }
}

// MARK: - Review

/// Step 4: everything once more, each part with a way back to its step.
private struct ReviewStep: View {
    let address: AddressForm
    let delivery: DeliveryOption
    let store: Store?
    let card: CardForm
    let totals: Totals
    let onEdit: (CheckoutScreen.Step) -> Void

    @Environment(ShopState.self) private var shop

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Check your order")
                    .appFont(.titleLarge)
                // The address and the card are private: when the SDK exists, these two
                // blocks are the ones the app asks it to mask.
                section(delivery == .pickUp ? "Billing address" : "Ship to", edit: .address) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(address.fullName)
                            .appFont(.bodyLarge)
                        ForEach(address.lines, id: \.self) { line in
                            Text(line)
                        }
                        Text(address.phone)
                    }
                    .appFont(.bodyMedium)
                    .accessibilityIdentifier("SHP-09-review-address")
                }
                section("Delivery", edit: .delivery) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(delivery.title)
                            .appFont(.bodyLarge)
                        Text(delivery == .pickUp ? (store?.name ?? "") : delivery.detail)
                            .appFont(.bodyMedium)
                    }
                }
                section("Payment", edit: .payment) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Card ending in \(card.last4)")
                            .appFont(.bodyLarge)
                        Text("Expires \(card.expiryText) · \(card.name)")
                            .appFont(.bodyMedium)
                    }
                    .accessibilityIdentifier("SHP-09-review-card")
                }
                section("Items (\(shop.bagCount))", edit: nil) {
                    VStack(spacing: 4) {
                        ForEach(shop.bag) { line in
                            HStack(alignment: .top) {
                                Text("\(line.quantity) × \(line.product.name), \(line.color), \(line.size)")
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                Text(formatPrice(line.total))
                                    .monospacedDigit()
                            }
                            .appFont(.bodyMedium)
                        }
                    }
                }
                TotalsTable(totals: totals, discountLabel: shop.promoCode?.code, tag: "SHP-09-totals")
                    .padding(.top, 4)
            }
            .padding(16)
        }
        .accessibilityIdentifier("SHP-09-review")
    }

    private func section(_ title: String, edit: CheckoutScreen.Step?, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(title)
                    .appFont(.labelLarge)
                    .foregroundStyle(Theme.onSurfaceVariant)
                Spacer()
                if let edit {
                    Button("Edit") { onEdit(edit) }
                        .buttonStyle(ShopTextButtonStyle())
                        .accessibilityLabel("Edit \(title.lowercased())")
                }
            }
            .frame(minHeight: 44)
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.leading, 16)
        .padding(.trailing, 8)
        .padding(.top, 4)
        .padding(.bottom, 16)
        .overlay {
            RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                .strokeBorder(Theme.outlineVariant, lineWidth: 1)
        }
    }
}
