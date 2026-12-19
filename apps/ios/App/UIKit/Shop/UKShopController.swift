import UIKit

/// The UIKit shop: the twin of the SwiftUI shop (`ShopRoot`), with the same eleven screens, data,
/// texts and control identifiers, built with UIKit only. It starts at the login screens; behind
/// them is a `UITabBarController` with a navigation controller in each tab (catalog rows NAV-01
/// and NAV-06).
///
/// It is the window's root while it shows, and keeps the shop's state, `ShopState`, for that
/// long. The screens move around through it, as the SwiftUI screens do through `ShopNavigator`.
final class UKShopController: UIViewController {
    /// The rest of a "-startRoute uikit/shop/…" launch argument, such as ["details", "7"].
    let start: [String]
    /// The bag, the wishlist, the orders and the searches, while the shop shows.
    let state = ShopState()

    private var current: UIViewController?
    private var tabs: UITabBarController?
    private var stacks: [ShopTab: UKNavigationController] = [:]
    private var observer: UKObserver?

    private static let tabOrder: [ShopTab] = [.home, .search, .bag, .profile]

    init(start: [String]) {
        self.start = start
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UKTheme.background
        // The start route is read as the SwiftUI shop reads it.
        let parsed = ShopNavigator(start: start)
        // Launch argument for checks: "-signedIn YES" starts past the login as the customer,
        // not as a guest. It only counts with a start route that skips the login.
        state.signedIn = parsed.entered && UserDefaults.standard.bool(forKey: "signedIn")
        if parsed.entered {
            let paths: [ShopTab: [ShopRoute]] = [
                .home: parsed.homePath, .search: parsed.searchPath, .bag: parsed.bagPath, .profile: parsed.profilePath,
            ]
            showTabs(at: parsed.tab, paths: paths, animated: false)
        } else {
            showLogin(path: parsed.authPath, animated: false)
        }
        observer = UKObserver { [weak self] in self?.updateBadge() }
    }

    override var childForStatusBarStyle: UIViewController? { current }

    // MARK: Moving around

    /// Leaves the login screens for the shop, on the home tab.
    func enter(signedIn: Bool) {
        state.signedIn = signedIn
        showTabs(at: .home, paths: [:], animated: true)
    }

    /// Back to the login screens, with every tab as it was at the start.
    func leave() {
        showLogin(path: [], animated: true)
    }

    /// Leaves the shop for the UIKit side's home.
    func leaveShop() {
        UKRouter.shared.openHome()
    }

    /// Shows a tab as it is, as the bag button does.
    func select(_ tab: ShopTab) {
        guard let index = Self.tabOrder.firstIndex(of: tab) else { return }
        tabs?.selectedIndex = index
    }

    /// Shows a tab at its first screen.
    func show(_ tab: ShopTab) {
        stacks[tab]?.popToRootViewController(animated: false)
        select(tab)
    }

    /// Back to the first screen of the home tab.
    func showHome() {
        show(.home)
    }

    /// Shows the search tab with its field open, for the home screen's search button.
    func openSearch() {
        select(.search)
        (stacks[.search]?.viewControllers.first as? UKShopSearchController)?.openField()
    }

    /// Empties the bag tab's stack, as the checkout does when it is done.
    func resetBag() {
        stacks[.bag]?.popToRootViewController(animated: false)
    }

