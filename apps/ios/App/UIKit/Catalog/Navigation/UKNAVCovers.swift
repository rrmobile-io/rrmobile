import UIKit

// The screens that rows of section NAV open over the whole window. Each is the root of its own
// navigation, a tab bar controller, a split view or a stack, which no navigation stack can
// push. Each page has the cover's close button as its leading item.

/// A close button for a cover's page, with the row's own identifier.
private func closeItem(for controller: UIViewController, id: String) -> UIBarButtonItem {
    let item = UKCloseButton.item(for: controller)
    item.accessibilityIdentifier = "\(id)-close"
    return item
}

/// One page of a tab bar cover: which tab is selected, a note, and rows to scroll.
final class UKNAVTabPage: UKController {
    private let pageTitle: String
    private let coverID: String
    private let note: String
    private let rowCount: Int
    private let selected = UKNAVValueLine("Selected tab", value: "", id: "NAV-06-selected")

    init(_ title: String, cover id: String, note: String, rows: Int = 40) {
        pageTitle = title
        coverID = id
        self.note = note
        rowCount = rows
        super.init(nibName: nil, bundle: nil)
        self.title = title
        screenName = "uikit/catalog/NAV/\(id)/\(title)"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.largeTitleDisplayMode = .always
        navigationItem.leftBarButtonItem = closeItem(for: self, id: coverID)
        ukNAVInstall(UKNAVTable([
            .init(footer: note, rows: [.view(selected)]),
            .init(header: "Rows to scroll", rows: UKNAVTable.numberedRows(pageTitle, count: rowCount)),
        ]))
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.navigationBar.prefersLargeTitles = true
        selected.value = tabBarController?.selectedViewController.flatMap { ($0 as? UINavigationController)?.viewControllers.first?.title ?? $0.title } ?? pageTitle
    }
}

private func page(_ title: String, cover id: String, note: String, rows: Int = 40) -> UINavigationController {
    UINavigationController(rootViewController: UKNAVTabPage(title, cover: id, note: note, rows: rows))
}

// MARK: - NAV-06-old

/// Seven tabs made the older way, with view controllers and their `tabBarItem`s. An iPhone
/// shows four of them and a More tab, a list the system owns, for the other three.
final class UKNAVClassicTabsController: UITabBarController {
    init() {
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .fullScreen
        let note = "Each tab is a view controller with a tabBarItem. Saved has a badge. There are seven: an iPhone puts the last three behind More, a list the system owns."
        let tabs: [(String, String)] = [
            ("Shop", "bag"), ("Saved", "heart"), ("Orders", "shippingbox"), ("Stores", "mappin.and.ellipse"),
            ("Account", "person"), ("Returns", "arrow.uturn.backward"), ("Help", "questionmark.circle"),
        ]
        viewControllers = tabs.map { title, symbol in
            let controller = page(title, cover: "NAV-06-old", note: note)
            controller.tabBarItem = UITabBarItem(title: title, image: UIImage(systemName: symbol), selectedImage: UIImage(systemName: "\(symbol).fill"))
            controller.tabBarItem.accessibilityIdentifier = "NAV-06-old-\(title.lowercased())"
            if title == "Saved" { controller.tabBarItem.badgeValue = "3" }
            return controller
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.accessibilityIdentifier = "NAV-06-old-screen"
        // The More list belongs to the system, but the cover needs its close button there too.
        moreNavigationController.topViewController?.navigationItem.leftBarButtonItem = closeItem(for: moreNavigationController, id: "NAV-06-old")
    }
}

// MARK: - NAV-06-tabs, NAV-03-tabs, NAV-05-tabs

/// Four tabs and a search tab, made with `UITab`. The variant adds what one row is about.
@available(iOS 18, *)
final class UKNAVTabsController: UITabBarController {
    enum Variant {
        /// Row NAV-06: the tab bar as it is.
        case plain
        /// Row NAV-03: the tab bar shrinks while a list scrolls down.
        case minimizing
        /// Row NAV-05: a view of the app's own above the tab bar.
        case accessory
    }

    private let variant: Variant

