import UIKit

/// SHP-05: the products of one category, or all of them.
///
/// For a recorder: a grid that becomes a list, a menu, chips that filter, pull to refresh, and
/// more products that load when the end is reached. One collection view with a compositional
/// layout holds it all; the grid and the list are two layouts of the same products.
final class UKShopListingController: UKShopScreen, UICollectionViewDelegate {
    private enum Sort: String, CaseIterable {
        case recommended, newest, pricelow, pricehigh, rating

        var label: String {
            switch self {
            case .recommended: "Recommended"
            case .newest: "Newest"
            case .pricelow: "Price: low to high"
            case .pricehigh: "Price: high to low"
            case .rating: "Top rated"
            }
        }
    }

    private nonisolated enum Item: Hashable {
        case filters, toolbar, gridProduct(Int), listProduct(Int), empty, loadingMore
    }

    private static let pageSize = 8

    /// Nil for all products.
    private let categoryId: String?
    private var onSale = false
    private var newIn = false
    private var under100 = false
    private var sort = Sort.recommended
    private var isList = false
    private var shown = pageSize
    /// Counts the times the list starts again, so a load that was waiting for an older list is dropped.
    private var generation = 0
    private var loadingMore = false

    private var collectionView: UICollectionView!
    private var dataSource: UICollectionViewDiffableDataSource<Int, Item>!
    private let filterRow = UIView()
    private var filterChips: [UKShopChip] = []
    private let toolbarRow = UIView()
    private let countLabel = UKLabel(style: .labelLarge, color: UKTheme.onSurfaceVariant, lines: 1)
    private let sortButton = UIButton(type: .system)
    private let layoutPicker = UKShopListingController.makeLayoutPicker()

    /// Grid or list, as two pictures that VoiceOver reads by name.
    private static func makeLayoutPicker() -> UISegmentedControl {
        let grid = UIImage(systemName: "square.grid.2x2") ?? UIImage()
        grid.accessibilityLabel = "Grid"
        let list = UIImage(systemName: "list.bullet") ?? UIImage()
        list.accessibilityLabel = "List"
        return UISegmentedControl(items: [grid, list])
    }

    init(root: UKShopController, categoryId: String?) {
        self.categoryId = categoryId
        super.init(root: root)
    }

