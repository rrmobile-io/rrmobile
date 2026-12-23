package io.rrmobile.demo.kmp.platform

import platform.UIKit.UIViewController

/**
 * What the iOS shell, written in Swift, hands to the shared code. Kotlin cannot make a SwiftUI
 * view, so the shell gives a factory for each one the catalog shows, and opens its own screens
 * when the shared code asks.
 */
object IosShell {
    /** Makes the SwiftUI view of catalog row PLC-K01, wrapped in a hosting controller. */
    var swiftUiCard: (() -> UIViewController)? = null

    /** Shows one of the shell's SwiftUI screens, by a name of [ShellScreens]. */
    var openScreen: ((String) -> Unit)? = null
}
