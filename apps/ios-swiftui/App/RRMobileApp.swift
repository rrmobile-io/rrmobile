import SwiftUI

@main
struct RRMobileApp: App {
    @State private var settings = AppSettings()
    @State private var router = AppRouter()

    init() {
        Recording.startAtLaunch()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(settings)
                .environment(router)
        }
    }
}
