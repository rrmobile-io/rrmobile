import Shared
import SwiftUI

/// The shell's own SwiftUI screens, which the shared code asks for by name.
enum ShellScreen: String, Identifiable {
    /// Catalog row NAV-21: a native screen in front of Compose.
    case native
    /// Catalog row NAV-K02: a SwiftUI screen with a Compose card in it.
    case composeCard = "compose-card"
    /// Catalog row NAV-K03: the bag in SwiftUI, on shared code.
    case bag

    var id: String { rawValue }
}

/// What the shell and the shared Kotlin code say to each other. Kotlin cannot make a SwiftUI view
/// or present one, so it asks through the hooks this class sets.
@MainActor
@Observable
final class Shell {
    var screen: ShellScreen?
    var link: String?
    var linkCount = 0

    private var nativeClosed: ((String?) -> Void)?

    init() {
        // A check can also name the screen when it starts the app, with the launch argument
        // `-rrmobileOpen catalog/TXT`. The system reads such an argument as a user default.
        link = UserDefaults.standard.string(forKey: "rrmobileOpen")
        // NAV-21: the shared code asks for a screen of the platform's own toolkit.
        Shared.NativeScreen.shared.open = { [weak self] onClosed in
            self?.nativeClosed = { how in _ = onClosed(how) }
            self?.screen = .native
        }
        // NAV-K02 and NAV-K03: the shell's screens, by name.
        IosShell.shared.openScreen = { [weak self] name in
            self?.screen = ShellScreen(rawValue: name)
        }
        // PLC-K01: a SwiftUI view for Compose to place inside its own layout.
        IosShell.shared.swiftUiCard = {
            UIHostingController(rootView: SwiftUICard())
        }
    }

    func closeNative(_ how: String) {
        screen = nil
        nativeClosed?(how)
        nativeClosed = nil
    }

    /// Opens the screen a link names: rrmobiledemo-kmp://shop, …//catalog or …//catalog/TXT.
    func open(_ url: URL) {
        guard url.scheme == "rrmobiledemo-kmp" else { return }
        link = (url.host ?? "") + url.path
        linkCount += 1
    }
}
