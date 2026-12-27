import UIKit

/// SHP-04: the shop's home.
///
/// For a recorder: a carousel that snaps from card to card, a row of chips that filters the grid
/// below, a row that scrolls sideways inside a page that scrolls down, a badge that counts, and
/// many network images. The carousel, the "New in" row and the grid are collection views with a
/// compositional layout inside the page's scroll view; the two rows scroll sideways in sections
/// of their own (`orthogonalScrollingBehavior`).
final class UKShopHomeController: UKShopScreen, UICollectionViewDelegate {
    private struct Hero {
        let slot: String
        let kicker: String
        let title: String
        let categoryId: String
    }

    private static let heroes = [
        Hero(slot: "hero-01", kicker: "New season", title: "The evening edit", categoryId: "dresses"),
        Hero(slot: "hero-02", kicker: "Carry it all", title: "Bags that work", categoryId: "bags"),
        Hero(slot: "hero-03", kicker: "Summer shade", title: "Sunglasses", categoryId: "sunglasses"),
    ]

    /// The category whose chip is on; nil for "All".
    private var selectedCategory: String?
    private var heroPage = 0

    private let greeting = UKLabel(style: .headlineMedium)
    private var hero: UKShopSizedCollectionView!
    private var heroDots: [UIView] = []
    private var heroDotWidths: [NSLayoutConstraint] = []
    private var chips: [(id: String?, chip: UKShopChip)] = []
    private var newIn: UKShopSizedCollectionView!
    private var grid: UKShopSizedCollectionView!
    private var gridHeader: UKShopSectionHeader!
    private var heroSource: UICollectionViewDiffableDataSource<Int, Int>!
    private var newInSource: UICollectionViewDiffableDataSource<Int, Int>!
    private var gridSource: UICollectionViewDiffableDataSource<Int, Int>!
    private var observer: UKObserver?

    private var gridProducts: [Product] {
        ShopData.featured.filter { selectedCategory == nil || $0.categoryId == selectedCategory }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        screenName = "uikit/shop/home"
        view.accessibilityIdentifier = "SHP-04"
        navigationItem.largeTitleDisplayMode = .never
        navigationItem.titleView = UKShopWordmark()
        navigationItem.leftBarButtonItem = backItem(label: "Leave the shop", id: "SHP-04-leave") { [weak self] in
            self?.root?.leaveShop()
        }
        let search = UIBarButtonItem(image: UIImage(systemName: "magnifyingglass"), primaryAction: UIAction { [weak self] _ in
            self?.root?.openSearch()
        })
        search.accessibilityLabel = "Search"
        search.accessibilityIdentifier = "SHP-04-search"
        addTrailingItems([bagItem(id: "SHP-04-bag"), search])

        let scroll = UIScrollView()
        scroll.alwaysBounceVertical = true
        view.addSubview(scroll)
        scroll.pin(to: view)

        hero = makeHero()
        newIn = makeNewIn()
        grid = makeGrid()
        let newHeader = UKShopSectionHeader("New in", id: "SHP-04-see-new") { [weak self] in
            guard let self else { return }
            self.root?.push(.listing(categoryId: nil), from: self)
        }
        gridHeader = UKShopSectionHeader("For you", id: "SHP-04-see-grid") { [weak self] in
            guard let self else { return }
            self.root?.push(.listing(categoryId: self.selectedCategory), from: self)
        }

        let stack = UIStackView([
            padded(greeting, top: 8, bottom: 12),
            hero,
            makeDots(),
            makeChips(),
            padded(newHeader),
            newIn,
            padded(makeBanner(), top: 16, bottom: 16),
            padded(gridHeader),
            grid,
        ], spacing: 0)
        stack.setCustomSpacing(10, after: hero)
        scroll.addSubview(stack)
        stack.pin(to: scroll.contentLayoutGuide)
        stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor).isActive = true

