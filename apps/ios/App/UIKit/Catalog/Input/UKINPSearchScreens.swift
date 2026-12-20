import UIKit

// Rows INP-12 and INP-13 of the Text input section, and the screens they open: a search
// controller in a navigation bar, always shown or hidden while scrolling, with suggestions and
// scopes, with tokens, opened by a button, and the search tab of a tab bar controller.

extension UKTextInputSectionController {
    // MARK: - INP-12

    /// A search field belongs to a navigation bar, so each case opens a screen of its own.
    func searchFieldsRow() -> UKElementRow {
        let row = UKElementRow(
            id: "INP-12",
            title: "searchable",
            note: "A search controller belongs to a navigation bar, so each case opens a screen of its own."
        )
        row.add(UKDemoLink("Always shown, with a placeholder", id: "INP-12-always"), fullWidth: true)
        row.add(UKDemoLink("Hidden while the list scrolls", id: "INP-12-scroll"), fullWidth: true)
        return row
    }

    // MARK: - INP-13

    /// Searches with suggestions, scopes and tokens, a search a button opens, and the search tab.
    func searchSuggestionsRow() -> UKElementRow {
        let row = UKElementRow(id: "INP-13", title: "Search with suggestions")
        row.add(UKDemoLink("Suggestions and scopes", id: "INP-13-suggestions"), fullWidth: true)
        row.add(UKDemoLink("Search tokens", id: "INP-13-tokens"), fullWidth: true)
        row.add(UKDemoLink("A search a button opens", id: "INP-13-presented"), fullWidth: true)
        row.caption("The search tab of a tab bar controller")
        if #available(iOS 18, *) {
            row.add(UKCoverButton("Open the tab bar controller", id: "INP-13-tabs") {
                UKINPSearchTabs.make()
            })
        } else {
            row.add(UKNeedsNewerSystem(version: "18"), fullWidth: true)
        }
        return row
    }

    /// The screens of INP-12 and INP-13, by their ID.
    static let searchDemos: [String: () -> UIViewController] = [
        "INP-12-always": { UKINPSearchController(mode: .always) },
        "INP-12-scroll": { UKINPSearchController(mode: .hiddenWhileScrolling) },
        "INP-13-suggestions": { UKINPSearchController(mode: .suggestions) },
        "INP-13-tokens": { UKINPSearchController(mode: .tokens) },
        "INP-13-presented": { UKINPSearchController(mode: .presented) },
    ]
}

/// What the search screens look through: fabrics, with the family each belongs to.
enum UKINPFabrics {
    enum Family: String, CaseIterable {
        case plant = "Plant", animal = "Animal", manMade = "Man-made"

        var symbol: String {
            switch self {
            case .plant: "leaf"
            case .animal: "hare"
            case .manMade: "flask"
            }
        }
    }

    struct Fabric {
        let name: String
        let family: Family
    }

    static let all: [Fabric] = [
        Fabric(name: "Linen", family: .plant), Fabric(name: "Cotton poplin", family: .plant),
        Fabric(name: "Cotton twill", family: .plant), Fabric(name: "Denim", family: .plant),
        Fabric(name: "Corduroy", family: .plant), Fabric(name: "Hemp", family: .plant),
        Fabric(name: "Merino wool", family: .animal), Fabric(name: "Lambswool", family: .animal),
        Fabric(name: "Cashmere", family: .animal), Fabric(name: "Mohair", family: .animal),
        Fabric(name: "Silk twill", family: .animal), Fabric(name: "Leather", family: .animal),
        Fabric(name: "Suede", family: .animal), Fabric(name: "Viscose", family: .manMade),
        Fabric(name: "Lyocell", family: .manMade), Fabric(name: "Nylon ripstop", family: .manMade),
        Fabric(name: "Polyester fleece", family: .manMade), Fabric(name: "Elastane", family: .manMade),
    ]

    static func matching(_ query: String, in families: Set<Family> = Set(Family.allCases)) -> [Fabric] {
        let query = query.trimmingCharacters(in: .whitespaces)
        return all.filter { fabric in
            families.contains(fabric.family) && (query.isEmpty || fabric.name.localizedCaseInsensitiveContains(query))
        }
    }

