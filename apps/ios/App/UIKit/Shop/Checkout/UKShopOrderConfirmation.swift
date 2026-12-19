import Lottie
import UIKit

/// What the checkout shows once the order is placed: a Lottie animation that plays once (catalog
/// row PLC-07), the order number, and the way back to the shop.
///
/// A recorder gets no structure from a Lottie view: it must show a placeholder.
final class UKShopOrderConfirmation: UIView {
    private let animation = LottieAnimationView(name: "order_confirmed")

    init(order: Order, signedIn: Bool, continueShopping: @escaping () -> Void, seeOrders: @escaping () -> Void) {
        super.init(frame: .zero)
        accessibilityIdentifier = "SHP-09-confirmation"
        backgroundColor = UKTheme.background

        animation.loopMode = .playOnce
        animation.contentMode = .scaleAspectFit
        animation.isAccessibilityElement = false
        animation.accessibilityElementsHidden = true
        animation.accessibilityIdentifier = "SHP-09-animation"
        animation.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            animation.widthAnchor.constraint(equalToConstant: 180),
            animation.heightAnchor.constraint(equalToConstant: 180),
        ])
        applyColors()
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: UKShopOrderConfirmation, _: UITraitCollection) in
            view.applyColors()
        }

        let title = UKLabel(signedIn ? "Thank you, \(ShopAccount.customer.firstName)" : "Thank you", style: .headlineMedium)
        let number = UKLabel("Order \(order.number) is confirmed: \(order.itemCount) items, \(formatPrice(order.total)).", style: .bodyLarge)
        number.accessibilityIdentifier = "SHP-09-order-number"
        let receipt = UKLabel(signedIn ? "A receipt is on its way to \(ShopAccount.customer.email)." : "Keep the order number to track it.", style: .bodyMedium, color: UKTheme.onSurfaceVariant)
        [title, number, receipt].forEach { $0.textAlignment = .center }

        let shopping = UKShopButton("Continue shopping", action: continueShopping)
        shopping.accessibilityIdentifier = "SHP-09-continue-shopping"
        var views: [UIView] = [animation, title, number, receipt, shopping]
        if signedIn {
            let orders = UKShopButton("See your orders", kind: .outlined, action: seeOrders)
            orders.accessibilityIdentifier = "SHP-09-view-orders"
            views.append(orders)
        }
        let stack = UIStackView(views, spacing: 0, alignment: .center)
        stack.setCustomSpacing(16, after: animation)
        stack.setCustomSpacing(8, after: title)
        stack.setCustomSpacing(4, after: number)
        stack.setCustomSpacing(32, after: receipt)
        stack.setCustomSpacing(8, after: shopping)
        for view in views where view is UKShopButton || view is UILabel {
            view.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        }

        let scroll = UIScrollView()
        scroll.alwaysBounceVertical = true
        scroll.addSubview(stack)
        stack.pin(to: scroll.contentLayoutGuide, insets: NSDirectionalEdgeInsets(top: 32, leading: 32, bottom: 32, trailing: 32))
        stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -64).isActive = true
        addSubview(scroll)
        scroll.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func play() {
        animation.play()
    }

    /// The animation's own colours are replaced by the theme's, for the colour scheme now on.
    private func applyColors() {
        let primary = lottieColor(UKTheme.primary)
        let onPrimary = lottieColor(UKTheme.onPrimary)
        animation.setValueProvider(ColorValueProvider(primary), keypath: AnimationKeypath(keypath: "circle.**.Color"))
        animation.setValueProvider(ColorValueProvider(primary), keypath: AnimationKeypath(keypath: "ring.**.Color"))
        animation.setValueProvider(ColorValueProvider(onPrimary), keypath: AnimationKeypath(keypath: "check.**.Color"))
    }

    private func lottieColor(_ color: UIColor) -> LottieColor {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        color.resolvedColor(with: traitCollection).getRed(&red, green: &green, blue: &blue, alpha: nil)
        return LottieColor(r: Double(red), g: Double(green), b: Double(blue), a: 1)
    }
}
