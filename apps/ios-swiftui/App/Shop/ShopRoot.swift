import SwiftUI

/// The four tabs of the shop.
enum ShopTab: Hashable {
    case home, search, bag, profile
}

/// A screen of the shop pushed onto a navigation stack.
enum ShopRoute: Hashable {
    case signUp
    case forgotPassword
    /// All products when the category is nil.
    case listing(categoryId: String?)
    /// `from` names the photo the user tapped, such as "home-grid". The photo grows from there
    /// into the details screen, and each place a product appears needs its own name.
    case details(Int, from: String)
    case photoSearch
    case checkout
    /// `choosing` is true when the checkout asks for a pick-up store.
    case storeLocator(choosing: Bool)
}

/// Where the shop is: before or after the login, the tab, and each tab's stack.
@Observable
final class ShopNavigator {
    /// False while the login screens are shown.
    var entered = false
    var authPath: [ShopRoute] = []
    var tab: ShopTab = .home
    var homePath: [ShopRoute] = []
    var searchPath: [ShopRoute] = []
    var bagPath: [ShopRoute] = []
    var profilePath: [ShopRoute] = []
    /// Set by the home screen's search button: the search tab then opens its field.
    var searchExpand = false

    /// `start` is the rest of a "-startRoute shop/…" launch argument, such as ["details", "7"].
    init(start: [String] = []) {
        switch start.first {
        case "sign-up":
            authPath = [.signUp]
        case "forgot-password":
            authPath = [.forgotPassword]
        case "home":
            entered = true
        case "listing":
            entered = true
            homePath = [.listing(categoryId: start.count > 1 ? start[1] : nil)]
        case "details":
            entered = true
            homePath = [.details(start.count > 1 ? Int(start[1]) ?? 1 : 1, from: "home-grid")]
        case "search":
            entered = true
            tab = .search
        case "photo-search":
            entered = true
            tab = .search
            searchPath = [.photoSearch]
        case "bag":
            entered = true
            tab = .bag
        case "checkout":
            entered = true
            tab = .bag
            bagPath = [.checkout]
        case "profile":
            entered = true
            tab = .profile
        case "stores":
            entered = true
            tab = .profile
            profilePath = [.storeLocator(choosing: false)]
        default:
            break
        }
    }

    /// Leaves the login screens for the shop.
    func enter() {
        tab = .home
        homePath = []
        entered = true
        authPath = []
    }

    /// Back to the first screen of the home tab.
    func showHome() {
        homePath = []
        tab = .home
    }

    /// Shows a tab at its first screen.
    func show(_ tab: ShopTab) {
        switch tab {
        case .home: homePath = []
        case .search: searchPath = []
        case .bag: bagPath = []
        case .profile: profilePath = []
        }
        self.tab = tab
    }

    /// Back to the login screens, with every tab as it was at the start.
    func leave() {
        entered = false
        tab = .home
        homePath = []
        searchPath = []
        bagPath = []
        profilePath = []
    }
}

/// The shop: a flow of its own. It starts at the login screens; behind them is a `TabView`
/// with a navigation stack in each tab (catalog rows NAV-01 and NAV-06).
///
struct ShopRoot: View {
    @Environment(AppRouter.self) private var router
    @State private var shop: ShopState
    @State private var navigator: ShopNavigator

    init(start: [String] = []) {
        let navigator = ShopNavigator(start: start)
        let shop = ShopState()
        // Launch argument for checks: "-signedIn YES" starts past the login as the customer,
        // not as a guest. It only counts with a start route that skips the login.
        shop.signedIn = navigator.entered && UserDefaults.standard.bool(forKey: "signedIn")
        _shop = State(initialValue: shop)
        _navigator = State(initialValue: navigator)
    }

