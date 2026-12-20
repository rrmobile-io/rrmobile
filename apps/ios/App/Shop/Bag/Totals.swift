import SwiftUI

/// What an order costs, in cents.
nonisolated struct Totals: Equatable, Sendable {
    let subtotal: Int
    let discount: Int
    let delivery: Int

    var total: Int { subtotal - discount + delivery }
}

extension ShopState {
    /// The totals of the bag as it is now, for one way of delivering it.
    func totals(option: DeliveryOption = .standard) -> Totals {
        let subtotal = subtotal
        let discount = promoCode?.discount(subtotal) ?? 0
        let delivery: Int
        switch option {
        case .standard:
            delivery = subtotal - discount >= ShopAccount.freeDeliveryFrom ? 0 : ShopAccount.standardFee
        case .express:
            delivery = option.price
        case .pickUp:
            delivery = 0
        }
        return Totals(subtotal: subtotal, discount: discount, delivery: delivery)
    }
}

/// Subtotal, discount, delivery and total, one under the other. `tag` starts the identifiers.
struct TotalsTable: View {
    let totals: Totals
    var discountLabel: String?
    let tag: String

    var body: some View {
        VStack(spacing: 8) {
            row("Subtotal", formatPrice(totals.subtotal))
            if totals.discount > 0 {
                row(discountLabel.map { "Discount (\($0))" } ?? "Discount", "−" + formatPrice(totals.discount))
                    .foregroundStyle(Theme.accent)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                    .accessibilityIdentifier("\(tag)-discount")
            }
            row("Delivery", totals.delivery == 0 ? "Free" : formatPrice(totals.delivery))
            Rectangle()
                .fill(Theme.outlineVariant)
                .frame(height: 1)
            HStack {
                Text("Total")
                    .appFont(.bodyLarge)
                Spacer()
                Text(formatPrice(totals.total))
                    .appFont(.titleLarge)
                    .monospacedDigit()
                    .accessibilityIdentifier("\(tag)-total")
            }
        }
        .animation(.easeInOut(duration: 0.25), value: totals)
        .accessibilityIdentifier(tag)
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text(value)
                .monospacedDigit()
        }
        .appFont(.bodyLarge)
    }
}
