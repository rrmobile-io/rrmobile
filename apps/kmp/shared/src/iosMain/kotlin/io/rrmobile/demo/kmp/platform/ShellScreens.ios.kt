package io.rrmobile.demo.kmp.platform

actual fun openShellScreen(name: String): Boolean {
    val open = IosShell.openScreen ?: return false
    open(name)
    return true
}