    init(variant: Variant) {
        self.variant = variant
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .fullScreen
        let id = "NAV-06-tabs"
        let note: String
        switch variant {
        case .plain:
            note = "Saved and Orders have a badge. The last tab is a UISearchTab: from iOS 26 the system draws it apart from the others."
        case .minimizing:
            note = "Scroll the rows down: the tab bar shrinks to the selected tab. Scroll up and it comes back."
        case .accessory:
            note = "The line above the tab bar is the bottomAccessory. It stays there on every tab."
        }
        func tab(_ title: String, _ symbol: String, badge: String? = nil) -> UITab {
            let tab = UITab(title: title, image: UIImage(systemName: symbol), identifier: title.lowercased()) { _ in
                page(title, cover: id, note: note)
            }
            tab.badgeValue = badge
            return tab
        }
        let search = UISearchTab { _ in
            let root = UKNAVTabPage("Search", cover: id, note: note)
            let controller = UISearchController()
            controller.searchBar.placeholder = "Search the shop"
            root.navigationItem.searchController = controller
            return UINavigationController(rootViewController: root)
        }
        tabs = [tab("Shop", "bag"), tab("Saved", "heart", badge: "3"), tab("Orders", "shippingbox", badge: "New"), tab("Account", "person"), search]
        if #available(iOS 26, *) {
            switch variant {
            case .plain:
                break
            case .minimizing:
                tabBarMinimizeBehavior = .onScrollDown
            case .accessory:
                bottomAccessory = UITabAccessory(contentView: Self.accessory())
            }
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.accessibilityIdentifier = "NAV-06-tabs-screen"
    }

    /// The bottom accessory of NAV-05: a parcel that arrives today.
    private static func accessory() -> UIView {
        let icon = UIImageView(image: UIImage(systemName: "shippingbox.fill"))
        icon.setContentHuggingPriority(.required, for: .horizontal)
        let label = UILabel()
        label.text = "Order RR-10482 arrives today"
        label.font = UIFont.preferredFont(forTextStyle: .subheadline)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .label
        let track = UIButton(configuration: .plain(), primaryAction: UIAction(title: "Track") { _ in })
        track.setContentHuggingPriority(.required, for: .horizontal)
        track.setContentCompressionResistancePriority(.required, for: .horizontal)
        let row = UIStackView([icon, label, track], axis: .horizontal, spacing: 8, alignment: .center)
        row.isLayoutMarginsRelativeArrangement = true
        row.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 8)
        row.accessibilityIdentifier = "NAV-05-accessory"
        return row
    }
}

// MARK: - NAV-17

/// Tabs, three of them in two groups, in the mode that lets an iPad show them as a sidebar.
@available(iOS 18, *)
final class UKNAVSidebarTabsController: UITabBarController {
    init() {
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .fullScreen
        mode = .tabSidebar
        let id = "NAV-17-tabs"
        let note = "Home and New in are tabs of their own. The other three belong to two groups, Collections and Account, which a sidebar shows as headings. An iPhone shows the tabs in a tab bar."
        func tab(_ title: String, _ symbol: String) -> UITab {
            UITab(title: title, image: UIImage(systemName: symbol), identifier: title.lowercased()) { _ in
                page(title, cover: id, note: note, rows: 12)
            }
        }
        let collections = UITabGroup(title: "Collections", image: UIImage(systemName: "square.grid.2x2"), identifier: "collections", children: [
            tab("Outerwear", "cloud.rain"),
            tab("Knitwear", "scribble.variable"),
        ]) { _ in page("Collections", cover: id, note: note, rows: 12) }
        let account = UITabGroup(title: "Account", image: UIImage(systemName: "person"), identifier: "account", children: [
            tab("Orders", "shippingbox"),
        ]) { _ in page("Account", cover: id, note: note, rows: 12) }
        tabs = [tab("Home", "house"), tab("New in", "sparkles"), collections, account]
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.accessibilityIdentifier = "NAV-17-tabs-screen"
    }
}

// MARK: - NAV-18

/// A split view of two or three columns: departments, the items of one, and one item. On an
/// iPhone it collapses into one stack: picking a row pushes the next column.
final class UKNAVSplitController: UISplitViewController, UISplitViewControllerDelegate {
    private let threeColumns: Bool
    private let id: String
    private let departments = [
        "Outerwear": ["Wool coat", "Rain jacket", "Quilted vest"],
        "Knitwear": ["Merino jumper", "Cashmere scarf"],
        "Shoes": ["Leather boots", "Canvas sneakers", "Suede loafers"],
    ]
    private var names: [String] { departments.keys.sorted() }
    private let sidebar = UKController()
    private let items = UKController()
    private let detail = UKController()
    private var sidebarTable: UKNAVTable!
    private var itemsTable: UKNAVTable!

