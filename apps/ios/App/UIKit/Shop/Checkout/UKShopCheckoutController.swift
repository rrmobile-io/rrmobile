import UIKit

/// SHP-09: checkout, in four steps, and the confirmation after it.
///
/// For a recorder this is the screen where masking matters most: an address, a phone number and
/// a card. It also has a grouped table as a form, a group of radio rows, an alert, a wait behind
/// a scrim and a Lottie animation.
final class UKShopCheckoutController: UKShopScreen {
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

    private var step = Step.address
    private var showErrors = false {
        didSet { stepViews.values.forEach { $0.showErrors = showErrors } }
    }
    private var placedOrder: Order?

    private let indicator = UKShopStepIndicator()
    private let stage = UIView()
    private var stepViews: [Step: UKShopCheckoutStep] = [:]
    private lazy var addressStep = UKShopAddressStep(shop: shop)
    private lazy var deliveryStep = UKShopDeliveryStep(shop: shop) { [weak self] in
        guard let self else { return }
        self.root?.push(.storeLocator(choosing: true), from: self)
    }
    private let paymentStep = UKShopPaymentStep()
    private lazy var reviewStep = UKShopReviewStep(shop: shop) { [weak self] earlier in self?.go(to: earlier) }
    private let bar = UIView()
    private let continueButton = UKShopButton("Continue to delivery")
    private let placing = UIView()
    private var steps: UIView!
    private var observer: UKObserver?

    private var pickUpStore: Store? {
        ShopAccount.stores.first { $0.id == shop.pickUpStoreId }
    }

    private var totals: Totals {
        shop.totals(option: deliveryStep.option)
    }