        observer = UKObserver { [weak self] in
            guard let self else { return }
            self.greeting.text = self.shop.signedIn ? "Hello, \(ShopAccount.customer.firstName)." : "Hello, guest."
        }
        showGrid(animated: false)
    }

    private func padded(_ view: UIView, top: CGFloat = 0, bottom: CGFloat = 0) -> UIView {
        UKPaddingView(view, insets: NSDirectionalEdgeInsets(top: top, leading: 16, bottom: bottom, trailing: 16))
    }

    // MARK: The carousel

    /// Three wide cards that snap into place one at a time, with dots below (catalog row SCR-08).
    private func makeHero() -> UKShopSizedCollectionView {
        let layout = UICollectionViewCompositionalLayout { [weak self] _, environment in
            let width = min(environment.container.effectiveContentSize.width - 56, 420)
            let size = NSCollectionLayoutSize(widthDimension: .absolute(width), heightDimension: .absolute(240))
            let group = NSCollectionLayoutGroup.horizontal(layoutSize: size, subitems: [NSCollectionLayoutItem(layoutSize: size)])
            let section = NSCollectionLayoutSection(group: group)
            section.interGroupSpacing = 8
            section.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16)
            section.orthogonalScrollingBehavior = .groupPaging
            section.visibleItemsInvalidationHandler = { items, offset, environment in
                // The card nearest the middle is the one in place.
                let middle = offset.x + environment.container.contentSize.width / 2
                guard let nearest = items.min(by: { abs($0.frame.midX - middle) < abs($1.frame.midX - middle) }) else { return }
                MainActor.assumeIsolated { self?.setHeroPage(nearest.indexPath.item) }
            }
            return section
        }
        let view = UKShopSizedCollectionView(frame: .zero, collectionViewLayout: layout)
        view.accessibilityIdentifier = "SHP-04-hero"
        view.delegate = self
        let registration = UICollectionView.CellRegistration<UKShopHeroCell, Int> { cell, _, index in
            let hero = Self.heroes[index]
            cell.show(slot: hero.slot, kicker: hero.kicker, title: hero.title)
            cell.accessibilityIdentifier = "SHP-04-hero-\(index)"
        }
        heroSource = UICollectionViewDiffableDataSource(collectionView: view) { collectionView, indexPath, index in
            collectionView.dequeueConfiguredReusableCell(using: registration, for: indexPath, item: index)
        }
        var snapshot = NSDiffableDataSourceSnapshot<Int, Int>()
        snapshot.appendSections([0])
        snapshot.appendItems(Array(Self.heroes.indices))
        heroSource.apply(snapshot, animatingDifferences: false)
        return view
    }

    private func makeDots() -> UIView {
        let row = UIStackView([], axis: .horizontal, spacing: 6, alignment: .center)
        for _ in Self.heroes {
            let dot = UIView()
            dot.layer.cornerRadius = 4
            dot.translatesAutoresizingMaskIntoConstraints = false
            let width = dot.widthAnchor.constraint(equalToConstant: 8)
            NSLayoutConstraint.activate([width, dot.heightAnchor.constraint(equalToConstant: 8)])
            row.addArrangedSubview(dot)
            heroDots.append(dot)
            heroDotWidths.append(width)
        }
        row.accessibilityElementsHidden = true
        let holder = UIStackView([row], spacing: 0, alignment: .center)
        updateDots()
        return holder
    }

    private func setHeroPage(_ page: Int) {
        guard page != heroPage else { return }
        heroPage = page
        UIView.animate(withDuration: 0.2, delay: 0, options: .curveEaseOut) {
            self.updateDots()
            self.heroDots.first?.superview?.layoutIfNeeded()
        }
    }

    private func updateDots() {
        for (index, dot) in heroDots.enumerated() {
            dot.backgroundColor = index == heroPage ? UKTheme.primary : UKTheme.outlineVariant
            heroDotWidths[index].constant = index == heroPage ? 22 : 8
        }
    }

    // MARK: The chips

    private func makeChips() -> UIView {
        let all = UKShopChip("All", isOn: true) { [weak self] in self?.select(nil) }
        all.accessibilityIdentifier = "SHP-04-category-all"
        chips = [(nil, all)]
        for category in ShopData.categories {
            let picture = UKShopAvatar(url: DemoImages.url(category.imageSlot), size: 22)
            let chip = UKShopChip(category.name, leading: picture) { [weak self] in
                guard let self else { return }
                // Tapping the chip that is on goes back to "All".
                self.select(self.selectedCategory == category.id ? nil : category.id)
            }
            chip.accessibilityIdentifier = "SHP-04-category-\(category.id)"
            chips.append((category.id, chip))
        }
        let row = UIStackView(chips.map(\.chip), axis: .horizontal, spacing: 8, alignment: .center)
        let scroll = UKShopSidewaysScroll(row, vertical: 16)
        scroll.accessibilityIdentifier = "SHP-04-categories"
        return scroll
    }

    private func select(_ category: String?) {
        selectedCategory = category
        for (id, chip) in chips {
            chip.isOn = id == category
        }
        gridHeader.titleLabel.text = category.map { ShopData.category($0).name } ?? "For you"
        showGrid(animated: true)
    }

    // MARK: New in

    private func makeNewIn() -> UKShopSizedCollectionView {
        let layout = UICollectionViewCompositionalLayout { _, _ in
            let item = NSCollectionLayoutItem(layoutSize: NSCollectionLayoutSize(widthDimension: .absolute(150), heightDimension: .estimated(280)))
            let group = NSCollectionLayoutGroup.horizontal(layoutSize: NSCollectionLayoutSize(widthDimension: .absolute(150), heightDimension: .estimated(280)), subitems: [item])
            let section = NSCollectionLayoutSection(group: group)
            section.interGroupSpacing = 12
            section.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16)
            section.orthogonalScrollingBehavior = .continuous
            return section
        }
        let view = UKShopSizedCollectionView(frame: .zero, collectionViewLayout: layout)
        view.accessibilityIdentifier = "SHP-04-new-in"
        view.delegate = self
        let registration = UKShopProductCell.registration(prefix: "SHP-04-new", shop: shop)
        newInSource = UICollectionViewDiffableDataSource(collectionView: view) { collectionView, indexPath, number in
            collectionView.dequeueConfiguredReusableCell(using: registration, for: indexPath, item: number)
        }
        var snapshot = NSDiffableDataSourceSnapshot<Int, Int>()
        snapshot.appendSections([0])
        snapshot.appendItems(ShopData.products.filter(\.isNew).map(\.number))
        newInSource.apply(snapshot, animatingDifferences: false)
        return view
    }

    // MARK: The banner

    /// The sale banner: the whole card opens the shirts.
    private func makeBanner() -> UIView {
        let banner = UKPressableControl()
        banner.backgroundColor = UKTheme.primary
        UKShopStyle.round(banner, Radius.large)
        banner.clipsToBounds = true
        banner.accessibilityIdentifier = "SHP-04-banner"
        banner.isAccessibilityElement = true
        banner.accessibilityTraits = .button
        banner.accessibilityLabel = "Mid-season sale. Up to 30% off shirts. Shop the sale"
        banner.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.root?.push(.listing(categoryId: "shirts"), from: self)
        }, for: .primaryActionTriggered)

        let kicker = UKLabel("MID-SEASON SALE", style: .labelMedium, color: UKTheme.accent)
        let title = UKLabel("Up to 30% off shirts", style: .titleLarge, color: UKTheme.onPrimary)
        let pill = UKLabel("Shop the sale", style: .labelLarge, color: UKTheme.onAccent, lines: 1)
        let pillBox = UKPaddingView(pill, insets: NSDirectionalEdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
        pillBox.backgroundColor = UKTheme.accent
        pillBox.layer.cornerRadius = 18
        let text = UIStackView([kicker, title, pillBox], spacing: 6, alignment: .leading)
        text.setCustomSpacing(10, after: title)
        let image = UKShopImageBox(padding: 8)
        image.url = DemoImages.url("banner-01")
        image.isAccessibilityElement = false
        image.widthAnchor.constraint(equalToConstant: 130).isActive = true
        // The photo fits the banner. Its own size, which is much larger, must not stretch it.
        image.imageView.setContentCompressionResistancePriority(.fittingSizeLevel, for: .vertical)
        let textBox = UIView()
        textBox.addSubview(text)
        text.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            text.leadingAnchor.constraint(equalTo: textBox.leadingAnchor, constant: 20),
            text.trailingAnchor.constraint(equalTo: textBox.trailingAnchor, constant: -8),
            text.centerYAnchor.constraint(equalTo: textBox.centerYAnchor),
            text.topAnchor.constraint(greaterThanOrEqualTo: textBox.topAnchor, constant: 12),
        ])
        let row = UIStackView([textBox, image], axis: .horizontal, alignment: .fill)
        row.isUserInteractionEnabled = false
        banner.addSubview(row)
        row.pin(to: banner)
        // 150 points, and more only when large text needs it.
        let height = banner.heightAnchor.constraint(equalToConstant: 150)
        height.priority = .defaultLow
        NSLayoutConstraint.activate([height, banner.heightAnchor.constraint(greaterThanOrEqualToConstant: 150)])
        return banner
    }

    // MARK: The grid

    private func makeGrid() -> UKShopSizedCollectionView {
        let layout = UICollectionViewCompositionalLayout { _, _ in
            let item = NSCollectionLayoutItem(layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(0.5), heightDimension: .estimated(300)))
            let group = NSCollectionLayoutGroup.horizontal(layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(300)), repeatingSubitem: item, count: 2)
            group.interItemSpacing = .fixed(12)
            let section = NSCollectionLayoutSection(group: group)
            section.interGroupSpacing = 4
            section.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 16, bottom: 16, trailing: 16)
            return section
        }
        let view = UKShopSizedCollectionView(frame: .zero, collectionViewLayout: layout)
        view.accessibilityIdentifier = "SHP-04-grid"
        view.delegate = self
        let registration = UKShopProductCell.registration(prefix: "SHP-04-grid", shop: shop)
        gridSource = UICollectionViewDiffableDataSource(collectionView: view) { collectionView, indexPath, number in
            collectionView.dequeueConfiguredReusableCell(using: registration, for: indexPath, item: number)
        }
        return view
    }

    private func showGrid(animated: Bool) {
        var snapshot = NSDiffableDataSourceSnapshot<Int, Int>()
        snapshot.appendSections([0])
        snapshot.appendItems(gridProducts.map(\.number))
        gridSource.apply(snapshot, animatingDifferences: animated && !UIAccessibility.isReduceMotionEnabled)
    }

    // MARK: Taps

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        if collectionView === hero {
            root?.push(.listing(categoryId: Self.heroes[indexPath.item].categoryId), from: self)
            return
        }
        let source = collectionView === grid ? gridSource : newInSource
        guard let number = source?.itemIdentifier(for: indexPath) else { return }
        let from = collectionView === grid ? "home-grid" : "home-new"
        root?.push(.details(number, from: from), from: self) { [weak collectionView, weak source] in
            guard let collectionView, let path = source?.indexPath(for: number) else { return nil }
            return (collectionView.cellForItem(at: path) as? UKShopProductCell)?.photo
        }
    }
}

