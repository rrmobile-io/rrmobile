import UIKit

/// SHP-06: search with filters.
///
/// For a recorder: the system's search controller with suggestions that change as the user types,
/// chips that come and go, a sheet with two heights, a slider with two thumbs, and typed text that
/// is not private.
final class UKShopSearchController: UKShopScreen, UICollectionViewDelegate, UISearchResultsUpdating, UISearchBarDelegate, UISearchControllerDelegate {
    private nonisolated enum Item: Hashable {
        case header, product(Int), empty
    }

    /// What was searched for last. The field shows what is being typed.
    private var query = ""
    private var filters = SearchFilters()
    /// Set when the field is to open as soon as the screen shows, as the home's search button asks.
    private var openFieldOnAppear = false

    private var collectionView: UICollectionView!
    private var dataSource: UICollectionViewDiffableDataSource<Int, Item>!
    private lazy var suggestions: UKShopSuggestionsController = UKShopSuggestionsController(shop: shop) { [weak self] words in self?.submit(words) } fill: { [weak self] words in
        // A tap, not typing: the field takes the suggestion and a space, ready for the next word.
        self?.searchController.searchBar.text = words + " "
        self?.suggestions.show(typed: words + " ")
    }
    private lazy var searchController: UISearchController = UISearchController(searchResultsController: suggestions)
    private let header = UIView()
    private let resultCount = UKLabel(style: .titleLarge)
    private let chipRow = UIStackView([], axis: .horizontal, spacing: 8, alignment: .center)
    private lazy var chipScroll: UKShopSidewaysScroll = UKShopSidewaysScroll(chipRow, inset: 0)
    private let filterButton = UIButton(frame: CGRect(x: 0, y: 0, width: 36, height: 36))
    private let filterBadge = UIView()
    private let filterCount = UILabel()
    private var observer: UKObserver?

