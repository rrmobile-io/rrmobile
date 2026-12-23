import Shared
import SwiftUI

/// The iOS shell: a SwiftUI app whose root shows the shared Compose app (catalog row NAV-K01).
///
/// This is also the one place on iOS where the SDK's `record()` will be called. sdks/kmp does not
/// exist yet, so nothing is recorded. When it does, `init` starts the recording, the way an app
/// that ships the SDK would.
@main
struct RrmobileKmpApp: App {
    @State private var shell = Shell()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(shell)
                // A check opens one screen with a link, such as rrmobiledemo-kmp://catalog/TXT.
                .onOpenURL { url in shell.open(url) }
        }
    }
}

/// The root view: the Compose app, edge to edge, and the shell's own SwiftUI screens in front of it.
struct RootView: View {
    @Environment(Shell.self) private var shell

    var body: some View {
        @Bindable var shell = shell
        ComposeApp(link: shell.link)
            // A new link builds the Compose app again, so it opens on the screen the link names.
            .id(shell.linkCount)
            // Compose lays out under the bars and the keyboard itself.
            .ignoresSafeArea()
            .fullScreenCover(item: $shell.screen) { screen in
                switch screen {
                case .native:
                    NativeScreenView(onClose: { shell.closeNative("closed with its button") })
                case .composeCard:
                    ComposeCardScreen(onClose: { shell.screen = nil })
                case .bag:
                    BagScreen(onClose: { shell.screen = nil })
                }
            }
    }
}

/// The whole shared Compose app as one SwiftUI view.
struct ComposeApp: UIViewControllerRepresentable {
    let link: String?

    func makeUIViewController(context: Context) -> UIViewController {
        MainViewControllerKt.MainViewController(link: link)
    }

    func updateUIViewController(_ controller: UIViewController, context: Context) {}
}