    /// Everything that matches the category and the chips, in the chosen order.
    private var matches: [Product] {
        let filtered = ShopData.products.filter { product in
            (categoryId == nil || product.categoryId == categoryId)
                && (!onSale || product.onSale)
                && (!newIn || product.isNew)
                && (!under100 || product.price < 10000)
        }
        switch sort {
        case .recommended: return filtered
        case .newest: return filtered.filter(\.isNew) + filtered.filter { !$0.isNew }
        case .pricelow: return filtered.sorted { $0.price < $1.price }
        case .pricehigh: return filtered.sorted { $0.price > $1.price }
        case .rating: return filtered.sorted { $0.rating > $1.rating }
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        screenName = "uikit/shop/listing"
        view.accessibilityIdentifier = "SHP-05"
        title = categoryId.map { ShopData.category($0).name } ?? "All products"
        navigationItem.largeTitleDisplayMode = .never
        addTrailingItems([bagItem(id: "SHP-05-bag")])

        makeFilterRow()
        makeToolbarRow()

        collectionView = UICollectionView(frame: .zero, collectionViewLayout: makeLayout())
        collectionView.backgroundColor = .clear
        collectionView.alwaysBounceVertical = true
        collectionView.delegate = self
        view.addSubview(collectionView)
        collectionView.pin(to: view)

        let refresh = UIRefreshControl()
        refresh.addAction(UIAction { [weak self, weak refresh] _ in
            // A fake reload: the filters and the order stay, the list starts again at eight.
            Task { [weak self] in
                try? await Task.sleep(for: .milliseconds(1200))
                refresh?.endRefreshing()
                self?.restart()
            }
        }, for: .valueChanged)
        collectionView.refreshControl = refresh

        let host = UICollectionView.CellRegistration<UKShopHostCell, UIView> { cell, _, view in cell.host(view) }
        let product = UKShopProductCell.registration(prefix: "SHP-05", shop: shop)
        let row = UICollectionView.CellRegistration<UKShopListingRowCell, Int> { [weak self] cell, _, number in
            guard let self else { return }
            cell.show(ShopData.product(number), shop: self.shop)
        }
        let empty = UICollectionView.CellRegistration<UICollectionViewCell, Item> { [weak self] cell, _, _ in
            cell.contentConfiguration = UKShopEmptyState.configuration(title: "Nothing matches.", text: "Try fewer filters.", button: "Clear filters") {
                self?.setFilters(sale: false, new: false, under100: false)
            }
            cell.accessibilityIdentifier = "SHP-05-empty"
        }
        let loading = UICollectionView.CellRegistration<UICollectionViewCell, Item> { cell, _, _ in
            let spinner = UIActivityIndicatorView(style: .large)
            spinner.startAnimating()
            cell.contentView.subviews.forEach { $0.removeFromSuperview() }
            cell.contentView.addSubview(spinner)
            spinner.pin(to: cell.contentView, insets: NSDirectionalEdgeInsets(top: 24, leading: 0, bottom: 24, trailing: 0))
            cell.accessibilityIdentifier = "SHP-05-loading-more"
        }
        dataSource = UICollectionViewDiffableDataSource(collectionView: collectionView) { [weak self] collectionView, indexPath, item in
            guard let self else { return nil }
            switch item {
            case .filters: return collectionView.dequeueConfiguredReusableCell(using: host, for: indexPath, item: self.filterRow)
            case .toolbar: return collectionView.dequeueConfiguredReusableCell(using: host, for: indexPath, item: self.toolbarRow)
            case .gridProduct(let number): return collectionView.dequeueConfiguredReusableCell(using: product, for: indexPath, item: number)
            case .listProduct(let number): return collectionView.dequeueConfiguredReusableCell(using: row, for: indexPath, item: number)
            case .empty: return collectionView.dequeueConfiguredReusableCell(using: empty, for: indexPath, item: item)
            case .loadingMore: return collectionView.dequeueConfiguredReusableCell(using: loading, for: indexPath, item: item)
            }
        }
        reload(animated: false)
    }

    // MARK: Layout

    private func makeLayout() -> UICollectionViewCompositionalLayout {
        UICollectionViewCompositionalLayout { [weak self] index, environment in
            let full = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(60))
            guard index == 1, let self else {
                return NSCollectionLayoutSection(group: .vertical(layoutSize: full, subitems: [NSCollectionLayoutItem(layoutSize: full)]))
            }
            if self.isList {
                let size = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(140))
                let section = NSCollectionLayoutSection(group: .vertical(layoutSize: size, subitems: [NSCollectionLayoutItem(layoutSize: size)]))
                section.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16)
                return section
            }
            // As many columns of at least 156 points as fit.
            let width = environment.container.effectiveContentSize.width - 32
            let columns = max(1, Int((width + 12) / (156 + 12)))
            let item = NSCollectionLayoutItem(layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1 / CGFloat(columns)), heightDimension: .estimated(300)))
            let group = NSCollectionLayoutGroup.horizontal(layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(300)), repeatingSubitem: item, count: columns)
            group.interItemSpacing = .fixed(12)
            let section = NSCollectionLayoutSection(group: group)
            section.interGroupSpacing = 4
            section.contentInsets = NSDirectionalEdgeInsets(top: 4, leading: 16, bottom: 0, trailing: 16)
            return section
        }
    }

    // MARK: Filters and the toolbar

    private func makeFilterRow() {
        let sale = UKShopChip("On sale", showsCheck: true) { [weak self] in
            guard let self else { return }
            self.setFilters(sale: !self.onSale, new: self.newIn, under100: self.under100)
        }
        sale.accessibilityIdentifier = "SHP-05-filter-sale"
        let new = UKShopChip("New in", showsCheck: true) { [weak self] in
            guard let self else { return }
            self.setFilters(sale: self.onSale, new: !self.newIn, under100: self.under100)
        }
        new.accessibilityIdentifier = "SHP-05-filter-new"
        let under = UKShopChip("Under $100", showsCheck: true) { [weak self] in
            guard let self else { return }
            self.setFilters(sale: self.onSale, new: self.newIn, under100: !self.under100)
        }
        under.accessibilityIdentifier = "SHP-05-filter-under100"
        filterChips = [sale, new, under]
        let scroll = UKShopSidewaysScroll(UIStackView(filterChips, axis: .horizontal, spacing: 8, alignment: .center), vertical: 8)
        scroll.accessibilityIdentifier = "SHP-05-filters"
        filterRow.addSubview(scroll)
        scroll.pin(to: filterRow)
        scroll.heightAnchor.constraint(greaterThanOrEqualToConstant: 52).isActive = true
    }

    private func makeToolbarRow() {
        // A menu with a group that keeps one choice: the system draws the tick (catalog row OVL-06).
        var configuration = UIButton.Configuration.plain()
        configuration.image = UIImage(systemName: "arrow.up.arrow.down", withConfiguration: UIImage.SymbolConfiguration(pointSize: 13, weight: .semibold))
        configuration.imagePadding = 6
        configuration.baseForegroundColor = UKTheme.primary
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 4, bottom: 12, trailing: 4)
        configuration.titleLineBreakMode = .byTruncatingTail
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
            var attributes = attributes
            attributes.font = AppTextStyle.labelLarge.uiFont
            return attributes
        }
        sortButton.configuration = configuration
        sortButton.showsMenuAsPrimaryAction = true
        sortButton.accessibilityIdentifier = "SHP-05-sort"

        layoutPicker.selectedSegmentIndex = 0
        layoutPicker.accessibilityIdentifier = "SHP-05-layout"
        layoutPicker.accessibilityLabel = "Layout"
        layoutPicker.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.isList = self.layoutPicker.selectedSegmentIndex == 1
            self.collectionView.collectionViewLayout.invalidateLayout()
            self.reload(animated: false)
        }, for: .valueChanged)
        layoutPicker.setContentHuggingPriority(.required, for: .horizontal)
        layoutPicker.setContentCompressionResistancePriority(.required, for: .horizontal)
        countLabel.setContentHuggingPriority(.defaultHigh, for: .horizontal)
        let filler = UIView()
        filler.setContentHuggingPriority(.init(1), for: .horizontal)
        let row = UIStackView([countLabel, filler, sortButton, layoutPicker], axis: .horizontal, spacing: 4, alignment: .center)
        toolbarRow.addSubview(row)
        row.pin(to: toolbarRow, insets: NSDirectionalEdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
        updateSortMenu()
    }

    private func updateSortMenu() {
        sortButton.configuration?.title = sort.label
        let choices = Sort.allCases.map { option in
            UIAction(title: option.label, identifier: UIAction.Identifier("SHP-05-sort-\(option.rawValue)"), state: option == sort ? .on : .off) { [weak self] _ in
                guard let self, self.sort != option else { return }
                self.sort = option
                self.updateSortMenu()
                self.restart()
            }
        }
        let reset = UIAction(title: "Reset filters and sort", image: UIImage(systemName: "xmark")) { [weak self] _ in
            guard let self else { return }
            self.sort = .recommended
            self.updateSortMenu()
            self.setFilters(sale: false, new: false, under100: false)
        }
        sortButton.menu = UIMenu(children: [
            UIMenu(title: "Sort by", options: [.displayInline, .singleSelection], children: choices),
            UIMenu(options: .displayInline, children: [reset]),
        ])
    }

    private func setFilters(sale: Bool, new: Bool, under100: Bool) {
        onSale = sale
        newIn = new
        self.under100 = under100
        filterChips[0].isOn = sale
        filterChips[1].isOn = new
        filterChips[2].isOn = under100
        restart()
    }

    /// Starts the list again at eight, as a change of filter, order or a pull to refresh does.
    private func restart() {
        shown = Self.pageSize
        generation += 1
        loadingMore = false
        reload(animated: true)
    }

    // MARK: Data

    private func reload(animated: Bool) {
        let matches = matches
        let visible = matches.prefix(shown)
        countLabel.text = "\(matches.count) items"
        collectionView.accessibilityIdentifier = isList ? "SHP-05-list" : "SHP-05-grid"
        var snapshot = NSDiffableDataSourceSnapshot<Int, Item>()
        snapshot.appendSections([0, 1, 2])
        snapshot.appendItems([.filters, .toolbar], toSection: 0)
        if matches.isEmpty {
            snapshot.appendItems([.empty], toSection: 2)
        } else {
            snapshot.appendItems(visible.map { isList ? .listProduct($0.number) : .gridProduct($0.number) }, toSection: 1)
            if visible.count < matches.count {
                snapshot.appendItems([.loadingMore], toSection: 2)
            }
        }
        dataSource.apply(snapshot, animatingDifferences: animated && !UIAccessibility.isReduceMotionEnabled)
    }

    func collectionView(_ collectionView: UICollectionView, willDisplay cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
        guard dataSource.itemIdentifier(for: indexPath) == .loadingMore, !loadingMore else { return }
        // Reaching the end loads the next eight after a short wait.
        loadingMore = true
        let started = generation
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(900))
            guard let self, self.generation == started else { return }
            self.loadingMore = false
            self.shown += Self.pageSize
            self.reload(animated: true)
        }
    }

    func collectionView(_ collectionView: UICollectionView, shouldHighlightItemAt indexPath: IndexPath) -> Bool {
        switch dataSource.itemIdentifier(for: indexPath) {
        case .gridProduct, .listProduct: true
        default: false
        }
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let number: Int
        switch dataSource.itemIdentifier(for: indexPath) {
        case .gridProduct(let value), .listProduct(let value): number = value
        default: return
        }
        collectionView.deselectItem(at: indexPath, animated: true)
        root?.push(.details(number, from: "listing"), from: self) { [weak collectionView, weak self] in
            guard let collectionView, let self else { return nil }
            let item: Item = self.isList ? .listProduct(number) : .gridProduct(number)
            guard let path = self.dataSource.indexPath(for: item) else { return nil }
            let cell = collectionView.cellForItem(at: path)
            return (cell as? UKShopProductCell)?.photo ?? (cell as? UKShopListingRowCell)?.photo
        }
    }
}