    init(threeColumns: Bool) {
        self.threeColumns = threeColumns
        id = threeColumns ? "NAV-18-three" : "NAV-18-two"
        super.init(style: threeColumns ? .tripleColumn : .doubleColumn)
        modalPresentationStyle = .fullScreen
        preferredDisplayMode = threeColumns ? .twoBesideSecondary : .oneBesideSecondary
        preferredSplitBehavior = .tile
        delegate = self
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.accessibilityIdentifier = "\(id)-screen"

        sidebar.title = "Departments"
        sidebar.screenName = "uikit/catalog/NAV/\(id)"
        sidebar.navigationItem.leftBarButtonItem = closeItem(for: sidebar, id: id)
        let prominent = UKOVLToggleRow("Prominent detail style", isOn: false, id: "\(id)-prominent") { [weak self] on in
            // Overlay is the split behavior of SwiftUI's prominentDetail style; tile of balanced.
            self?.preferredSplitBehavior = on ? .overlay : .tile
        }
        sidebarTable = UKNAVTable([
            .init(footer: "The first column: a list to pick from. The style switch below only shows in a wide window.", rows: names.map { name in
                .link(name, id: "\(id)-\(name.lowercased())") { [weak self] in self?.pick(department: name) }
            }),
            .init(rows: [.view(prominent)]),
        ])
        sidebar.loadViewIfNeeded()
        sidebar.ukNAVInstall(sidebarTable)

        if threeColumns {
            items.title = "Items"
            itemsTable = UKNAVTable([])
            items.loadViewIfNeeded()
            items.ukNAVInstall(itemsTable)
            showEmpty(items, "Pick a department", symbol: "sidebar.leading")
            setViewController(items, for: .supplementary)
        }
        detail.loadViewIfNeeded()
        showEmpty(detail, threeColumns ? "Pick an item" : "Pick a department", symbol: "hand.tap")
        setViewController(sidebar, for: .primary)
        setViewController(detail, for: .secondary)
        if #available(iOS 26, *) {
            addInspector()
        }
    }

    /// From iOS 26 a split view has a fourth column, the inspector, at the trailing edge of a
    /// wide window. On an iPhone it opens as a sheet over the detail.
    @available(iOS 26, *)
    private func addInspector() {
        let inspector = UKController()
        inspector.showsSettingsButton = false
        inspector.title = "Inspector"
        inspector.navigationItem.largeTitleDisplayMode = .never
        inspector.screenName = "uikit/catalog/NAV/\(id)/inspector"
        inspector.loadViewIfNeeded()
        inspector.view.accessibilityIdentifier = "\(id)-inspector-column"
        let gift = UKOVLToggleRow("Gift wrap", isOn: false, id: "\(id)-gift") { _ in }
        inspector.ukNAVInstall(UKNAVTable([
            .init(
                footer: "The inspector column: details of what the detail column shows, beside it in a wide window.",
                rows: [.value("Stock", "12 in store"), .value("Delivery", "2 to 3 days"), .view(gift)]
            ),
        ]))
        setViewController(inspector, for: .inspector)
        minimumInspectorColumnWidth = 260
        maximumInspectorColumnWidth = 360
        let toggle = UIBarButtonItem(image: UIImage(systemName: "info.circle"), primaryAction: UIAction { [weak self] _ in
            guard let self else { return }
            if isShowing(.inspector) { hide(.inspector) } else { show(.inspector) }
        })
        toggle.accessibilityLabel = "Inspector"
        toggle.accessibilityIdentifier = "\(id)-inspector"
        detail.navigationItem.rightBarButtonItems = [detail.navigationItem.rightBarButtonItem, toggle].compactMap { $0 }
    }

    private func pick(department: String) {
        if threeColumns {
            items.title = department
            items.contentUnavailableConfiguration = nil
            itemsTable.sections = [.init(rows: (departments[department] ?? []).map { name in
                .link(name, id: "\(id)-item") { [weak self] in self?.pick(item: name) }
            })]
            show(.supplementary)
        } else {
            pick(item: department)
        }
    }

    private func pick(item name: String) {
        detail.title = name
        detail.navigationItem.largeTitleDisplayMode = .never
        detail.contentUnavailableConfiguration = nil
        detail.view.subviews.forEach { $0.removeFromSuperview() }
        let icon = UIImageView(image: UIImage(systemName: "tag", withConfiguration: UIImage.SymbolConfiguration(textStyle: .largeTitle)))
        icon.tintColor = UKTheme.accent
        let label = UKLabel(name, style: .headlineSmall)
        let stack = UIStackView([icon, label, UKReadout("the detail column")], spacing: 12, alignment: .center)
        stack.accessibilityIdentifier = "\(id)-detail"
        detail.view.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: detail.view.safeAreaLayoutGuide.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: detail.view.safeAreaLayoutGuide.centerYAnchor),
            stack.widthAnchor.constraint(lessThanOrEqualTo: detail.view.safeAreaLayoutGuide.widthAnchor, constant: -32),
        ])
        show(.secondary)
    }

    private func showEmpty(_ controller: UIViewController, _ text: String, symbol: String) {
        var configuration = UIContentUnavailableConfiguration.empty()
        configuration.image = UIImage(systemName: symbol)
        configuration.text = text
        controller.contentUnavailableConfiguration = configuration
    }

    /// On an iPhone the collapsed stack starts at the departments.
    func splitViewController(_ svc: UISplitViewController, topColumnForCollapsingToProposedTopColumn proposedTopColumn: UISplitViewController.Column) -> UISplitViewController.Column {
        .primary
    }
}

