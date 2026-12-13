import SwiftUI

/// The root of the app: the main stack or the shop, with the settings panel above both.
struct RootView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        @Bindable var router = router
        ZStack {
            switch router.area {
            case .main:
                NavigationStack(path: $router.path) {
                    HomeScreen()
                        .navigationDestination(for: AppRoute.self) { route in
                            switch route {
                            case .catalog:
                                CatalogScreen()
                            case .section(let code):
                                CatalogSections.screen(for: code)
                            case .demo(let id):
                                CatalogDemos.screen(for: id)
                            }
                        }
                }
                .transition(.opacity)
            case .shop:
                ShopRoot(start: router.shopStart)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: router.area)
        .sheet(isPresented: $router.settingsShown) {
            SettingsSheet()
                .appEnvironment()
        }
        .appEnvironment()
    }
}

/// The button every screen has in its navigation bar: the settings and SDK panel is one tap away.
struct SettingsToolbarButton: ToolbarContent {
    @Environment(AppRouter.self) private var router

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                router.settingsShown = true
            } label: {
                Image(systemName: "slider.horizontal.3")
            }
            .accessibilityLabel("Settings and SDK panel")
            .accessibilityIdentifier("APP-settings")
        }
    }
}

extension View {
    /// Names the screen for the recorder when it appears. See `Recording`.
    func screenName(_ name: String) -> some View {
        onAppear { Recording.setScreenName(name) }
    }
}