    private var results: [Product] {
        ShopData.products.filter { $0.matches(query: query) && filters.matches($0) }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        screenName = "uikit/shop/search"
        view.accessibilityIdentifier = "SHP-06-results"
        title = "Search"
        navigationItem.largeTitleDisplayMode = .never

        searchController.searchResultsUpdater = self
        searchController.delegate = self
        searchController.showsSearchResultsController = true
        searchController.obscuresBackgroundDuringPresentation = true
        searchController.searchBar.placeholder = "Search the shop"
        searchController.searchBar.delegate = self
        searchController.searchBar.autocapitalizationType = .none
        searchController.searchBar.searchTextField.accessibilityIdentifier = "SHP-06-field"
        navigationItem.searchController = searchController
        navigationItem.hidesSearchBarWhenScrolling = false
        navigationItem.preferredSearchBarPlacement = .stacked
        definesPresentationContext = true

        let camera = UIBarButtonItem(image: UIImage(systemName: "camera"), primaryAction: UIAction { [weak self] _ in
            guard let self else { return }
            self.root?.push(.photoSearch, from: self)
        })
        camera.accessibilityLabel = "Search by photo"
        camera.accessibilityIdentifier = "SHP-06-photo"
        addTrailingItems([makeFilterItem(), camera])

        makeHeader()
        let layout = UICollectionViewCompositionalLayout { index, environment in
            let full = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(60))
            guard index == 1 else {
                let section = NSCollectionLayoutSection(group: .vertical(layoutSize: full, subitems: [NSCollectionLayoutItem(layoutSize: full)]))
                section.contentInsets = NSDirectionalEdgeInsets(top: index == 0 ? 8 : 0, leading: 16, bottom: 8, trailing: 16)
                return section
            }
            let width = environment.container.effectiveContentSize.width - 32
            let columns = max(1, Int((width + 12) / (156 + 12)))
            let item = NSCollectionLayoutItem(layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1 / CGFloat(columns)), heightDimension: .estimated(300)))
            let group = NSCollectionLayoutGroup.horizontal(layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(300)), repeatingSubitem: item, count: columns)
            group.interItemSpacing = .fixed(12)
            let section = NSCollectionLayoutSection(group: group)
            section.interGroupSpacing = 20
            section.contentInsets = NSDirectionalEdgeInsets(top: 4, leading: 16, bottom: 24, trailing: 16)
            return section
        }
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.backgroundColor = .clear
        collectionView.alwaysBounceVertical = true
        collectionView.keyboardDismissMode = .onDrag
        collectionView.delegate = self
        view.addSubview(collectionView)
        collectionView.pin(to: view)

        let host = UICollectionView.CellRegistration<UKShopHostCell, UIView> { cell, _, view in cell.host(view) }
        let product = UKShopProductCell.registration(prefix: "SHP-06", shop: shop)
        let empty = UICollectionView.CellRegistration<UICollectionViewCell, Item> { [weak self] cell, _, _ in
            cell.contentConfiguration = UKShopEmptyState.configuration(title: "Nothing matches", text: "Try fewer words or fewer filters.", symbol: "magnifyingglass", button: "Clear search and filters") {
                guard let self else { return }
                self.filters = SearchFilters()
                self.query = ""
                self.searchController.searchBar.text = ""
                self.reload()
            }
            cell.accessibilityIdentifier = "SHP-06-empty"
        }
        dataSource = UICollectionViewDiffableDataSource(collectionView: collectionView) { [weak self] collectionView, indexPath, item in
            guard let self else { return nil }
            switch item {
            case .header: return collectionView.dequeueConfiguredReusableCell(using: host, for: indexPath, item: self.header)
            case .product(let number): return collectionView.dequeueConfiguredReusableCell(using: product, for: indexPath, item: number)
            case .empty: return collectionView.dequeueConfiguredReusableCell(using: empty, for: indexPath, item: item)
            }
        }
        reload(animated: false)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        takeRequests()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if openFieldOnAppear {
            openFieldOnAppear = false
            activateField()
        }
    }

    /// Opens the search field, for the home screen's search button.
    func openField() {
        if isViewLoaded, view.window != nil {
            activateField()
        } else {
            openFieldOnAppear = true
        }
    }

    private func activateField() {
        searchController.isActive = true
        Task { self.searchController.searchBar.searchTextField.becomeFirstResponder() }
    }

    /// Takes what the photo search left for this screen.
    private func takeRequests() {
        guard isViewLoaded, let found = shop.photoSearchQuery else { return }
        shop.photoSearchQuery = nil
        query = found
        reload()
    }

    // MARK: Searching

    func updateSearchResults(for searchController: UISearchController) {
        suggestions.show(typed: searchController.searchBar.text ?? "")
    }

    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        submit(searchBar.text ?? "")
    }

    /// Runs a search, and closes the search controller. From then on the title and the first chip
    /// show the words.
    private func submit(_ words: String) {
        query = words.trimmingCharacters(in: .whitespaces)
        shop.recordSearch(query)
        searchController.isActive = false
        reload()
    }

    private func title(count: Int) -> String {
        let found = count == 1 ? "1 result" : "\(count) results"
        if query.isEmpty {
            return filters.activeCount == 0 ? "Everything in the shop" : found
        }
        return "\(found) for “\(query)”"
    }

    // MARK: The header: the count and the chips

    private func makeHeader() {
        resultCount.accessibilityIdentifier = "SHP-06-result-count"
        chipScroll.clipsToBounds = false
        let stack = UIStackView([resultCount, chipScroll], spacing: 8)
        header.addSubview(stack)
        stack.pin(to: header)
    }

    private struct ActiveChip {
        let id: String
        let title: String
        let remove: () -> Void
    }

    private var activeChips: [ActiveChip] {
        var chips: [ActiveChip] = []
        if !query.isEmpty {
            chips.append(ActiveChip(id: "query", title: "“\(query)”") { [weak self] in
                self?.query = ""
                self?.searchController.searchBar.text = ""
            })
        }
        if filters.priceIsSet {
            chips.append(ActiveChip(id: "price", title: filters.priceLabel) { [weak self] in self?.filters.price = SearchFilters.priceBounds })
        }
        for size in SearchSuggestions.allSizes where filters.sizes.contains(size) {
            chips.append(ActiveChip(id: "size-\(size)", title: "Size \(size)") { [weak self] in _ = self?.filters.sizes.remove(size) })
        }
        for group in ColorGroup.allCases where filters.colors.contains(group) {
            chips.append(ActiveChip(id: "color-\(group.rawValue)", title: group.label) { [weak self] in _ = self?.filters.colors.remove(group) })
        }
        if filters.onSaleOnly {
            chips.append(ActiveChip(id: "sale", title: "On sale") { [weak self] in self?.filters.onSaleOnly = false })
        }
        if filters.newOnly {
            chips.append(ActiveChip(id: "new", title: "New in") { [weak self] in self?.filters.newOnly = false })
        }
        return chips
    }

    /// One chip per thing that narrows the search; tapping a chip takes it away.
    private func updateChips() {
        chipRow.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for chip in activeChips {
            var configuration = UIButton.Configuration.filled()
            configuration.baseBackgroundColor = UKTheme.secondaryContainer
            configuration.baseForegroundColor = UKTheme.onSecondaryContainer
            configuration.cornerStyle = .capsule
            configuration.title = chip.title
            configuration.image = UIImage(systemName: "xmark", withConfiguration: UIImage.SymbolConfiguration(pointSize: 11, weight: .bold))
            configuration.imagePlacement = .trailing
            configuration.imagePadding = 6
            configuration.contentInsets = NSDirectionalEdgeInsets(top: 7, leading: 12, bottom: 7, trailing: 12)
            configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
                var attributes = attributes
                attributes.font = AppTextStyle.labelLarge.uiFont
                return attributes
            }
            let button = UIButton(configuration: configuration, primaryAction: UIAction { [weak self] _ in
                chip.remove()
                self?.reload()
            })
            button.accessibilityLabel = "Remove \(chip.title)"
            button.accessibilityIdentifier = "SHP-06-chip-\(chip.id)"
            button.heightAnchor.constraint(greaterThanOrEqualToConstant: 34).isActive = true
            chipRow.addArrangedSubview(button)
        }
        chipScroll.isHidden = chipRow.arrangedSubviews.isEmpty
    }

    // MARK: Filters

    private func makeFilterItem() -> UIBarButtonItem {
        var configuration = UIButton.Configuration.plain()
        configuration.image = UIImage(systemName: "line.3.horizontal.decrease")
        configuration.baseForegroundColor = UKTheme.primary
        configuration.contentInsets = .zero
        filterButton.configuration = configuration
        filterButton.accessibilityIdentifier = "SHP-06-filters"
        filterButton.addAction(UIAction { [weak self] _ in self?.showFilters() }, for: .primaryActionTriggered)
        // A badge with the number of filters that are on, as the bag button has.
        filterCount.font = .systemFont(ofSize: 10, weight: .bold)
        filterCount.textColor = UKTheme.onAccent
        filterCount.textAlignment = .center
        filterBadge.backgroundColor = UKTheme.accent
        filterBadge.layer.cornerRadius = 8
        filterBadge.isUserInteractionEnabled = false
        filterBadge.addSubview(filterCount)
        filterCount.pin(to: filterBadge, insets: NSDirectionalEdgeInsets(top: 0, leading: 4, bottom: 0, trailing: 4))
        filterButton.addSubview(filterBadge)
        filterBadge.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            filterButton.widthAnchor.constraint(equalToConstant: 36),
            filterButton.heightAnchor.constraint(equalToConstant: 36),
            filterBadge.heightAnchor.constraint(equalToConstant: 16),
            filterBadge.widthAnchor.constraint(greaterThanOrEqualToConstant: 16),
            filterBadge.centerXAnchor.constraint(equalTo: filterButton.centerXAnchor, constant: 9),
            filterBadge.centerYAnchor.constraint(equalTo: filterButton.centerYAnchor, constant: -8),
        ])
        return UIBarButtonItem(customView: filterButton)
    }

    private func showFilters() {
        let sheet = UKShopFilterController(filters: filters, query: query) { [weak self] chosen in
            self?.filters = chosen
            self?.reload()
        }
        let navigation = UKNavigationController(rootViewController: sheet)
        if let controller = navigation.sheetPresentationController {
            controller.detents = [.medium(), .large()]
            controller.prefersGrabberVisible = true
        }
        present(navigation, animated: true)
    }

    // MARK: Data

    private func reload(animated: Bool = true) {
        let results = results
        resultCount.text = title(count: results.count)
        updateChips()
        let active = filters.activeCount
        filterCount.text = "\(active)"
        filterBadge.isHidden = active == 0
        filterButton.accessibilityLabel = active > 0 ? "Filters, \(active) on" : "Filters"

        var snapshot = NSDiffableDataSourceSnapshot<Int, Item>()
        snapshot.appendSections([0, 1, 2])
        snapshot.appendItems([.header], toSection: 0)
        if results.isEmpty {
            snapshot.appendItems([.empty], toSection: 2)
        } else {
            snapshot.appendItems(results.map { .product($0.number) }, toSection: 1)
        }
        if dataSource.snapshot().itemIdentifiers.contains(.header) {
            snapshot.reconfigureItems([.header])
        }
        dataSource.apply(snapshot, animatingDifferences: animated && !UIAccessibility.isReduceMotionEnabled)
    }

    func collectionView(_ collectionView: UICollectionView, shouldHighlightItemAt indexPath: IndexPath) -> Bool {
        if case .product = dataSource.itemIdentifier(for: indexPath) { return true }
        return false
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard case .product(let number) = dataSource.itemIdentifier(for: indexPath) else { return }
        collectionView.deselectItem(at: indexPath, animated: true)
        root?.push(.details(number, from: "search"), from: self) { [weak collectionView, weak self] in
            guard let collectionView, let path = self?.dataSource.indexPath(for: .product(number)) else { return nil }
            return (collectionView.cellForItem(at: path) as? UKShopProductCell)?.photo
        }
    }
}