// MARK: - NAV-19

/// Two tabs, each with a navigation stack of its own. Every screen can push, show, pop, pop to
/// the root, replace itself, follow a deep link, and present a screen of its own.
final class UKNAVStacksController: UITabBarController {
    init() {
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .fullScreen
        viewControllers = [("First", "1.square"), ("Second", "2.square")].map { name, symbol in
            let stack = UINavigationController(rootViewController: UKNAVStackPage(name: name, level: 0))
            stack.tabBarItem = UITabBarItem(title: "\(name) stack", image: UIImage(systemName: symbol), tag: 0)
            return stack
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.accessibilityIdentifier = "NAV-19-stacks-screen"
    }
}

/// One screen of a NAV-19 stack. Its level is its place in the stack: 0 for the root.
final class UKNAVStackPage: UKController {
    private let name: String
    private let level: Int
    private let path = UKNAVValueLine("Path", value: "", id: "NAV-19-path")
    private var table: UKNAVTable!

    init(name: String, level: Int) {
        self.name = name
        self.level = level
        super.init(nibName: nil, bundle: nil)
        title = level == 0 ? "\(name) stack" : "Screen \(level)"
        navigationItem.largeTitleDisplayMode = .never
        screenName = "uikit/catalog/NAV/NAV-19/\(name.lowercased())/\(level)"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        if navigationController?.viewControllers.first === self || level == 0 {
            navigationItem.leftBarButtonItem = closeItem(for: self, id: "NAV-19-stacks")
            navigationItem.leftItemsSupplementBackButton = true
        }
        table = UKNAVTable([])
        ukNAVInstall(table)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        rebuild()
    }

    /// During a replace the outgoing screen is still in the stack when this one is about to
    /// appear, so the path is read again once the transition is over.
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        rebuild()
    }

    /// The levels above the root, as SwiftUI's path is.
    private var levels: [Int] {
        (navigationController?.viewControllers ?? []).compactMap { ($0 as? UKNAVStackPage)?.level }.filter { $0 > 0 }
    }

