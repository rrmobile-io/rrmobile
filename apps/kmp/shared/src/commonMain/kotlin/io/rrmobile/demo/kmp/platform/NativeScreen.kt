package io.rrmobile.demo.kmp.platform

/**
 * A screen made with the target's own toolkit, in front of the Compose app (catalog row NAV-21):
 * a second activity on Android, a SwiftUI screen on iOS, a second window on desktop. Each
 * target's entry point sets [open]; where it is null the target has no such screen.
 */
object NativeScreen {
    /** Opens the screen. [onClosed] gets what the screen gave back when it closed, or null. */
    var open: ((onClosed: (String?) -> Unit) -> Unit)? = null
}
