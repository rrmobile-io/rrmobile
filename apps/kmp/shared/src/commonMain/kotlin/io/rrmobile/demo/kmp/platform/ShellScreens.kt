package io.rrmobile.demo.kmp.platform

/**
 * Asks the app's shell, the part written with the target's own toolkit, to show one of its
 * screens. Only the iOS shell has such screens: SwiftUI screens that hold Compose or use the
 * shared code (catalog rows NAV-K02 and NAV-K03). Returns false where the target has none.
 */
expect fun openShellScreen(name: String): Boolean

/** The names [openShellScreen] takes. */
object ShellScreens {
    /** A SwiftUI screen with a small Compose view between its own views (NAV-K02). */
    const val ComposeCard = "compose-card"

    /** The shop's bag, drawn in SwiftUI from the shared shop data (NAV-K03). */
    const val Bag = "bag"
}
