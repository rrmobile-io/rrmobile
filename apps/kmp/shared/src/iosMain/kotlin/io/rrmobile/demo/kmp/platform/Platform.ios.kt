package io.rrmobile.demo.kmp.platform

import androidx.compose.material3.ColorScheme
import androidx.compose.runtime.Composable
import platform.Foundation.NSLog
import platform.UIKit.UIDevice

actual val currentTarget: Target = Target.Ios

actual fun systemDescription(): String = "${UIDevice.currentDevice.systemName} ${UIDevice.currentDevice.systemVersion}"

@Composable
actual fun dynamicColorScheme(dark: Boolean): ColorScheme? = null

actual val dynamicColorAvailable: Boolean = false

@Composable
actual fun SystemBars(dark: Boolean) {
}

actual fun logWarning(tag: String, message: String) {
    NSLog("%@", "$tag: $message")
}