/// What shows under the search field while it is open (catalog row INP-12): recent and popular
/// searches before anything is typed, then the categories, brands and products that match.
private final class UKShopSuggestionsController: UITableViewController {
    private enum Row {
        case recent(String), popular(String), suggestion(String), nothing
    }

    private let shop: ShopState
    private let submit: (String) -> Void
    private let fill: (String) -> Void
    private var typed = ""
    private var sections: [(title: String?, rows: [Row])] = []
    private var observer: UKObserver?

    init(shop: ShopState, submit: @escaping (String) -> Void, fill: @escaping (String) -> Void) {
        self.shop = shop
        self.submit = submit
        self.fill = fill
        super.init(style: .insetGrouped)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.backgroundColor = UKTheme.background
        tableView.keyboardDismissMode = .onDrag
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "row")
        observer = UKObserver { [weak self] in
            guard let self else { return }
            _ = self.shop.recentSearches
            self.rebuild()
        }
    }

    func show(typed: String) {
        self.typed = typed
        rebuild()
    }

    private func rebuild() {
        let words = typed.trimmingCharacters(in: .whitespaces)
        if words.isEmpty {
            sections = []
            if !shop.recentSearches.isEmpty {
                sections.append(("Recent searches", shop.recentSearches.map { .recent($0) }))
            }
            sections.append(("Popular right now", ShopAccount.popularSearches.map { .popular($0) }))
        } else {
            let found = SearchSuggestions.matching(typed)
            sections = [(nil, found.isEmpty ? [.nothing] : found.map { .suggestion($0) })]
        }
        if isViewLoaded { tableView.reloadData() }
    }

    override func numberOfSections(in tableView: UITableView) -> Int { sections.count }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { sections[section].rows.count }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? { sections[section].title }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "row", for: indexPath)
        var content = cell.defaultContentConfiguration()
        content.textProperties.color = UKTheme.onSurface
        content.imageProperties.tintColor = UKTheme.onSurfaceVariant
        cell.accessoryView = nil
        cell.selectionStyle = .default
        switch sections[indexPath.section].rows[indexPath.row] {
        case .recent(let words):
            content.text = words
            content.image = UIImage(systemName: "clock.arrow.circlepath")
            cell.accessoryView = accessory("xmark", label: "Forget “\(words)”") { [weak self] in self?.shop.forgetSearch(words) }
        case .popular(let words):
            content.text = words
            content.image = UIImage(systemName: "magnifyingglass")
        case .suggestion(let words):
            content.attributedText = bold(typed, in: words)
            content.image = UIImage(systemName: "magnifyingglass")
            cell.accessoryView = accessory("arrow.up.backward", label: "Put “\(words)” in the search field") { [weak self] in self?.fill(words) }
        case .nothing:
            content.text = "No suggestions. Press search to look anyway."
            content.textProperties.font = AppTextStyle.bodyMedium.uiFont
            content.textProperties.color = UKTheme.onSurfaceVariant
            cell.selectionStyle = .none
        }
        cell.contentConfiguration = content
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        switch sections[indexPath.section].rows[indexPath.row] {
        case .recent(let words), .popular(let words), .suggestion(let words): submit(words)
        case .nothing: break
        }
    }

    private func accessory(_ symbol: String, label: String, action: @escaping () -> Void) -> UIButton {
        var configuration = UIButton.Configuration.plain()
        configuration.image = UIImage(systemName: symbol)
        configuration.baseForegroundColor = UKTheme.onSurfaceVariant
        let button = UIButton(configuration: configuration, primaryAction: UIAction { _ in action() })
        button.accessibilityLabel = label
        button.frame = CGRect(x: 0, y: 0, width: 44, height: 44)
        return button
    }

    /// The suggestion with the typed part in bold.
    private func bold(_ typed: String, in suggestion: String) -> NSAttributedString {
        let styled = NSMutableAttributedString(string: suggestion, attributes: [.font: UIFont.preferredFont(forTextStyle: .body)])
        let needle = typed.trimmingCharacters(in: .whitespaces)
        let range = (suggestion as NSString).range(of: needle, options: .caseInsensitive)
        if range.location != NSNotFound {
            let bold = UIFont.preferredFont(forTextStyle: .body).fontDescriptor.withSymbolicTraits(.traitBold).map { UIFont(descriptor: $0, size: 0) }
            styled.addAttribute(.font, value: bold ?? UIFont.boldSystemFont(ofSize: 17), range: range)
        }
        return styled
    }
}