    /// A cell with the fabric's name and its family as the value.
    static func cell(for fabric: Fabric) -> UITableViewCell {
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
        var content = UIListContentConfiguration.valueCell()
        content.text = fabric.name
        content.secondaryText = fabric.family.rawValue
        cell.contentConfiguration = content
        cell.selectionStyle = .none
        return cell
    }
}

/// The screen of INP-12 and INP-13: a table of fabrics that a search controller in the
/// navigation bar filters. Each mode adds one way of searching.
final class UKINPSearchController: UKDemoController, UITableViewDataSource, UITableViewDelegate, UISearchResultsUpdating, UISearchControllerDelegate, UISearchBarDelegate {
    enum Mode {
        case always, hiddenWhileScrolling, suggestions, tokens, presented
    }

    private enum Section {
        case tokens, presented, fabrics
    }

    private enum Scope: Int, CaseIterable {
        case all, plant, animal, manMade

        var title: String {
            switch self {
            case .all: "All"
            case .plant: "Plant"
            case .animal: "Animal"
            case .manMade: "Man-made"
            }
        }

        var families: Set<UKINPFabrics.Family> {
            switch self {
            case .all: Set(UKINPFabrics.Family.allCases)
            case .plant: [.plant]
            case .animal: [.animal]
            case .manMade: [.manMade]
            }
        }
    }

    private let mode: Mode
    private let search = UISearchController(searchResultsController: nil)
    private let table = UITableView(frame: .zero, style: .insetGrouped)
    private var fabrics = UKINPFabrics.all
    private var sections: [Section] = [.fabrics]

    init(mode: Mode) {
        self.mode = mode
        let (title, id): (String, String) = switch mode {
        case .always: ("Always shown", "INP-12-always")
        case .hiddenWhileScrolling: ("Hidden while scrolling", "INP-12-scroll")
        case .suggestions: ("Suggestions and scopes", "INP-13-suggestions")
        case .tokens: ("Search tokens", "INP-13-tokens")
        case .presented: ("Opened by a button", "INP-13-presented")
        }
        super.init(title: title, id: id)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        table.dataSource = self
        table.delegate = self
        table.backgroundColor = UKTheme.background
        table.keyboardDismissMode = .onDrag
        view.addSubview(table)
        table.pin(to: view)

        search.searchResultsUpdater = self
        search.delegate = self
        search.obscuresBackgroundDuringPresentation = false
        search.searchBar.placeholder = mode == .hiddenWhileScrolling ? nil : "Search fabrics"
        search.searchBar.accessibilityIdentifier = "\(demoID)-search"
        navigationItem.searchController = search
        navigationItem.hidesSearchBarWhenScrolling = mode == .hiddenWhileScrolling
        navigationItem.preferredSearchBarPlacement = .stacked
        definesPresentationContext = true

        switch mode {
        case .suggestions:
            search.searchBar.scopeButtonTitles = Scope.allCases.map(\.title)
            search.searchBar.delegate = self
        case .tokens:
            sections = [.tokens, .fabrics]
            search.searchBar.searchTextField.tokens = [Self.token(for: .plant)]
        case .presented:
            sections = [.presented, .fabrics]
        default:
            break
        }
        filter()
    }

    // MARK: Searching

    private var families: [UKINPFabrics.Family] {
        search.searchBar.searchTextField.tokens.compactMap { $0.representedObject as? String }.compactMap(UKINPFabrics.Family.init(rawValue:))
    }

    private static func token(for family: UKINPFabrics.Family) -> UISearchToken {
        let token = UISearchToken(icon: UIImage(systemName: family.symbol), text: family.rawValue)
        token.representedObject = family.rawValue
        return token
    }

    func updateSearchResults(for searchController: UISearchController) {
        filter()
    }

