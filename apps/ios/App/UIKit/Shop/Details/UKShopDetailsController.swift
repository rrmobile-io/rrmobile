import UIKit

/// SHP-07: one product.
///
/// The busiest screen of the shop for a recorder: a photo pager with zoom, a video, a web view
/// in a sheet, pickers, a stepper, a part that opens and closes, a bar that stays at the bottom,
/// a snackbar with an action, and a photo that grows from the list into the screen.
final class UKShopDetailsController: UKShopScreen, UICollectionViewDelegate {
    private static let care = [
        "Our model is 177 cm tall and wears size S",
        "Machine wash cold on a gentle cycle",
        "Do not tumble dry",
        "Iron on low heat, inside out",
        "Free returns within 30 days",
    ]

    private let product: Product
    private var colorIndex = 0
    private var size: String?
    private var quantity = 1

    private let colorTitle = UKLabel(style: .titleMedium)
    private var colorButtons: [UKShopColorButton] = []
    private var sizeButtons: [(size: String, button: UKShopSizeButton)] = []
    private let quantityLabel = UKLabel(style: .titleLarge, lines: 1)
    private let stepper = UIStepper()
    private let totalLabel = UKLabel(style: .titleLarge, lines: 1)
    private let snackbar = UKShopSnackbar()
    private let video = UKShopVideoView()
    private var related: UKShopSizedCollectionView!
    private var relatedSource: UICollectionViewDiffableDataSource<Int, Int>!

    init(root: UKShopController, product: Product) {
        self.product = product
        // A product with one size has it chosen from the start.
        size = product.sizes.count == 1 ? product.sizes[0] : nil
        super.init(root: root)
    }

    /// Six other products, those of the same category first.
    private var relatedProducts: [Product] {
        let others = ShopData.products.filter { $0.number != product.number }
        let sorted = others.filter { $0.categoryId == product.categoryId } + others.filter { $0.categoryId != product.categoryId }
        return Array(sorted.prefix(6))
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        screenName = "uikit/shop/details"
        view.accessibilityIdentifier = "SHP-07"
        navigationItem.largeTitleDisplayMode = .never
        let favorite = UKShopFavoriteButton()
        favorite.show(product.number, in: shop, id: "SHP-07-favorite")
        addTrailingItems([bagItem(id: "SHP-07-bag"), UIBarButtonItem(customView: favorite)])

        let bar = makeBottomBar()
        view.addSubview(bar)
        bar.translatesAutoresizingMaskIntoConstraints = false

        let scroll = UIScrollView()
        scroll.alwaysBounceVertical = true
        view.addSubview(scroll)
        scroll.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: bar.topAnchor),
            bar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bar.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        // The snackbar sits right above the bar, over the page, so the page does not move when a
        // message comes and goes.
        snackbar.attach(to: view, above: bar.topAnchor)

        let pager = UKShopPhotoPager(product: product)

        let info = UIStackView([], spacing: 0)
        info.addArrangedSubview(spaced(makeTags(), top: 20))
        let brand = UKLabel(product.brand.uppercased(), style: .labelMedium, color: UKTheme.onSurfaceVariant)
        info.addArrangedSubview(spaced(brand, top: 8))
        info.addArrangedSubview(UKLabel(product.name, style: .headlineMedium))
        let price = UKShopPriceView(large: true)
        price.show(product)
        let rating = UKShopRatingView()
        rating.show(rating: product.rating, count: product.reviewCount)
        let filler = UIView()
        filler.setContentHuggingPriority(.init(1), for: .horizontal)
        info.addArrangedSubview(spaced(UIStackView([price, filler, rating], axis: .horizontal, spacing: 8, alignment: .center), top: 8))
        info.addArrangedSubview(divider())
        info.addArrangedSubview(makeColorPicker())
        info.addArrangedSubview(spaced(makeSizePicker(), top: 20))
        info.addArrangedSubview(spaced(makeQuantityStepper(), top: 20))
        info.addArrangedSubview(divider())
        info.addArrangedSubview(UKLabel("See it move", style: .titleMedium))
        info.addArrangedSubview(spaced(video, top: 12))
        info.addArrangedSubview(divider())
        info.addArrangedSubview(makeDescription())
        info.addArrangedSubview(divider())
        info.addArrangedSubview(makeReviews())
        info.addArrangedSubview(divider())
        info.addArrangedSubview(UKLabel("You may also like", style: .titleMedium))
        let infoHolder = UKPaddingView(info, insets: NSDirectionalEdgeInsets(top: 0, leading: 20, bottom: 12, trailing: 20))

