import SwiftUI

@main
struct RRMobileApp: App {
    @State private var settings = AppSettings.shared
    @State private var router = AppRouter.shared

    init() {
        Recording.startAtLaunch()
        // The website's live demo starts the app with a token.
        DemoMode.shared.begin()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(settings)
                .environment(router)
        }
    }
}