    var body: some View {
        @Bindable var navigator = navigator
        ZStack {
            if navigator.entered {
                TabView(selection: $navigator.tab) {
                    ShopStack(path: $navigator.homePath) {
                        ShopHomeScreen()
                    }
                    .tabItem { Label("Home", systemImage: "house") }
                    .tag(ShopTab.home)

                    ShopStack(path: $navigator.searchPath) {
                        SearchScreen()
                    }
                    .tabItem { Label("Search", systemImage: "magnifyingglass") }
                    .tag(ShopTab.search)

                    ShopStack(path: $navigator.bagPath) {
                        BagScreen()
                    }
                    .tabItem { Label("Bag", systemImage: "bag") }
                    .badge(shop.bagCount)
                    .tag(ShopTab.bag)

                    ShopStack(path: $navigator.profilePath) {
                        ProfileScreen()
                    }
                    .tabItem { Label("Profile", systemImage: "person") }
                    .tag(ShopTab.profile)
                }
                .transition(.opacity)
            } else {
                ShopStack(path: $navigator.authPath) {
                    LoginScreen(
                        onLoggedIn: { enter(signedIn: true) },
                        onContinueAsGuest: { enter(signedIn: false) },
                        onSignUp: { navigator.authPath.append(.signUp) },
                        onForgotPassword: { navigator.authPath.append(.forgotPassword) }
                    )
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: navigator.entered)
        .environment(shop)
        .environment(navigator)
    }

    private func enter(signedIn: Bool) {
        shop.signedIn = signedIn
        navigator.enter()
    }
}

/// One navigation stack of the shop, with every screen that can be pushed onto it.
private struct ShopStack<Root: View>: View {
    @Binding var path: [ShopRoute]
    @ViewBuilder var root: Root

    @Environment(ShopState.self) private var shop
    @Environment(ShopNavigator.self) private var navigator
    @Namespace private var zoom

    var body: some View {
        NavigationStack(path: $path) {
            root
                .navigationDestination(for: ShopRoute.self) { route in
                    switch route {
                    case .signUp:
                        SignUpScreen {
                            shop.signedIn = true
                            navigator.enter()
                        }
                    case .forgotPassword:
                        ForgotPasswordScreen {
                            path.removeAll()
                        }
                    case .listing(let categoryId):
                        ProductListingScreen(categoryId: categoryId)
                    case .details(let number, let from):
                        ProductDetailsScreen(product: ShopData.product(number))
                            .productPhotoDestination(number, from: from)
                    case .photoSearch:
                        PhotoSearchScreen()
                    case .checkout:
                        CheckoutScreen()
                    case .storeLocator(let choosing):
                        StoreLocatorScreen(choosing: choosing)
                    }
                }
        }
        .environment(\.shopZoomNamespace, zoom)
    }
}

// MARK: - The photo that grows into the details screen

nonisolated extension EnvironmentValues {
    /// The namespace that ties a product photo in a list to the details screen it opens.
    @Entry var shopZoomNamespace: Namespace.ID?
}

private struct ProductPhotoSource: ViewModifier {
    let id: String
    @Environment(\.shopZoomNamespace) private var namespace

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *), let namespace {
            content.matchedTransitionSource(id: id, in: namespace)
        } else {
            content
        }
    }
}

private struct ProductPhotoDestination: ViewModifier {
    let id: String
    @Environment(\.shopZoomNamespace) private var namespace

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *), let namespace {
            content.navigationTransition(.zoom(sourceID: id, in: namespace))
        } else {
            content
        }
    }
}

extension View {
    /// Marks a product photo as the place the details screen grows from (catalog row ANI-07).
    /// iOS 18 and newer; older systems push the screen the usual way.
    func productPhotoSource(_ number: Int, from: String) -> some View {
        modifier(ProductPhotoSource(id: "product-\(number)-photo-\(from)"))
    }

    /// Marks a details screen as the one that grows from the photo with the same number and place.
    func productPhotoDestination(_ number: Int, from: String) -> some View {
        modifier(ProductPhotoDestination(id: "product-\(number)-photo-\(from)"))
    }
}