        related = makeRelated()
        let page = UIStackView([pager, infoHolder, related], spacing: 0)
        page.setCustomSpacing(0, after: pager)
        scroll.addSubview(page)
        page.pin(to: scroll.contentLayoutGuide, insets: NSDirectionalEdgeInsets(top: 0, leading: 0, bottom: 24, trailing: 0))
        page.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor).isActive = true
        pager.photosHeightAnchor.constraint(equalTo: scroll.frameLayoutGuide.heightAnchor, multiplier: 0.55).isActive = true

        updateColor()
        updateSize()
        updateQuantity(animated: false)
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        video.pause()
    }

    private func spaced(_ view: UIView, top: CGFloat) -> UIView {
        UKPaddingView(view, insets: NSDirectionalEdgeInsets(top: top, leading: 0, bottom: 0, trailing: 0))
    }

    private func divider() -> UIView {
        UKPaddingView(UKShopLine(), insets: NSDirectionalEdgeInsets(top: 24, leading: 0, bottom: 24, trailing: 0))
    }

    private func makeTags() -> UIView {
        let tags = UKShopTagsView()
        tags.show(product)
        return UIStackView([tags, UIView()], axis: .horizontal)
    }

    // MARK: Pickers

    /// One circle per colour; one of them is always chosen (catalog row SEL-04).
    private func makeColorPicker() -> UIView {
        for (index, color) in product.colors.enumerated() {
            let button = UKShopColorButton(color) { [weak self] in
                self?.colorIndex = index
                self?.updateColor()
            }
            button.accessibilityIdentifier = "SHP-07-color-\(index)"
            colorButtons.append(button)
        }
        let row = UIStackView(colorButtons + [UIView()], axis: .horizontal, spacing: 12)
        row.accessibilityIdentifier = "SHP-07-colors"
        return UIStackView([colorTitle, row], spacing: 12)
    }

    private func updateColor() {
        colorTitle.text = "Colour: \(product.colors[colorIndex].name)"
        for (index, button) in colorButtons.enumerated() {
            button.isOn = index == colorIndex
        }
    }

    private func makeSizePicker() -> UIView {
        let title = UKLabel("Size", style: .titleMedium, lines: 1)
        let guide = UKShopButton("Size guide", kind: .text, symbol: "ruler") { [weak self] in self?.showSizeGuide() }
        guide.accessibilityIdentifier = "SHP-07-size-guide-open"
        let filler = UIView()
        filler.setContentHuggingPriority(.init(1), for: .horizontal)
        let header = UIStackView([title, filler, guide], axis: .horizontal, alignment: .center)
        let flow = UKShopFlowView(spacing: 8)
        for option in product.sizes {
            let button = UKShopSizeButton(option) { [weak self] in
                self?.size = option
                self?.updateSize()
            }
            button.accessibilityIdentifier = "SHP-07-size-\(option)"
            sizeButtons.append((option, button))
        }
        flow.setViews(sizeButtons.map(\.button))
        flow.accessibilityIdentifier = "SHP-07-sizes"
        return UIStackView([header, flow], spacing: 4)
    }

    private func updateSize() {
        for (option, button) in sizeButtons {
            button.isOn = option == size
        }
    }

    /// The system's stepper, with the number beside it (catalog row SEL-08).
    private func makeQuantityStepper() -> UIView {
        let title = UKLabel("Quantity", style: .titleMedium, lines: 1)
        quantityLabel.font = UKShopStyle.monospacedDigits(.titleLarge)
        quantityLabel.accessibilityIdentifier = "SHP-07-quantity"
        stepper.minimumValue = 1
        stepper.maximumValue = Double(ShopState.maxQuantity)
        stepper.value = 1
        stepper.accessibilityLabel = "Quantity"
        stepper.accessibilityIdentifier = "SHP-07-quantity-stepper"
        stepper.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.quantity = Int(self.stepper.value)
            self.updateQuantity(animated: true)
        }, for: .valueChanged)
        let filler = UIView()
        filler.setContentHuggingPriority(.init(1), for: .horizontal)
        let row = UIStackView([title, filler, quantityLabel, stepper], axis: .horizontal, spacing: 0, alignment: .center)
        row.setCustomSpacing(12, after: quantityLabel)
        return row
    }

    private var shownQuantity = 1

    private func updateQuantity(animated: Bool) {
        if animated, quantity != shownQuantity {
            UKShopRoll.roll(quantityLabel, up: quantity > shownQuantity)
            UKShopRoll.roll(totalLabel, up: quantity > shownQuantity)
        }
        shownQuantity = quantity
        quantityLabel.text = "\(quantity)"
        totalLabel.text = formatPrice(product.price * quantity)
    }

    // MARK: Text

    private func makeDescription() -> UIView {
        let text = UKLabel(product.description, style: .bodyLarge, color: UKTheme.onSurfaceVariant)
        text.accessibilityIdentifier = "SHP-07-description"
        let care = UIStackView(Self.care.map { UKLabel("• " + $0, style: .bodyLarge, color: UKTheme.onSurfaceVariant) }, spacing: 4)
        let careHolder = UKPaddingView(care, insets: NSDirectionalEdgeInsets(top: 8, leading: 0, bottom: 0, trailing: 0))
        careHolder.isHidden = true
        let toggle = UKShopDisclosure("Details and care") { open in
            UIView.animate(withDuration: UIAccessibility.isReduceMotionEnabled ? 0 : 0.25) {
                careHolder.isHidden = !open
                careHolder.alpha = open ? 1 : 0
                careHolder.superview?.layoutIfNeeded()
            }
        }
        toggle.accessibilityIdentifier = "SHP-07-description-toggle"
        let stack = UIStackView([UKLabel("Description", style: .titleMedium), text, toggle, careHolder], spacing: 8)
        stack.setCustomSpacing(4, after: toggle)
        stack.setCustomSpacing(12, after: text)
        stack.setCustomSpacing(0, after: toggle)
        return stack
    }

    private func makeReviews() -> UIView {
        let title = UKLabel("Reviews", style: .titleMedium, lines: 1)
        let rating = UKShopRatingView()
        rating.show(rating: product.rating, count: product.reviewCount)
        let filler = UIView()
        filler.setContentHuggingPriority(.init(1), for: .horizontal)
        let header = UIStackView([title, filler, rating], axis: .horizontal, alignment: .center)
        var rows: [UIView] = []
        for (index, review) in ShopData.reviews.enumerated() {
            if index > 0 { rows.append(UKShopLine()) }
            rows.append(UKShopReviewRow(review))
        }
        let list = UIStackView(rows, spacing: 0)
        list.accessibilityIdentifier = "SHP-07-reviews"
        return UIStackView([header, list], spacing: 8)
    }

    // MARK: Related products

    private func makeRelated() -> UKShopSizedCollectionView {
        let layout = UICollectionViewCompositionalLayout { _, _ in
            let size = NSCollectionLayoutSize(widthDimension: .absolute(150), heightDimension: .estimated(280))
            let group = NSCollectionLayoutGroup.horizontal(layoutSize: size, subitems: [NSCollectionLayoutItem(layoutSize: size)])
            let section = NSCollectionLayoutSection(group: group)
            section.interGroupSpacing = 12
            section.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20)
            section.orthogonalScrollingBehavior = .continuous
            return section
        }
        let view = UKShopSizedCollectionView(frame: .zero, collectionViewLayout: layout)
        view.accessibilityIdentifier = "SHP-07-related"
        view.delegate = self
        let registration = UKShopProductCell.registration(prefix: "SHP-07-related", shop: shop)
        relatedSource = UICollectionViewDiffableDataSource(collectionView: view) { collectionView, indexPath, number in
            collectionView.dequeueConfiguredReusableCell(using: registration, for: indexPath, item: number)
        }
        var snapshot = NSDiffableDataSourceSnapshot<Int, Int>()
        snapshot.appendSections([0])
        snapshot.appendItems(relatedProducts.map(\.number))
        relatedSource.apply(snapshot, animatingDifferences: false)
        return view
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard let number = relatedSource.itemIdentifier(for: indexPath) else { return }
        root?.push(.details(number, from: "details-related"), from: self) { [weak collectionView, weak self] in
            guard let collectionView, let path = self?.relatedSource.indexPath(for: number) else { return nil }
            return (collectionView.cellForItem(at: path) as? UKShopProductCell)?.photo
        }
    }

    // MARK: The bottom bar

    private func makeBottomBar() -> UIView {
        let caption = UKLabel("Total", style: .labelMedium, color: UKTheme.onSurfaceVariant, lines: 1)
        totalLabel.font = UKShopStyle.monospacedDigits(.titleLarge)
        totalLabel.clipsToBounds = true
        let total = UIStackView([caption, totalLabel], spacing: 0)
        let add = UKShopButton("Add to bag", symbol: "bag") { [weak self] in self?.addToBag() }
        add.accessibilityIdentifier = "SHP-07-add"
        add.minimumHeight = 52
        add.horizontalPadding = 24
        add.setContentHuggingPriority(.required, for: .horizontal)
        let filler = UIView()
        filler.setContentHuggingPriority(.init(1), for: .horizontal)
        let row = UIStackView([total, filler, add], axis: .horizontal, spacing: 12, alignment: .center)

        let bar = UIView()
        bar.backgroundColor = UKTheme.surfaceContainerLow
        bar.accessibilityIdentifier = "SHP-07-bottom-bar"
        let line = UKShopLine()
        bar.addSubview(line)
        bar.addSubview(row)
        line.translatesAutoresizingMaskIntoConstraints = false
        row.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            line.topAnchor.constraint(equalTo: bar.topAnchor),
            line.leadingAnchor.constraint(equalTo: bar.leadingAnchor),
            line.trailingAnchor.constraint(equalTo: bar.trailingAnchor),
            row.topAnchor.constraint(equalTo: bar.topAnchor, constant: 10),
            row.leadingAnchor.constraint(equalTo: bar.safeAreaLayoutGuide.leadingAnchor, constant: 20),
            row.trailingAnchor.constraint(equalTo: bar.safeAreaLayoutGuide.trailingAnchor, constant: -20),
            row.bottomAnchor.constraint(equalTo: bar.safeAreaLayoutGuide.bottomAnchor, constant: -10),
        ])
        return bar
    }

    private func addToBag() {
        guard let size else {
            snackbar.show(ShopNotice(message: "Choose a size first.", seconds: 2.5))
            return
        }
        let added = quantity
        let lineId = shop.addToBag(productNumber: product.number, color: product.colors[colorIndex].name, size: size, quantity: added)
        Recording.addCustomEvent("add-to-bag", payload: ["productNumber": product.number, "quantity": added])
        snackbar.show(ShopNotice(
            message: "Added \(added) × \(product.name) (\(size)) to your bag.",
            actionTitle: "Undo",
            action: { [shop] in shop.takeFromBag(lineId: lineId, quantity: added) },
            seconds: 6
        ))
    }

    // MARK: The size guide

    private func showSizeGuide() {
        let guide = UKNavigationController(rootViewController: UKShopSizeGuideController())
        present(guide, animated: true)
    }
}