    private func rebuild() {
        let atRoot = levels.isEmpty
        path.value = atRoot ? "empty" : levels.map(String.init).joined(separator: " › ")
        table.sections = [
            .init(
                footer: "The other tab keeps its own stack while this one changes. Drag from the leading edge to go back; stop half-way and both screens show.",
                rows: [.value("This screen", level == 0 ? "the root" : "screen \(level)"), .view(path)]
            ),
            .init(header: "Go forward", rows: [
                .action("Push with show(_:sender:)", id: "NAV-19-link") { [weak self] in
                    guard let self else { return }
                    show(UKNAVStackPage(name: name, level: level + 1), sender: self)
                },
                .action("Push with pushViewController", id: "NAV-19-push") { [weak self] in
                    guard let self else { return }
                    navigationController?.pushViewController(UKNAVStackPage(name: name, level: level + 1), animated: true)
                },
                .action("Deep link: set the stack to 1 › 2 › 3", id: "NAV-19-deep-link") { [weak self] in
                    guard let self, let navigation = navigationController, let root = navigation.viewControllers.first else { return }
                    navigation.setViewControllers([root] + (1...3).map { UKNAVStackPage(name: self.name, level: $0) }, animated: true)
                },
                .action("Present a screen, and dismiss it", id: "NAV-19-present") { [weak self] in
                    self?.ukOVLPresent(UINavigationController(rootViewController: UKNAVPresentedPage()))
                },
            ]),
            .init(header: "Go back", rows: [
                .action("Pop", id: "NAV-19-pop", enabled: !atRoot) { [weak self] in
                    self?.navigationController?.popViewController(animated: true)
                },
                .action("Pop to the root", id: "NAV-19-root", enabled: !atRoot) { [weak self] in
                    self?.navigationController?.popToRootViewController(animated: true)
                },
                .action("Replace this screen with screen \(level + 10)", id: "NAV-19-replace", enabled: !atRoot) { [weak self] in
                    guard let self, let navigation = navigationController else { return }
                    navigation.setViewControllers(navigation.viewControllers.dropLast() + [UKNAVStackPage(name: name, level: level + 10)], animated: true)
                },
            ]),
        ]
    }
}

/// The screen NAV-19 presents over its stacks: a sheet with its own navigation bar.
final class UKNAVPresentedPage: UKController {
    override func viewDidLoad() {
        showsSettingsButton = false
        super.viewDidLoad()
        title = "Presented"
        screenName = "uikit/catalog/NAV/NAV-19/presented"
        view.accessibilityIdentifier = "NAV-19-presented"
        let done = UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak self] _ in self?.dismiss(animated: true) })
        done.accessibilityIdentifier = "NAV-19-dismiss"
        // From iOS 26 Done is filled with its tint; the bar's other items are drawn in the label color.
        done.tintColor = .systemBlue
        navigationItem.rightBarButtonItem = done
        ukNAVInstall(UKNAVTable([.init(rows: [.text("present(_:animated:) put this screen over the stacks. Done calls dismiss(animated:); a drag down dismisses it too.")])]))
    }
}

// MARK: - NAV-20-cover

/// The simplest cover there is: a title and a button that closes it.
final class UKNAVPlainCover: UKController {
    override func viewDidLoad() {
        showsSettingsButton = false
        super.viewDidLoad()
        modalPresentationStyle = .fullScreen
        screenName = "uikit/catalog/NAV/NAV-20-cover"
        view.accessibilityIdentifier = "NAV-20-cover-screen"
        let icon = UIImageView(image: UIImage(systemName: "rectangle.portrait.and.arrow.forward", withConfiguration: UIImage.SymbolConfiguration(textStyle: .largeTitle)))
        icon.tintColor = UKTheme.onSurface
        let title = UKLabel("A full screen cover", style: .headlineSmall)
        let text = UKLabel("It has no navigation bar and no way back but its own button.", style: .bodyMedium, color: UKTheme.onSurfaceVariant)
        text.textAlignment = .center
        let close = ukButton("Close", style: .borderedProminent(), id: "NAV-20-cover-close") { [weak self] in self?.dismiss(animated: true) }
        let stack = UIStackView([icon, title, text, close], spacing: 16, alignment: .center)
        view.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 32),
            stack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -32),
        ])
    }
}

// MARK: - NAV-20-custom

/// A stack whose pushes and pops use an animation of the row's own: the navigation
/// controller's delegate hands it a `UIViewControllerAnimatedTransitioning`.
final class UKNAVCustomTransitionController: UINavigationController, UINavigationControllerDelegate {
    private let animator = UKNAVRiseAnimator()

    init() {
        super.init(rootViewController: UKNAVCustomTransitionPage(level: 0))
        modalPresentationStyle = .fullScreen
        delegate = self
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func navigationController(_ navigationController: UINavigationController, animationControllerFor operation: UINavigationController.Operation, from fromVC: UIViewController, to toVC: UIViewController) -> (any UIViewControllerAnimatedTransitioning)? {
        animator.pushing = operation == .push
        return animator
    }
}

/// A screen of the NAV-20 custom transition stack.
final class UKNAVCustomTransitionPage: UKController {
    private let level: Int

