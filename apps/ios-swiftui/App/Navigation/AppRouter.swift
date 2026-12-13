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
}

/// Where the app is. One object for the whole app, so any screen can open the settings
/// panel or move between the shop and the catalog.
@Observable
final class AppRouter {
    var area: AppArea = .main
    var path: [AppRoute] = []
    var settingsShown = false
    /// The screen the shop opens on, from a "-startRoute shop/…" launch argument. Empty for the login.
    var shopStart: [String] = []

    init() {
        // "-startRoute catalog/TXT" on the command line opens the app on that screen,
        // so a check does not have to tap its way there.
        if let start = UserDefaults.standard.string(forKey: "startRoute") {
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

    /// Opens a screen by name: "home", "shop", "shop/details/7", "catalog", "catalog/TXT" or "settings".
    func open(_ route: String) {
        let parts = route.split(separator: "/").map(String.init)
        switch parts.first {
        case "shop":
            shopStart = Array(parts.dropFirst())
            area = .shop
        case "catalog":
            area = .main
            if parts.count > 1, CatalogSections.all.contains(where: { $0.code == parts[1] && $0.built }) {
                path = [.catalog, .section(parts[1])]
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