    private var stepIsValid: Bool {
        switch step {
        case .address: addressStep.form.isComplete
        case .delivery: deliveryStep.option != .pickUp || pickUpStore != nil
        case .payment: paymentStep.card.isComplete
        case .review: true
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        screenName = "uikit/shop/checkout"
        view.accessibilityIdentifier = "SHP-09"
        title = "Checkout"
        navigationItem.largeTitleDisplayMode = .never
        navigationItem.hidesBackButton = true
        updateBackButton()

        indicator.onSelect = { [weak self] earlier in self?.go(to: earlier) }
        stage.clipsToBounds = true
        steps = UIStackView([indicator, stage], spacing: 0)
        makeBar()
        view.addSubview(steps)
        steps.translatesAutoresizingMaskIntoConstraints = false
        view.keyboardLayoutGuide.usesBottomSafeArea = true
        NSLayoutConstraint.activate([
            steps.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            steps.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            steps.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            steps.bottomAnchor.constraint(equalTo: bar.topAnchor),
        ])

        stepViews = [.address: addressStep, .delivery: deliveryStep, .payment: paymentStep, .review: reviewStep]
        for (_, stepView) in stepViews {
            stage.addSubview(stepView)
            stepView.pin(to: stage)
            stepView.isHidden = true
        }
        addressStep.onReturnFromLastField = { [weak self] in self?.goForward() }
        makePlacingOverlay()
        show(.address, forward: true, animated: false)

        observer = UKObserver { [weak self] in
            guard let self else { return }
            _ = self.shop.bag
            _ = self.shop.promoCode
            _ = self.shop.pickUpStoreId
            self.refresh()
        }
    }

    // MARK: Steps

    private func go(to next: Step) {
        showErrors = false
        show(next, forward: next.rawValue > step.rawValue, animated: true)
    }

    private func show(_ next: Step, forward: Bool, animated: Bool) {
        view.endEditing(true)
        let old = stepViews[step]
        step = next
        indicator.current = next
        guard let new = stepViews[next] else { return }
        new.refresh()
        updateContinue()
        guard animated, let old, old !== new, !UIAccessibility.isReduceMotionEnabled else {
            stepViews.values.forEach { $0.isHidden = $0 !== new }
            UIAccessibility.post(notification: .screenChanged, argument: new)
            return
        }
        // A step slides in from the side it comes from, and the old one leaves the other way.
        let rightToLeft = view.effectiveUserInterfaceLayoutDirection == .rightToLeft
        let distance = stage.bounds.width * (forward ? 1 : -1) * (rightToLeft ? -1 : 1)
        new.isHidden = false
        new.alpha = 0
        new.transform = CGAffineTransform(translationX: distance, y: 0)
        UIView.animate(withDuration: 0.3, delay: 0, options: .curveEaseInOut) {
            new.transform = .identity
            new.alpha = 1
            old.transform = CGAffineTransform(translationX: -distance, y: 0)
            old.alpha = 0
        } completion: { _ in
            old.isHidden = true
            old.transform = .identity
            old.alpha = 1
        }
        UIAccessibility.post(notification: .screenChanged, argument: new)
    }

    private func refresh() {
        guard placedOrder == nil else { return }
        deliveryStep.store = pickUpStore
        reviewStep.update(address: addressStep.form, delivery: deliveryStep.option, store: pickUpStore, card: paymentStep.card, totals: totals)
        stepViews[step]?.refresh()
        updateContinue()
        showEmptyIfNeeded()
    }

    private func updateContinue() {
        continueButton.title = step == .review ? "Place order · \(formatPrice(totals.total))" : step.next
    }

    private func goBack() {
        if placedOrder != nil {
            continueShopping()
        } else if let earlier = Step(rawValue: step.rawValue - 1) {
            go(to: earlier)
        } else {
            navigationController?.popViewController(animated: true)
        }
    }

    private func goForward() {
        guard stepIsValid else {
            showErrors = true
            stepViews[step]?.refresh()
            UIAccessibility.post(notification: .announcement, argument: "Some fields need a look.")
            return
        }
        if let next = Step(rawValue: step.rawValue + 1) {
            if next == .review {
                reviewStep.update(address: addressStep.form, delivery: deliveryStep.option, store: pickUpStore, card: paymentStep.card, totals: totals)
            }
            go(to: next)
        } else {
            confirm()
        }
    }

    // MARK: Placing the order

    /// The system's alert, to confirm the order (catalog row OVL-07).
    private func confirm() {
        let alert = UIAlertController(
            title: "Place your order?",
            message: "You will pay \(formatPrice(totals.total)) with the card ending in \(paymentStep.card.last4). This is a demo: nothing is charged.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Place order", style: .default) { [weak self] _ in self?.placeOrder() })
        alert.addAction(UIAlertAction(title: "Not yet", style: .cancel))
        alert.view.tintColor = UKTheme.primary
        present(alert, animated: true)
    }

    /// The fake payment: a short wait behind a scrim, then the order exists.
    private func placeOrder() {
        continueButton.isEnabled = false
        placing.superview?.bringSubviewToFront(placing)
        placing.isHidden = false
        UIView.animate(withDuration: 0.2) { self.placing.alpha = 1 }
        UIAccessibility.post(notification: .announcement, argument: "Placing your order…")
        let total = totals.total
        Task {
            try? await Task.sleep(for: .milliseconds(1200))
            UIView.animate(withDuration: 0.2) { self.placing.alpha = 0 } completion: { _ in self.placing.isHidden = true }
            let order = shop.placeOrder(total: total)
            showConfirmation(order)
        }
    }

    private func showConfirmation(_ order: Order) {
        placedOrder = order
        title = "Order placed"
        updateBackButton()
        let confirmation = UKShopOrderConfirmation(order: order, signedIn: shop.signedIn) { [weak self] in
            self?.continueShopping()
        } seeOrders: { [weak self] in
            self?.root?.resetBag()
            self?.root?.show(.profile)
        }
        confirmation.alpha = 0
        view.addSubview(confirmation)
        confirmation.pin(to: view.safeAreaLayoutGuide)
        UIView.animate(withDuration: UIAccessibility.isReduceMotionEnabled ? 0 : 0.3) {
            confirmation.alpha = 1
            self.steps.alpha = 0
            self.bar.alpha = 0
        } completion: { _ in
            self.steps.isHidden = true
            self.bar.isHidden = true
            confirmation.play()
        }
        UIAccessibility.post(notification: .screenChanged, argument: confirmation)
    }

