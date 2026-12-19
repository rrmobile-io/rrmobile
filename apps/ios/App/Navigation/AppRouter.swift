import SwiftUI

/// The two parts of the app. The home and the catalog share one navigation stack;
/// the shop is a flow of its own, with its own stacks.
enum AppArea: Hashable {
    case main
    case shop
}

/// A screen pushed onto the main stack, above the home screen.
enum AppRoute: Hashable {
    case catalog
    case section(String)
    /// A screen of its own that a catalog row opens, such as a search field in a navigation bar.
    case demo(String)
}

/// Where the app is. One object for the whole app, so any screen can open the settings
/// panel or move between the shop and the catalog.
@Observable
final class AppRouter {
    /// The one copy. The UIKit side hands control back to it (`UKRouter`).
    static let shared = AppRouter()

    var area: AppArea = .main
    var path: [AppRoute] = []
    var settingsShown = false
    /// The catalog row a section scrolls to when it opens, from "-startRoute catalog/INP/INP-09".
    var scrollTarget: String?
    /// The screen the shop opens on, from a "-startRoute shop/…" launch argument. Empty for the login.
    var shopStart: [String] = []
    /// The UIKit side's route from a "-startRoute uikit/…" launch argument, such as "catalog/TXT".
    /// The root view hands it to `UKRouter` when it first appears.
    var uikitStart: String?

    init() {
        // The website's demo starts on the shop, so its replay never shows home first.
        if DemoMode.shared.token != nil {
            open("shop")
        // "-startRoute catalog/TXT" on the command line opens the app on that screen,
        // so a check does not have to tap its way there.
        } else if let start = UserDefaults.standard.string(forKey: "startRoute") {
            open(start)
        }
    }

    func openShop() {
        shopStart = []
        area = .shop
    }

    func openHome() {
        area = .main
        path = []
    }

    /// Opens a screen by name: "home", "shop", "shop/details/7", "catalog", "catalog/TXT",
    /// "uikit/…" (the same routes on the UIKit side),
    /// "catalog/INP/INP-09" (the section, scrolled to that row), "catalog/INP/INP-12-always"
    /// (a row's own screen) or "settings".
    func open(_ route: String) {
        let parts = route.split(separator: "/").map(String.init)
        switch parts.first {
        case "uikit":
            // The UIKit side: "uikit", "uikit/shop/bag", "uikit/catalog/TXT".
            uikitStart = parts.dropFirst().joined(separator: "/")
        case "shop":
            shopStart = Array(parts.dropFirst())
            area = .shop
        case "catalog":
            area = .main
            if parts.count > 1, CatalogSections.all.contains(where: { $0.code == parts[1] && $0.built }) {
                path = [.catalog, .section(parts[1])]
                if parts.count > 2 {
                    if CatalogDemos.ids.contains(parts[2]) {
                        path.append(.demo(parts[2]))
                    } else {
                        scrollTarget = parts[2]
                    }
                }
            } else {
                path = [.catalog]
            }
        case "settings":
            openHome()
            settingsShown = true
        default:
            openHome()
        }
    }
}