    /// Opens a screen on the stack of `controller`. `photo` gives the product photo the details
    /// screen grows from (catalog row ANI-07), on iOS 18 and newer.
    func push(_ route: ShopRoute, from controller: UIViewController, photo: (() -> UIView?)? = nil) {
        let next = self.controller(for: route)
        if #available(iOS 18.0, *), let photo {
            next.preferredTransition = .zoom { _ in photo() }
        }
        controller.navigationController?.pushViewController(next, animated: true)
    }

    /// The screen for a route, as the SwiftUI shop's `ShopStack` makes it.
    func controller(for route: ShopRoute) -> UIViewController {
        let next = makeController(for: route)
        switch route {
        case .details, .photoSearch, .checkout, .storeLocator:
            // These screens hide the tab bar, as in the SwiftUI shop.
            next.hidesBottomBarWhenPushed = true
        default:
            break
        }
        return next
    }

    private func makeController(for route: ShopRoute) -> UIViewController {
        switch route {
        case .signUp:
            UKShopSignUpController(root: self)
        case .forgotPassword:
            UKShopForgotPasswordController(root: self)
        case .listing(let categoryId):
            UKShopListingController(root: self, categoryId: categoryId)
        case .details(let number, _):
            UKShopDetailsController(root: self, product: ShopData.product(number))
        case .photoSearch:
            UKShopPhotoSearchController(root: self)
        case .checkout:
            UKShopCheckoutController(root: self)
        case .storeLocator(let choosing):
            UKShopStoreLocatorController(root: self, choosing: choosing)
        }
    }

    // MARK: The two parts

    private func showLogin(path: [ShopRoute], animated: Bool) {
        let login = UKShopLoginController.make(root: self)
        let stack = UKNavigationController(rootViewController: login)
        stack.setViewControllers([login] + path.map(controller(for:)), animated: false)
        tabs = nil
        stacks = [:]
        swap(to: stack, animated: animated)
    }

    private func showTabs(at tab: ShopTab, paths: [ShopTab: [ShopRoute]], animated: Bool) {
        let tabs = UITabBarController()
        var stacks: [ShopTab: UKNavigationController] = [:]
        for tab in Self.tabOrder {
            let root: UIViewController
            let title: String
            let symbol: String
            switch tab {
            case .home:
                root = UKShopHomeController(root: self)
                title = "Home"
                symbol = "house"
            case .search:
                root = UKShopSearchController(root: self)
                title = "Search"
                symbol = "magnifyingglass"
            case .bag:
                root = UKShopBagController(root: self)
                title = "Bag"
                symbol = "bag"
            case .profile:
                root = UKShopProfileController(root: self)
                title = "Profile"
                symbol = "person"
            }
            let stack = UKNavigationController(rootViewController: root)
            stack.setViewControllers([root] + (paths[tab] ?? []).map(controller(for:)), animated: false)
            stack.tabBarItem = UITabBarItem(title: title, image: UIImage(systemName: symbol), selectedImage: UIImage(systemName: symbol + ".fill"))
            stacks[tab] = stack
        }
        tabs.viewControllers = Self.tabOrder.compactMap { stacks[$0] }
        tabs.selectedIndex = Self.tabOrder.firstIndex(of: tab) ?? 0
        tabs.tabBar.tintColor = UKTheme.primary
        self.tabs = tabs
        self.stacks = stacks
        updateBadge()
        swap(to: tabs, animated: animated)
    }

    private func updateBadge() {
        let count = state.bagCount
        stacks[.bag]?.tabBarItem.badgeValue = count > 0 ? "\(count)" : nil
    }

    /// Puts `next` in place of the part that shows, with a short fade.
    private func swap(to next: UIViewController, animated: Bool) {
        let old = current
        addChild(next)
        next.view.frame = view.bounds
        next.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(next.view)
        next.didMove(toParent: self)
        current = next
        setNeedsStatusBarAppearanceUpdate()
        guard let old else { return }
        old.willMove(toParent: nil)
        let finish = {
            old.view.removeFromSuperview()
            old.removeFromParent()
        }
        guard animated, !UIAccessibility.isReduceMotionEnabled else {
            finish()
            return
        }
        next.view.alpha = 0
        UIView.animate(withDuration: 0.25, delay: 0, options: .curveEaseInOut) {
            next.view.alpha = 1
            old.view.alpha = 0
        } completion: { _ in
            finish()
        }
    }
}

/// The base of every screen of the UIKit shop: the shop's state, and the shop around it for
/// moving to other screens. Its screen name is the SwiftUI shop's with "uikit/" in front.
class UKShopScreen: UKController {
    let shop: ShopState
    private(set) weak var root: UKShopController?

    init(root: UKShopController) {
        shop = root.state
        self.root = root
        super.init(nibName: nil, bundle: nil)
    }

    /// For a screen from a storyboard.
    init?(coder: NSCoder, root: UKShopController) {
        shop = root.state
        self.root = root
        super.init(coder: coder)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Made with init(coder:root:)") }

    override func viewIsAppearing(_ animated: Bool) {
        super.viewIsAppearing(animated)
        UKShopStyle.settleDirection(in: view)
        if let bar = navigationController?.navigationBar { UKShopStyle.settleDirection(in: bar, bar: true) }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if let bar = navigationController?.navigationBar { UKShopStyle.settleDirection(in: bar, bar: true) }
    }

    /// The bag button of the navigation bar, which shows the bag tab.
    func bagItem(id: String) -> UIBarButtonItem {
        UKShopBagButton(shop: shop, id: id) { [weak self] in self?.root?.select(.bag) }.item
    }

    /// Adds items to the trailing side of the navigation bar, before the settings button.
    func addTrailingItems(_ items: [UIBarButtonItem]) {
        navigationItem.rightBarButtonItems = (navigationItem.rightBarButtonItems ?? []) + items
    }

    /// A back button for a screen whose back leaves the shop or does something of its own.
    func backItem(label: String, id: String, symbol: String = "chevron.backward", action: @escaping () -> Void) -> UIBarButtonItem {
        let item = UIBarButtonItem(image: UIImage(systemName: symbol), primaryAction: UIAction { _ in action() })
        item.accessibilityLabel = label
        item.accessibilityIdentifier = id
        return item
    }
}