    private func continueShopping() {
        root?.resetBag()
        root?.showHome()
    }

    private func updateBackButton() {
        let placed = placedOrder != nil
        navigationItem.leftBarButtonItem = backItem(label: placed ? "Close" : "Back", id: "SHP-09-back", symbol: placed ? "xmark" : "chevron.backward") { [weak self] in
            self?.goBack()
        }
    }

    // MARK: Parts

    private func makeBar() {
        continueButton.accessibilityIdentifier = "SHP-09-continue"
        continueButton.addAction(UIAction { [weak self] _ in self?.goForward() }, for: .primaryActionTriggered)
        bar.backgroundColor = UKTheme.surfaceContainerLow
        let line = UKShopLine()
        bar.addSubview(line)
        bar.addSubview(continueButton)
        view.addSubview(bar)
        [bar, line, continueButton].forEach { $0.translatesAutoresizingMaskIntoConstraints = false }
        NSLayoutConstraint.activate([
            bar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bar.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            line.topAnchor.constraint(equalTo: bar.topAnchor),
            line.leadingAnchor.constraint(equalTo: bar.leadingAnchor),
            line.trailingAnchor.constraint(equalTo: bar.trailingAnchor),
            continueButton.topAnchor.constraint(equalTo: bar.topAnchor, constant: 12),
            continueButton.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            continueButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),
            // Above the keyboard while one shows, above the bottom edge otherwise.
            continueButton.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor, constant: -12),
        ])
    }

    private func makePlacingOverlay() {
        placing.backgroundColor = UIColor.black.withAlphaComponent(0.4)
        placing.accessibilityIdentifier = "SHP-09-placing"
        placing.alpha = 0
        placing.isHidden = true
        let spinner = UIActivityIndicatorView(style: .large)
        spinner.color = UKTheme.onSurface
        spinner.startAnimating()
        let text = UKLabel("Placing your order…", style: .bodyLarge)
        let row = UIStackView([spinner, text], axis: .horizontal, spacing: 16, alignment: .center)
        let card = UKPaddingView(row, insets: NSDirectionalEdgeInsets(top: 24, leading: 24, bottom: 24, trailing: 24))
        card.backgroundColor = UKTheme.surfaceContainerHigh
        UKShopStyle.round(card, Radius.large)
        placing.addSubview(card)
        card.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: placing.centerXAnchor),
            card.centerYAnchor.constraint(equalTo: placing.centerYAnchor),
            card.leadingAnchor.constraint(greaterThanOrEqualTo: placing.leadingAnchor, constant: 24),
        ])
        // Over the navigation bar too, as the SwiftUI scrim is.
        if let window = navigationController?.view {
            window.addSubview(placing)
            placing.pin(to: window)
        } else {
            view.addSubview(placing)
            placing.pin(to: view)
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if isMovingFromParent || navigationController == nil {
            placing.removeFromSuperview()
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if placing.superview == nil, let host = navigationController?.view {
            host.addSubview(placing)
            placing.pin(to: host)
        }
    }

    private var emptyView: UIView?

    /// The bag can empty while the checkout is open, with Undo gone: then there is nothing to
    /// check out.
    private func showEmptyIfNeeded() {
        let empty = shop.bag.isEmpty && placedOrder == nil
        steps.isHidden = empty
        bar.isHidden = empty
        if empty, emptyView == nil {
            var configuration = UIContentUnavailableConfiguration.empty()
            configuration.text = "Nothing to check out"
            configuration.textProperties.font = AppTextStyle.headlineSmall.uiFont
            configuration.textProperties.color = UKTheme.onSurface
            configuration.secondaryText = "Your bag is empty."
            configuration.secondaryTextProperties.color = UKTheme.onSurfaceVariant
            var button = UIButton.Configuration.bordered()
            button.title = "Back"
            button.baseForegroundColor = UKTheme.primary
            configuration.button = button
            configuration.buttonProperties.primaryAction = UIAction { [weak self] _ in
                self?.navigationController?.popViewController(animated: true)
            }
            let emptyView = UIContentUnavailableView(configuration: configuration)
            view.addSubview(emptyView)
            emptyView.pin(to: view.safeAreaLayoutGuide)
            self.emptyView = emptyView
        }
        emptyView?.isHidden = !empty
    }
}