    func updateSearchResults(for searchController: UISearchController, selecting searchSuggestion: any UISearchSuggestion) {
        // A suggestion is chosen with a tap, not typed: it becomes the field's text.
        search.searchBar.text = searchSuggestion.localizedSuggestion
        filter()
    }

    func searchBar(_ searchBar: UISearchBar, selectedScopeButtonIndexDidChange selectedScope: Int) {
        filter()
    }

    func didPresentSearchController(_ searchController: UISearchController) {
        guard mode == .presented else { return }
        DispatchQueue.main.async { searchController.searchBar.becomeFirstResponder() }
        reloadPresented()
    }

    func didDismissSearchController(_ searchController: UISearchController) {
        reloadPresented()
    }

    private func filter() {
        let text = search.searchBar.text ?? ""
        switch mode {
        case .suggestions:
            let scope = Scope(rawValue: search.searchBar.selectedScopeButtonIndex) ?? .all
            fabrics = UKINPFabrics.matching(text, in: scope.families)
            if text.isEmpty {
                search.searchSuggestions = [("Cotton", "Cotton"), ("Wool", "wool"), ("Twill", "twill")].map { title, completion in
                    UISearchSuggestionItem(localizedSuggestion: completion, localizedDescription: "Try \(title.lowercased())", iconImage: UIImage(systemName: "sparkle.magnifyingglass"))
                }
            } else {
                search.searchSuggestions = fabrics.prefix(4).map { fabric in
                    UISearchSuggestionItem(localizedSuggestion: fabric.name, localizedDescription: nil, iconImage: UIImage(systemName: "magnifyingglass"))
                }
            }
        case .tokens:
            let chosen = families
            fabrics = UKINPFabrics.matching(text, in: chosen.isEmpty ? Set(UKINPFabrics.Family.allCases) : Set(chosen))
        default:
            fabrics = UKINPFabrics.matching(text)
        }
        table.reloadData()
        setNeedsUpdateContentUnavailableConfiguration()
    }

    override func updateContentUnavailableConfiguration(using state: UIContentUnavailableConfigurationState) {
        // With nothing else in the table, an empty result fills the screen with the system's view.
        guard fabrics.isEmpty, sections == [.fabrics] else {
            contentUnavailableConfiguration = nil
            return
        }
        contentUnavailableConfiguration = UIContentUnavailableConfiguration.search().updated(for: state)
    }

    private func reloadPresented() {
        guard let index = sections.firstIndex(of: .presented) else { return }
        table.reloadSections(IndexSet(integer: index), with: .none)
    }

    // MARK: The table

    func numberOfSections(in tableView: UITableView) -> Int { sections.count }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch sections[section] {
        case .tokens: UKINPFabrics.Family.allCases.count
        case .presented: 2
        case .fabrics: sections == [.fabrics] ? fabrics.count : max(fabrics.count, 1)
        }
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        switch sections[section] {
        case .tokens: "Tokens in the field"
        case .presented: nil
        case .fabrics: sections == [.fabrics] ? nil : "Fabrics"
        }
    }

    func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        switch sections[section] {
        case .tokens: "A token is a filter drawn inside the search field. Delete one with the keyboard, or tap its row here."
        case .fabrics where mode == .hiddenWhileScrolling: "Scroll the list up: the search field slides under the navigation bar."
        default: nil
        }
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        switch sections[indexPath.section] {
        case .tokens:
            let family = UKINPFabrics.Family.allCases[indexPath.row]
            let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
            var content = cell.defaultContentConfiguration()
            content.text = family.rawValue
            content.image = UIImage(systemName: families.contains(family) ? "checkmark.circle.fill" : "circle")
            content.textProperties.color = view.tintColor
            cell.contentConfiguration = content
            cell.accessibilityIdentifier = "INP-13-token-\(family.rawValue)"
            cell.accessibilityTraits = .button
            return cell
        case .presented:
            let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
            if indexPath.row == 0 {
                var content = cell.defaultContentConfiguration()
                content.text = search.isActive ? "Close the search" : "Open the search"
                content.textProperties.color = view.tintColor
                cell.contentConfiguration = content
                cell.accessibilityIdentifier = "INP-13-present"
                cell.accessibilityTraits = .button
            } else {
                var content = UIListContentConfiguration.valueCell()
                content.text = "isActive"
                content.secondaryText = search.isActive ? "true" : "false"
                cell.contentConfiguration = content
                cell.selectionStyle = .none
            }
            return cell
        case .fabrics:
            guard indexPath.row < fabrics.count else {
                let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
                var content = cell.defaultContentConfiguration()
                content.text = "No fabric matches."
                content.textProperties.color = .secondaryLabel
                cell.contentConfiguration = content
                cell.selectionStyle = .none
                return cell
            }
            return UKINPFabrics.cell(for: fabrics[indexPath.row])
        }
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        switch sections[indexPath.section] {
        case .tokens:
            // A token is added or taken away with a tap on its row, not while the user types.
            let family = UKINPFabrics.Family.allCases[indexPath.row]
            let field = search.searchBar.searchTextField
            if let index = field.tokens.firstIndex(where: { $0.representedObject as? String == family.rawValue }) {
                field.removeToken(at: index)
            } else {
                field.insertToken(Self.token(for: family), at: field.tokens.count)
            }
            filter()
        case .presented where indexPath.row == 0:
            search.isActive.toggle()
            reloadPresented()
        default:
            break
        }
    }
}

