import SwiftUI

/// SHP-08: the bag.
///
/// For a recorder: a `List` whose rows can be swiped both ways, rows that leave and come
/// back with Undo, numbers that change, a progress bar, a field whose text is not private
/// (a promo code), and a state with nothing in it.
struct BagScreen: View {
    @Environment(ShopState.self) private var shop
    @Environment(ShopNavigator.self) private var navigator

    @State private var promoText = ""
    @State private var promoError: String?
    @State private var notice: ShopNotice?
    @FocusState private var promoFocused: Bool

    var body: some View {
        Group {
            if shop.bag.isEmpty {
                emptyState
                    .transition(.opacity)
            } else {
                list
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: shop.bag.isEmpty)
        .background(Theme.background)
        .foregroundStyle(Theme.onSurface)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 0) {
                if !shop.bag.isEmpty {
                    checkoutBar
                        .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity)
            .overlay(alignment: .top) {
                ShopSnackbar(notice: $notice)
                    .alignmentGuide(.top) { $0[.bottom] }
            }
            .animation(.spring(duration: 0.3), value: notice)
        }
        .navigationTitle("Bag")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { SettingsToolbarButton() }
        .accessibilityIdentifier("SHP-08")
        .screenName("shop/bag")
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("Your bag is empty", systemImage: "bag")
        } description: {
            Text("Things you add to your bag show up here.")
        } actions: {
            Button {
                navigator.showHome()
            } label: {
                Text("Start shopping")
                    .appFont(.labelLarge)
                    .foregroundStyle(Theme.onPrimary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("SHP-08-start-shopping")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityIdentifier("SHP-08-empty")
    }

    private var list: some View {
        List {
            Section {
                ForEach(shop.bag) { line in
                    BagRow(line: line) { takeOut(line, saved: false) }
                        // Swipe from the leading edge to save, from the trailing edge to remove
                        // (catalog row GES-07).
                        .swipeActions(edge: .leading, allowsFullSwipe: true) {
                            Button {
                                takeOut(line, saved: true)
                            } label: {
                                Label("Save for later", systemImage: "heart")
                            }
                            .tint(Theme.accent)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                takeOut(line, saved: false)
                            } label: {
                                Label("Remove", systemImage: "trash")
                            }
                        }
                }
            } header: {
                Text(shop.bagCount == 1 ? "1 item" : "\(shop.bagCount) items")
                    .appFont(.bodyMedium)
                    .foregroundStyle(Theme.onSurfaceVariant)
                    .textCase(nil)
            }
            Section {
                freeDeliveryHint
                promo
                TotalsTable(totals: shop.totals(), discountLabel: shop.promoCode?.code, tag: "SHP-08-totals")
                    .padding(.vertical, 8)
            }
            .listRowBackground(Theme.background)
            .listRowSeparator(.hidden)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .environment(\.defaultMinListRowHeight, 0)
        .animation(.easeInOut(duration: 0.25), value: shop.bag)
        .accessibilityIdentifier("SHP-08-list")
    }

    // MARK: Free delivery and the promo code

    private var freeDeliveryHint: some View {
        let totals = shop.totals()
        let amount = totals.subtotal - totals.discount
        let missing = ShopAccount.freeDeliveryFrom - amount
        return VStack(alignment: .leading, spacing: 8) {
            Label(
                missing > 0 ? "Add \(formatPrice(missing)) more for free delivery" : "Your delivery is free",
                systemImage: "shippingbox"
            )
            .appFont(.bodyMedium)
            ProgressView(value: min(max(Double(amount) / Double(ShopAccount.freeDeliveryFrom), 0), 1))
                .tint(Theme.primary)
                .animation(.easeInOut(duration: 0.3), value: amount)
        }
        .padding(.vertical, 12)
        .listRowBackground(Theme.background)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("SHP-08-free-delivery")
    }

    @ViewBuilder private var promo: some View {
        if let code = shop.promoCode {
            HStack(spacing: 12) {
                Image(systemName: "tag")
                VStack(alignment: .leading, spacing: 0) {
                    Text(code.code)
                        .appFont(.titleSmall)
                    Text(code.label)
                        .appFont(.bodySmall)
                }
                Spacer()
                Button("Remove") {
                    shop.promoCode = nil
                }
                .buttonStyle(.borderless)
                .appFont(.labelLarge)
                .accessibilityIdentifier("SHP-08-promo-remove")
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .foregroundStyle(Theme.onAccentContainer)
            .background(Theme.accentContainer, in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
            .padding(.vertical, 8)
            .listRowBackground(Theme.background)
            .accessibilityIdentifier("SHP-08-promo-applied")
        } else {
            VStack(alignment: .leading, spacing: 4) {
                ShopField(label: "Promo code", isFocused: promoFocused) {
                    // A promo code is not private: when the SDK exists, this field is the
                    // one the app marks as safe to record.
                    TextField("Promo code", text: $promoText, prompt: Text(verbatim: ""))
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                        .focused($promoFocused)
                        .onSubmit(applyPromo)
                        .onChange(of: promoText) { old, new in
                            if new.uppercased() != old.uppercased(), !new.isEmpty {
                                promoError = nil
                            }
                        }
                        .accessibilityIdentifier("SHP-08-promo")
                } trailing: {
                    Button("Apply", action: applyPromo)
                        .buttonStyle(.borderless)
                        .appFont(.labelLarge)
                        .accessibilityIdentifier("SHP-08-promo-apply")
                }
                Text(promoError ?? "Try \(ShopAccount.promoCodes[0].code).")
                    .appFont(.bodySmall)
                    .foregroundStyle(promoError == nil ? Theme.onSurfaceVariant : Theme.error)
                    .padding(.horizontal, 16)
            }
            .padding(.vertical, 8)
            .listRowBackground(Theme.background)
        }
    }

    private func applyPromo() {
        // The field keeps what was typed. The code is tidied here, when it is used: a field
        // whose text is changed while the user types can lose the keys that follow.
        let code = promoText.trimmingCharacters(in: .whitespaces).uppercased()
        if code.isEmpty {
            promoError = "Enter a code first."
        } else if let match = ShopAccount.promoCode(code) {
            if match.discount(shop.subtotal) == 0 {
                promoError = "\(match.code) needs a bigger bag: \(match.label)."
            } else {
                shop.promoCode = match
                promoError = nil
                promoText = ""
                promoFocused = false
            }
        } else {
            promoError = "“\(code)” is not a valid code."
        }
    }

    // MARK: Removing, saving and Undo

    /// Takes a row out of the bag, into the wishlist when it is saved, and offers Undo.
    private func takeOut(_ line: BagLine, saved: Bool) {
        guard let removed = shop.removeFromBag(lineId: line.id) else { return }
        let wasFavorite = shop.isFavorite(line.productNumber)
        if saved, !wasFavorite {
            shop.toggleFavorite(line.productNumber)
        }
        notice = ShopNotice(
            message: saved ? "Saved \(line.product.name) for later." : "Removed \(line.product.name).",
            actionTitle: "Undo",
            action: {
                shop.restoreToBag(index: removed.index, line: removed.line)
                if saved, !wasFavorite {
                    shop.toggleFavorite(line.productNumber)
                }
            },
            seconds: 6
        )
    }

    // MARK: The bar above the tabs

    private var checkoutBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 0) {
                Text("Total")
                    .appFont(.labelMedium)
                    .foregroundStyle(Theme.onSurfaceVariant)
                Text(formatPrice(shop.totals().total))
                    .appFont(.titleLarge)
                    .monospacedDigit()
                    .accessibilityIdentifier("SHP-08-bar-total")
            }
            Spacer()
            NavigationLink(value: ShopRoute.checkout) {
                Label("Check out", systemImage: "lock")
                    .appFont(.labelLarge)
                    .padding(.horizontal, 24)
                    .frame(height: 52)
                    .foregroundStyle(Theme.onPrimary)
                    .background(Theme.primary, in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
            }
            .buttonStyle(PressScaleButtonStyle())
            .accessibilityIdentifier("SHP-08-checkout")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .foregroundStyle(Theme.onSurface)
        .background {
            Theme.surfaceContainerLow
                .ignoresSafeArea(edges: .bottom)
                .overlay(alignment: .top) {
                    Rectangle().fill(Theme.outlineVariant).frame(height: 1)
                }
        }
    }
}

/// One product in the bag: photo, what it is, its price, a remove button and the quantity.
private struct BagRow: View {
    let line: BagLine
    let onRemove: () -> Void

    @Environment(ShopState.self) private var shop
    @Environment(ShopNavigator.self) private var navigator

    var body: some View {
        let product = line.product
        HStack(alignment: .top, spacing: 12) {
            Button {
                navigator.bagPath.append(.details(product.number, from: "bag-\(line.id)"))
            } label: {
                ShopImage(url: product.photos[0], padding: 6)
                    .frame(width: 88, height: 88)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
                    .productPhotoSource(product.number, from: "bag-\(line.id)")
            }
            .buttonStyle(.plain)
            .accessibilityLabel(product.name)
            VStack(alignment: .leading, spacing: 2) {
                Text(product.brand.uppercased())
                    .appFont(.labelSmall)
                    .foregroundStyle(Theme.onSurfaceVariant)
                Text(product.name)
                    .appFont(.titleSmall)
                    .lineLimit(1)
                Text("\(line.color) · \(line.size)")
                    .appFont(.bodySmall)
                    .foregroundStyle(Theme.onSurfaceVariant)
                    .lineLimit(1)
                Text(formatPrice(line.total))
                    .appFont(.titleSmall)
                    .monospacedDigit()
                    .padding(.top, 4)
                    .accessibilityIdentifier("SHP-08-row-\(line.id)-total")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .trailing, spacing: 4) {
                Button(action: onRemove) {
                    Image(systemName: "trash")
                        .frame(width: 40, height: 40)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
                .foregroundStyle(Theme.onSurfaceVariant)
                .accessibilityLabel("Remove \(product.name)")
                .accessibilityIdentifier("SHP-08-row-\(line.id)-remove")
                QuantityStepper(quantity: line.quantity, tag: "SHP-08-row-\(line.id)-quantity") { quantity in
                    shop.setQuantity(lineId: line.id, quantity: quantity)
                }
            }
        }
        .padding(.vertical, 10)
        .listRowBackground(Theme.background)
        .accessibilityIdentifier("SHP-08-row-\(line.id)")
    }
}