/// What every step of the checkout has: whether it shows what is wrong, and a way to draw itself
/// again from the state.
class UKShopCheckoutStep: UIView {
    var showErrors = false

    func refresh() {}
}

/// The four steps in a row: done, active and still to come. A finished step can be tapped to go
/// back to it (catalog row PRG-04).
final class UKShopStepIndicator: UIView {
    var current = UKShopCheckoutController.Step.address {
        didSet { update(animated: oldValue != current) }
    }

    var onSelect: (UKShopCheckoutController.Step) -> Void = { _ in }

    private var items: [(button: UKPressableControl, circle: UIView, number: UILabel, check: UIImageView, title: UILabel)] = []

    init() {
        super.init(frame: .zero)
        let row = UIStackView([], axis: .horizontal, distribution: .fillEqually)
        for step in UKShopCheckoutController.Step.allCases {
            let button = UKPressableControl()
            let circle = UIView()
            circle.layer.cornerRadius = 12
            circle.isUserInteractionEnabled = false
            let number = UKLabel("\(step.rawValue + 1)", style: .labelMedium, lines: 1)
            number.textAlignment = .center
            let check = UIImageView(image: UIImage(systemName: "checkmark", withConfiguration: UIImage.SymbolConfiguration(pointSize: 11, weight: .bold)))
            check.tintColor = UKTheme.onPrimary
            check.contentMode = .center
            circle.addSubview(number)
            number.pin(to: circle)
            circle.addSubview(check)
            check.pin(to: circle)
            circle.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                circle.widthAnchor.constraint(equalToConstant: 24),
                circle.heightAnchor.constraint(equalToConstant: 24),
            ])
            let title = UKLabel(step.title, style: .labelMedium, lines: 1)
            let stack = UIStackView([circle, title], spacing: 6, alignment: .center)
            stack.isUserInteractionEnabled = false
            button.addSubview(stack)
            stack.pin(to: button)
            button.isAccessibilityElement = true
            button.addAction(UIAction { [weak self] _ in self?.onSelect(step) }, for: .primaryActionTriggered)
            row.addArrangedSubview(button)
            items.append((button, circle, number, check, title))
        }
        addSubview(row)
        row.pin(to: self, insets: NSDirectionalEdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
        accessibilityIdentifier = "SHP-09-steps"
        update(animated: false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func update(animated: Bool) {
        let apply = {
            for (index, item) in self.items.enumerated() {
                guard let step = UKShopCheckoutController.Step(rawValue: index) else { continue }
                let done = index < self.current.rawValue
                let active = step == self.current
                item.circle.backgroundColor = done || active ? UKTheme.primary : UKTheme.surfaceVariant
                item.check.isHidden = !done
                item.number.isHidden = done
                item.number.textColor = active ? UKTheme.onPrimary : UKTheme.onSurfaceVariant
                item.title.textColor = active ? UKTheme.onSurface : UKTheme.onSurfaceVariant
                // Only a finished step can be tapped.
                item.button.isUserInteractionEnabled = done
                item.button.accessibilityLabel = "Step \(index + 1), \(step.title)" + (done ? ", done" : "")
                item.button.accessibilityTraits = done ? .button : (active ? .selected : .staticText)
            }
        }
        if animated, !UIAccessibility.isReduceMotionEnabled {
            UIView.transition(with: self, duration: 0.2, options: .transitionCrossDissolve, animations: apply)
        } else {
            apply()
        }
    }
}
