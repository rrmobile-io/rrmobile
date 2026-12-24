package io.rrmobile.demo.kmp.platform

import androidx.compose.material3.ColorScheme
import androidx.compose.runtime.Composable

actual val currentTarget: Target = Target.Desktop

actual fun systemDescription(): String = "${System.getProperty("os.name")} ${System.getProperty("os.version")}"

@Composable
actual fun dynamicColorScheme(dark: Boolean): ColorScheme? = null

actual val dynamicColorAvailable: Boolean = false

@Composable
actual fun SystemBars(dark: Boolean) {
}

actual fun logWarning(tag: String, message: String) {
    System.err.println("$tag: $message")
}