/// One card of the home's carousel: a wide photo, a shade at the bottom, and two lines of text.
private final class UKShopHeroCell: UICollectionViewCell {
    private let image = UIImageView()
    private let shade = CAGradientLayer()
    private let kicker = UKLabel(style: .labelMedium, color: UIColor.white.withAlphaComponent(0.85), lines: 1)
    private let title = UKLabel(style: .titleLarge, color: .white, lines: 1)

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.backgroundColor = UKTheme.surfaceContainerHigh
        UKShopStyle.round(contentView, Radius.extraLarge)
        contentView.clipsToBounds = true
        image.contentMode = .scaleAspectFit
        contentView.addSubview(image)
        image.pin(to: contentView, insets: NSDirectionalEdgeInsets(top: 8, leading: 0, bottom: 56, trailing: 0))
        shade.colors = [UIColor.clear.cgColor, UIColor.black.withAlphaComponent(0.55).cgColor]
        shade.locations = [0.5, 1]
        contentView.layer.addSublayer(shade)
        let text = UIStackView([kicker, title], spacing: 2)
        contentView.addSubview(text)
        text.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            text.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            text.trailingAnchor.constraint(lessThanOrEqualTo: contentView.trailingAnchor, constant: -16),
            text.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -16),
        ])
        isAccessibilityElement = true
        accessibilityTraits = .button
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func show(slot: String, kicker: String, title: String) {
        UKShopImages.load(DemoImages.url(slot), into: image)
        self.kicker.text = kicker.uppercased()
        self.title.text = title
        accessibilityLabel = "\(kicker). \(title)"
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        shade.frame = contentView.bounds
    }

    override var isHighlighted: Bool {
        didSet { contentView.alpha = isHighlighted ? 0.9 : 1 }
    }
}