/// A product as one row of the list layout: photo, brand, name, price, rating and the heart.
private final class UKShopListingRowCell: UICollectionViewCell {
    let photo = UKShopImageBox(padding: 6)
    private let brand = UKLabel(style: .labelSmall, color: UKTheme.onSurfaceVariant, lines: 1)
    private let name = UKLabel(style: .titleMedium, lines: 2)
    private let price = UKShopPriceView()
    private let rating = UKShopRatingView()
    private let favorite = UKShopFavoriteButton()

    override init(frame: CGRect) {
        super.init(frame: frame)
        UKShopStyle.round(photo, Radius.small)
        photo.isAccessibilityElement = true
        photo.accessibilityTraits = .image
        photo.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            photo.widthAnchor.constraint(equalToConstant: 96),
            photo.heightAnchor.constraint(equalToConstant: 116),
        ])
        let ratingRow = UIStackView([rating, UIView()], axis: .horizontal)
        let text = UIStackView([brand, name, price, ratingRow], spacing: 4)
        let row = UIStackView([photo, text, favorite], axis: .horizontal, spacing: 16, alignment: .center)
        row.setCustomSpacing(0, after: text)
        let line = UKShopLine()
        contentView.addSubview(row)
        contentView.addSubview(line)
        row.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            row.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            line.topAnchor.constraint(equalTo: row.bottomAnchor, constant: 12),
            line.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            line.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            line.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func show(_ product: Product, shop: ShopState) {
        photo.url = product.photos[0]
        photo.accessibilityLabel = product.name
        brand.text = product.brand.uppercased()
        name.text = product.name
        price.show(product)
        rating.show(rating: product.rating, count: product.reviewCount)
        favorite.show(product.number, in: shop, id: "SHP-05-favorite-\(product.number)")
        accessibilityIdentifier = "SHP-05-row-\(product.number)"
    }

    override var isHighlighted: Bool {
        didSet { contentView.alpha = isHighlighted ? 0.7 : 1 }
    }
}