/// A colour of the product: a filled circle in a ring that shows when it is chosen.
private final class UKShopColorButton: UKPressableControl {
    var isOn = false {
        didSet { update() }
    }

    private let ring = UIView()
    private let fill = UIView()

    init(_ color: ProductColor, action: @escaping () -> Void) {
        super.init(frame: .zero)
        ring.isUserInteractionEnabled = false
        ring.layer.cornerRadius = 20
        ring.layer.borderWidth = 2
        fill.isUserInteractionEnabled = false
        fill.backgroundColor = color.ukShopColor
        fill.layer.cornerRadius = 16
        fill.layer.borderWidth = 1
        addSubview(ring)
        ring.pin(to: self)
        addSubview(fill)
        fill.pin(to: self, insets: NSDirectionalEdgeInsets(top: 4, leading: 4, bottom: 4, trailing: 4))
        translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: 40),
            heightAnchor.constraint(equalToConstant: 40),
        ])
        isAccessibilityElement = true
        accessibilityLabel = color.name
        addAction(UIAction { _ in action() }, for: .primaryActionTriggered)
        UKShopStyle.onThemeChange(of: self) { [weak self] _ in self?.update() }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func update() {
        fill.layer.borderColor = UKTheme.outlineVariant.resolvedColor(with: traitCollection).cgColor
        ring.layer.borderColor = (isOn ? UKTheme.primary : .clear).resolvedColor(with: traitCollection).cgColor
        accessibilityTraits = isOn ? [.button, .selected] : .button
    }
}

