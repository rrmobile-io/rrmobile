import Lottie
import SwiftUI

/// What the checkout shows once the order is placed: a Lottie animation that plays once
/// (catalog row PLC-07), the order number, and the way back to the shop.
///
/// A recorder gets no structure from a Lottie view: it must show a placeholder.
struct OrderConfirmation: View {
    let order: Order

    @Environment(ShopState.self) private var shop
    @Environment(ShopNavigator.self) private var navigator
    @Environment(\.self) private var environment

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // The animation's own colours are replaced by the theme's.
                LottieView(animation: .named("order_confirmed"))
                    .playing(loopMode: .playOnce)
                    .valueProvider(ColorValueProvider(lottieColor(Theme.primary)), for: AnimationKeypath(keypath: "circle.**.Color"))
                    .valueProvider(ColorValueProvider(lottieColor(Theme.primary)), for: AnimationKeypath(keypath: "ring.**.Color"))
                    .valueProvider(ColorValueProvider(lottieColor(Theme.onPrimary)), for: AnimationKeypath(keypath: "check.**.Color"))
                    .frame(width: 180, height: 180)
                    .accessibilityHidden(true)
                    .accessibilityIdentifier("SHP-09-animation")
                Text(shop.signedIn ? "Thank you, \(ShopAccount.customer.firstName)" : "Thank you")
                    .appFont(.headlineMedium)
                    .padding(.top, 16)
                Text("Order \(order.number) is confirmed: \(order.itemCount) items, \(formatPrice(order.total)).")
                    .appFont(.bodyLarge)
                    .padding(.top, 8)
                    .accessibilityIdentifier("SHP-09-order-number")
                Text(shop.signedIn ? "A receipt is on its way to \(ShopAccount.customer.email)." : "Keep the order number to track it.")
                    .appFont(.bodyMedium)
                    .foregroundStyle(Theme.onSurfaceVariant)
                    .padding(.top, 4)
                Button("Continue shopping") {
                    navigator.bagPath = []
                    navigator.showHome()
                }
                .buttonStyle(ShopPrimaryButtonStyle())
                .padding(.top, 32)
                .accessibilityIdentifier("SHP-09-continue-shopping")
                if shop.signedIn {
                    Button("See your orders") {
                        navigator.bagPath = []
                        navigator.show(.profile)
                    }
                    .buttonStyle(ShopOutlinedButtonStyle())
                    .padding(.top, 8)
                    .accessibilityIdentifier("SHP-09-view-orders")
                }
            }
            .multilineTextAlignment(.center)
            .padding(32)
            .frame(maxWidth: .infinity)
        }
        .accessibilityIdentifier("SHP-09-confirmation")
    }

    /// A theme colour as Lottie wants it, for the colour scheme now on.
    private func lottieColor(_ color: Color) -> LottieColor {
        let resolved = color.resolve(in: environment)
        return LottieColor(r: Double(resolved.red), g: Double(resolved.green), b: Double(resolved.blue), a: 1)
    }
}