/// INP-13: a tab bar controller whose last tab is the search tab. From iOS 26 the system draws
/// that tab apart from the others and turns it into the search field when it is chosen.
@available(iOS 18, *)
enum UKINPSearchTabs {
    static func make() -> UIViewController {
        let tabs = UITabBarController(tabs: [
            UITab(title: "Fabrics", image: UIImage(systemName: "square.grid.2x2"), identifier: "fabrics") { _ in
                UKNavigationController(rootViewController: UKINPTabPage(title: "Fabrics", families: Set(UKINPFabrics.Family.allCases), searches: false))
            },
            UITab(title: "Plant", image: UIImage(systemName: "leaf"), identifier: "plant") { _ in
                UKNavigationController(rootViewController: UKINPTabPage(title: "Plant", families: [.plant], searches: false))
            },
            UISearchTab { _ in
                UKNavigationController(rootViewController: UKINPTabPage(title: "Search", families: Set(UKINPFabrics.Family.allCases), searches: true))
            },
        ])
        tabs.view.tintColor = .systemBlue
        tabs.view.accessibilityIdentifier = "INP-13-tabs-screen"
        return tabs
    }
}

/// A page of the tab bar controller of INP-13: a table of fabrics, with a search field on the
/// search tab's page, and the button that closes the cover.
private final class UKINPTabPage: UKController, UITableViewDataSource, UISearchResultsUpdating {
    private let families: Set<UKINPFabrics.Family>
    private let searches: Bool
    private let table = UITableView(frame: .zero, style: .insetGrouped)
    private var fabrics: [UKINPFabrics.Fabric] = []

    init(title: String, families: Set<UKINPFabrics.Family>, searches: Bool) {
        self.families = families
        self.searches = searches
        super.init(nibName: nil, bundle: nil)
        self.title = title
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        screenName = "uikit/catalog/INP/INP-13-tabs"
        navigationItem.leftBarButtonItem = UKCloseButton.item(for: self)
        table.dataSource = self
        table.backgroundColor = UKTheme.background
        view.addSubview(table)
        table.pin(to: view)
        if searches {
            let search = UISearchController(searchResultsController: nil)
            search.searchResultsUpdater = self
            search.obscuresBackgroundDuringPresentation = false
            search.searchBar.placeholder = "Search fabrics"
            navigationItem.searchController = search
        }
        fabrics = UKINPFabrics.matching("", in: families)
    }

    func updateSearchResults(for searchController: UISearchController) {
        fabrics = UKINPFabrics.matching(searchController.searchBar.text ?? "", in: families)
        table.reloadData()
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { fabrics.count }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        UKINPFabrics.cell(for: fabrics[indexPath.row])
    }
}