/// A size: a box with the size in it, filled with ink when it is chosen.
private final class UKShopSizeButton: UKPressableControl {
    var isOn = false {
        didSet { update() }
    }

    private let label: UKLabel

    init(_ size: String, action: @escaping () -> Void) {
        label = UKLabel(size, style: .labelLarge, lines: 1)
        super.init(frame: .zero)
        UKShopStyle.round(self, Radius.small)
        label.isUserInteractionEnabled = false
        addSubview(label)
        label.pin(to: self, insets: NSDirectionalEdgeInsets(top: 12, leading: 18, bottom: 12, trailing: 18))
        isAccessibilityElement = true
        accessibilityLabel = size
        addAction(UIAction { _ in action() }, for: .primaryActionTriggered)
        UKShopStyle.onThemeChange(of: self) { [weak self] _ in self?.update() }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func update() {
        backgroundColor = isOn ? UKTheme.primary : UKTheme.background
        label.textColor = isOn ? UKTheme.onPrimary : UKTheme.onSurface
        layer.borderWidth = isOn ? 0 : 1
        layer.borderColor = UKTheme.outline.resolvedColor(with: traitCollection).cgColor
        accessibilityTraits = isOn ? [.button, .selected] : .button
    }
}

/// A title that opens and closes the part below it, with a chevron that turns (catalog row SRF-08).
private final class UKShopDisclosure: UKPressableControl {
    private var isOpen = false
    private let chevron = UIImageView(image: UIImage(systemName: "chevron.forward", withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .semibold)))
    private let title: String

