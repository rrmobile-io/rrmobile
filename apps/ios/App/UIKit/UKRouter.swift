import UIKit

/// Where the UIKit side is, and the switch between the two sides of the app.
///
/// The SwiftUI side is the window's first root view controller, which SwiftUI made. Opening the
/// UIKit side puts a UIKit view controller in its place, so no SwiftUI is on the screen while the
/// UIKit side shows: the recorder sees an app built with UIKit only. Going back puts SwiftUI's
/// root view controller back, as it was.
final class UKRouter {
    static let shared = UKRouter()

    /// SwiftUI's root view controller, kept while the UIKit side shows.
    private var swiftUIRoot: UIViewController?
    private weak var window: UIWindow?

    /// The home and the catalog, on one navigation stack.
    private lazy var main = UKNavigationController(rootViewController: UKHomeController())

    /// The catalog row a section scrolls to when it opens, from "-startRoute uikit/catalog/INP/INP-09".
    var scrollTarget: String?

    /// True while the UIKit side shows.
    var isShown: Bool { swiftUIRoot != nil }

    /// Opens the UIKit side on a route: "home" (or nothing), "shop", "shop/details/7", "catalog",
    /// "catalog/TXT", "catalog/INP/INP-09" (the section, scrolled to that row),
    /// "catalog/INP/INP-12-always" (a row's own screen) or "settings".
    func show(_ route: String = "home") {
        guard let window = Self.keyWindow() else { return }
        self.window = window
        if swiftUIRoot == nil {
            swiftUIRoot = window.rootViewController
            UKEnvironment.shared.attach(to: window)
        }
        open(route)
    }

    /// Back to the SwiftUI side, on its home screen.
    func showSwiftUI() {
        guard let window, let swiftUIRoot else { return }
        AppRouter.shared.openHome()
        setRoot(swiftUIRoot, in: window)
        self.swiftUIRoot = nil
        UKEnvironment.shared.detach()
        main = UKNavigationController(rootViewController: UKHomeController())
    }

    /// Opens a screen of the UIKit side by name. See `show(_:)`.
    func open(_ route: String) {
        guard let window else { return }
        let parts = route.split(separator: "/").map(String.init)
        switch parts.first {
        case "shop":
            setRoot(UKShopController(start: Array(parts.dropFirst())), in: window)
        case "catalog":
            var stack: [UIViewController] = [main.viewControllers.first ?? UKHomeController(), UKCatalogController()]
            if parts.count > 1, UKCatalogSections.all.contains(where: { $0.code == parts[1] && $0.built }) {
                stack.append(UKCatalogSections.controller(for: parts[1]))
                if parts.count > 2 {
                    if UKCatalogDemos.ids.contains(parts[2]) {
                        stack.append(UKCatalogDemos.controller(for: parts[2]))
                    } else {
                        scrollTarget = parts[2]
                    }
                }
            }
            main.setViewControllers(stack, animated: false)
            setRoot(main, in: window)
        case "settings":
            openHome()
            presentSettings(from: main)
        default:
            openHome()
        }
    }

    /// The home screen of the UIKit side.
    func openHome() {
        guard let window else { return }
        main.popToRootViewController(animated: false)
        setRoot(main, in: window)
    }

    /// The UIKit shop, from its login.
    func openShop() {
        guard let window else { return }
        setRoot(UKShopController(start: []), in: window)
    }

    /// The settings and SDK panel, as a sheet over the screen that asks for it.
    func presentSettings(from presenter: UIViewController) {
        let sheet = UKNavigationController(rootViewController: UKSettingsController())
        sheet.modalPresentationStyle = .pageSheet
        (presenter.presentedViewController ?? presenter).present(sheet, animated: true)
    }

    private func setRoot(_ controller: UIViewController, in window: UIWindow) {
        guard window.rootViewController !== controller else { return }
        window.rootViewController?.dismiss(animated: false)
        UIView.transition(with: window, duration: 0.25, options: .transitionCrossDissolve) {
            UIView.performWithoutAnimation {
                window.rootViewController = controller
            }
        }
    }

    static func keyWindow() -> UIWindow? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let windows = scenes.flatMap(\.windows)
        return windows.first(where: \.isKeyWindow) ?? windows.first
    }
}

/// The navigation controller of the UIKit side. Its bars take the app's colors.
final class UKNavigationController: UINavigationController {
    override func viewDidLoad() {
        super.viewDidLoad()
        navigationBar.tintColor = UKTheme.primary
    }

    /// The screen on top decides which edges defer the system's gestures (GES-11).
    override var childForScreenEdgesDeferringSystemGestures: UIViewController? { topViewController }
}