    init(level: Int) {
        self.level = level
        super.init(nibName: nil, bundle: nil)
        title = level == 0 ? "Custom transition" : "Screen \(level)"
        navigationItem.largeTitleDisplayMode = .never
        screenName = "uikit/catalog/NAV/NAV-20-custom/\(level)"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.accessibilityIdentifier = "NAV-20-custom-screen"
        if level == 0 { navigationItem.leftBarButtonItem = closeItem(for: self, id: "NAV-20-custom") }
        ukNAVInstall(UKNAVTable([
            .init(
                footer: "Each screen rises from below and fades in; going back, it sinks and fades out. The edge swipe back does not work with an animation of the app's own unless the app drives it too, and this one does not.",
                rows: [.action("Push the next screen", id: "NAV-20-custom-push") { [weak self] in
                    guard let self else { return }
                    navigationController?.pushViewController(UKNAVCustomTransitionPage(level: level + 1), animated: true)
                }]
            ),
        ]))
    }
}

/// The animation of NAV-20-custom: the new screen rises 80 points and fades in over the old one.
final class UKNAVRiseAnimator: NSObject, UIViewControllerAnimatedTransitioning {
    var pushing = true

    func transitionDuration(using transitionContext: (any UIViewControllerContextTransitioning)?) -> TimeInterval { 0.4 }

    func animateTransition(using transitionContext: any UIViewControllerContextTransitioning) {
        guard let from = transitionContext.view(forKey: .from), let to = transitionContext.view(forKey: .to),
              let toController = transitionContext.viewController(forKey: .to) else {
            transitionContext.completeTransition(false)
            return
        }
        let container = transitionContext.containerView
        to.frame = transitionContext.finalFrame(for: toController)
        let lift = CGAffineTransform(translationX: 0, y: 80)
        if pushing {
            container.addSubview(to)
            to.alpha = 0
            to.transform = lift
        } else {
            container.insertSubview(to, belowSubview: from)
        }
        UIView.animate(withDuration: transitionDuration(using: transitionContext), delay: 0, options: .curveEaseOut) { [pushing] in
            if pushing {
                to.alpha = 1
                to.transform = .identity
            } else {
                from.alpha = 0
                from.transform = lift
            }
        } completion: { _ in
            from.alpha = 1
            from.transform = .identity
            transitionContext.completeTransition(!transitionContext.transitionWasCancelled)
        }
    }
}

// MARK: - NAV-51

/// A stack whose bar is styled the way it was before iOS 13: `barTintColor`, a background
/// image and an empty `shadowImage`, set on the bar itself, with no appearance object.
final class UKNAVOldStyleController: UINavigationController {
    init() {
        super.init(rootViewController: UKNAVOldStylePage())
        modalPresentationStyle = .fullScreen
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (self: Self, _: UITraitCollection) in
            self.style()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.accessibilityIdentifier = "NAV-51-old-screen"
        view.backgroundColor = UKTheme.background
        style()
    }

    private func style() {
        let color = UKTheme.accentContainer.resolvedColor(with: traitCollection)
        navigationBar.barTintColor = color
        // A one-point image of the color, stretched: the background image the old bars used.
        let image = UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1)).image { context in
            color.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 1, height: 1))
        }
        navigationBar.setBackgroundImage(image, for: .default)
        navigationBar.shadowImage = UIImage()
        navigationBar.titleTextAttributes = [.foregroundColor: UKTheme.onAccentContainer]
    }
}

/// The root of NAV-51: what styles the bar, and a screen to push under the same bar.
final class UKNAVOldStylePage: UKController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "The old way"
        navigationItem.largeTitleDisplayMode = .never
        screenName = "uikit/catalog/NAV/NAV-51-old"
        navigationItem.leftBarButtonItem = closeItem(for: self, id: "NAV-51-old")
        ukNAVInstall(UKNAVTable([
            .init(
                footer: "There is no UINavigationBarAppearance here. barTintColor, setBackgroundImage(_:for:) and an empty shadowImage style the bar itself, as apps did before iOS 13. The bar has no line under it. From iOS 15 this look shows once rows scroll under the bar; at the top of the list the bar is clear.",
                rows: [.link("Push a screen under the same bar", id: "NAV-51-link") { [weak self] in
                    let next = UKController()
                    next.title = "Second screen"
                    next.navigationItem.largeTitleDisplayMode = .never
                    next.screenName = "uikit/catalog/NAV/NAV-51-old/second"
                    next.view.accessibilityIdentifier = "NAV-51-second"
                    self?.navigationController?.pushViewController(next, animated: true)
                }]
            ),
            .init(header: "Rows to scroll", rows: UKNAVTable.orderRows(20)),
        ]))
    }
}

