import RRMobileUploader
import Shared
import SwiftUI

/// The iOS shell: a SwiftUI app whose root shows the shared Compose app (catalog row NAV-K01).
///
/// This is also the one place on iOS where the recording starts. The iOS SDK records and sends: the
/// app adds it as the rrmobile Swift package, and the Kotlin Multiplatform SDK in the shared code
/// starts it. With the launch argument `-rrmobileWay swift` the shell starts the iOS SDK in Swift
/// instead, as an app that shares only logic does, and the shared code reaches that recording.
@main
struct RrmobileKmpApp: App {
    @State private var shell = Shell()

    init() {
        if UserDefaults.standard.string(forKey: "rrmobileWay") == "swift" {
            IosRecorderKt.startRecording {
                MainActor.assumeIsolated {
                    RRMobileUploader.start(UploaderOptions(
                        serverUrl: IosRecorderKt.recordingServerUrl(),
                        // Made up. The collector service stores which key a recording used and does not check it.
                        publicApiKey: "public_key_kmp_ios_swift",
                        meta: ["app": "kmp-ios-swift"]
                    ))
                }
            }
        } else {
            IosRecorderKt.startRecording(startInSwift: nil)
        }
    }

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
