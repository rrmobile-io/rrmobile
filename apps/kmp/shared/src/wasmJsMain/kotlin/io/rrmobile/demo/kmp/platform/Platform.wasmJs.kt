package io.rrmobile.demo.kmp.platform

import androidx.compose.material3.ColorScheme
import androidx.compose.runtime.Composable
import kotlinx.browser.window

actual val currentTarget: Target = Target.Web

actual fun systemDescription(): String = window.navigator.userAgent

@Composable
actual fun dynamicColorScheme(dark: Boolean): ColorScheme? = null

actual val dynamicColorAvailable: Boolean = false

@Composable
actual fun SystemBars(dark: Boolean) {
}

actual fun logWarning(tag: String, message: String) {
    println("$tag: $message")
}
