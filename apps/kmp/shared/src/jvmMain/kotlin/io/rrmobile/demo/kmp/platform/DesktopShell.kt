package io.rrmobile.demo.kmp.platform

/**
 * What the desktop application hands to the shared code. Desktop's own windows need the
 * application's scope, which only the entry point has, so catalog row NAV-K04 asks for them
 * through these. The entry point sets each one; while one is null its button is turned off.
 */
object DesktopShell {
    /** Opens a second Window beside the app's own. */
    var openSecondWindow: (() -> Unit)? = null

    /** Opens a DialogWindow in front of the app's window. */
    var openDialogWindow: (() -> Unit)? = null
}