    init(_ title: String, changed: @escaping (Bool) -> Void) {
        self.title = title
        super.init(frame: .zero)
        let label = UKLabel(title, style: .titleSmall)
        chevron.tintColor = UKTheme.primary
        chevron.setContentHuggingPriority(.required, for: .horizontal)
        let filler = UIView()
        filler.setContentHuggingPriority(.init(1), for: .horizontal)
        let row = UIStackView([label, filler, chevron], axis: .horizontal, spacing: 8, alignment: .center)
        row.isUserInteractionEnabled = false
        addSubview(row)
        row.pin(to: self, insets: NSDirectionalEdgeInsets(top: 10, leading: 0, bottom: 10, trailing: 0))
        isAccessibilityElement = true
        accessibilityLabel = title
        accessibilityTraits = .button
        addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.isOpen.toggle()
            self.turnChevron(animated: true)
            changed(self.isOpen)
        }, for: .primaryActionTriggered)
        turnChevron(animated: false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        turnChevron(animated: false)
    }

    private func turnChevron(animated: Bool) {
        // The chevron points to the trailing side when closed, and down when open.
        let rightToLeft = effectiveUserInterfaceLayoutDirection == .rightToLeft
        let angle: CGFloat = isOpen ? (rightToLeft ? -.pi / 2 : .pi / 2) : 0
        chevron.image = UIImage(systemName: rightToLeft ? "chevron.backward" : "chevron.forward", withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .semibold))
        let apply = { self.chevron.transform = CGAffineTransform(rotationAngle: angle) }
        if animated, !UIAccessibility.isReduceMotionEnabled {
            UIView.animate(withDuration: 0.25, animations: apply)
        } else {
            apply()
        }
        accessibilityValue = isOpen ? "Expanded" : "Collapsed"
    }
}

/// One review: who wrote it, when, the stars, a title and the text.
private final class UKShopReviewRow: UIView {
    init(_ review: Review) {
        super.init(frame: .zero)
        let avatar = UKShopAvatar(url: DemoImages.url(review.avatarSlot), size: 36)
        let who = UIStackView([
            UKLabel(review.author, style: .titleSmall),
            UKLabel(review.date, style: .bodySmall, color: UKTheme.onSurfaceVariant),
        ], spacing: 0)
        let stars = UIStackView([], axis: .horizontal, spacing: 1)
        for star in 0..<5 {
            let image = UIImageView(image: UIImage(systemName: "star.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 12)))
            image.tintColor = star < review.rating ? UKTheme.accent : UKTheme.outlineVariant
            stars.addArrangedSubview(image)
        }
        stars.isAccessibilityElement = true
        stars.accessibilityLabel = "\(review.rating) of 5 stars"
        stars.setContentHuggingPriority(.required, for: .horizontal)
        let filler = UIView()
        filler.setContentHuggingPriority(.init(1), for: .horizontal)
        let header = UIStackView([avatar, who, filler, stars], axis: .horizontal, spacing: 12, alignment: .center)
        let text = UIStackView([
            UKLabel(review.title, style: .titleSmall),
            UKLabel(review.body, style: .bodyMedium, color: UKTheme.onSurfaceVariant),
        ], spacing: 2)
        let stack = UIStackView([header, text], spacing: 8)
        addSubview(stack)
        stack.pin(to: self, insets: NSDirectionalEdgeInsets(top: 14, leading: 0, bottom: 14, trailing: 0))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}