// MARK: - NAV-52

/// A sheet with Cancel, Save and Discard in its bar, and two screens with the editor and the
/// browser styles of `UINavigationItem`.
final class UKNAVRolesSheet: UINavigationController {
    init(answer: @escaping (String) -> Void) {
        super.init(rootViewController: UKNAVRolesPage(answer: answer))
        modalPresentationStyle = .pageSheet
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.accessibilityIdentifier = "NAV-52-sheet"
    }
}

final class UKNAVRolesPage: UKController {
    private let answer: (String) -> Void

    init(answer: @escaping (String) -> Void) {
        self.answer = answer
        super.init(nibName: nil, bundle: nil)
        showsSettingsButton = false
        title = "New address"
        navigationItem.largeTitleDisplayMode = .never
        screenName = "uikit/catalog/NAV/NAV-52-sheet"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        let cancel = UIBarButtonItem(systemItem: .cancel, primaryAction: UIAction { [weak self] _ in self?.close("Cancel") })
        cancel.accessibilityIdentifier = "NAV-52-cancel"
        let save = UIBarButtonItem(systemItem: .save, primaryAction: UIAction { [weak self] _ in self?.close("Save") })
        save.accessibilityIdentifier = "NAV-52-save"
        if #available(iOS 26, *) {
            save.style = .prominent
        } else {
            save.style = .done
        }
        // A prominent item is filled with its own tint, which the bar's items do not inherit.
        save.tintColor = .systemBlue
        let discard = UIBarButtonItem(title: "Discard", primaryAction: UIAction { [weak self] _ in self?.close("Discard") })
        // A bar item has no destructive style: the app colors it red itself.
        discard.tintColor = .systemRed
        discard.accessibilityIdentifier = "NAV-52-discard"
        navigationItem.leftBarButtonItem = cancel
        navigationItem.rightBarButtonItems = [save, discard]

        let standard = UKOVLToggleRow("Use as my standard address", isOn: true, id: "NAV-52-standard") { _ in }
        ukNAVInstall(UKNAVTable([
            .init(
                footer: "Cancel and Save are system items, and Save has the prominent style on iOS 26. Discard is a plain item in red.",
                rows: [.view(standard)]
            ),
            .init(header: "UINavigationItem.style", rows: [
                .link("A screen with the editor style", id: "NAV-52-editor") { [weak self] in
                    self?.navigationController?.pushViewController(UKNAVStylePage(
                        style: .editor,
                        title: "Editor style",
                        note: "The editor style puts the title at the leading edge, beside the back button, and keeps the middle of the bar for items."
                    ), animated: true)
                },
                .link("A screen with the browser style", id: "NAV-52-browser") { [weak self] in
                    self?.navigationController?.pushViewController(UKNAVStylePage(
                        style: .browser,
                        title: "Browser style",
                        note: "The browser style is for a screen that moves through content, such as files. On an iPhone it looks much like the editor style."
                    ), animated: true)
                },
            ]),
        ]))
    }

    private func close(_ text: String) {
        answer(text)
        dismiss(animated: true)
    }
}

/// A screen of NAV-52 with one of the navigation item's styles, an item and two in the overflow menu.
final class UKNAVStylePage: UKController {
    private let style: UINavigationItem.ItemStyle
    private let note: String

    init(style: UINavigationItem.ItemStyle, title: String, note: String) {
        self.style = style
        self.note = note
        super.init(nibName: nil, bundle: nil)
        showsSettingsButton = false
        self.title = title
        navigationItem.largeTitleDisplayMode = .never
        screenName = "uikit/catalog/NAV/NAV-52-sheet/\(style == .editor ? "editor" : "browser")"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.style = style
        navigationItem.rightBarButtonItem = UIBarButtonItem(image: UIImage(systemName: "plus"), primaryAction: UIAction { _ in })
        navigationItem.additionalOverflowItems = UIDeferredMenuElement.uncached { completion in
            completion([
                UIAction(title: "Duplicate", image: UIImage(systemName: "plus.square.on.square")) { _ in },
                UIAction(title: "Move", image: UIImage(systemName: "folder")) { _ in },
            ])
        }
        ukNAVInstall(UKNAVTable([.init(rows: [.text(note), .action("Share", id: "NAV-52-share") {}])]))
    }
}
