package com.example.rrmobile.compose.settings

import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.LayoutDirection

enum class ThemeMode(val label: String) {
    System("System"),
    Light("Light"),
    Dark("Dark"),
}

/**
 * Conditions that change how every screen renders (catalog rows THM-01 to THM-04).
 * Kept in memory only, so each new process starts from the same state.
 *
 * @param expressiveTheme MaterialExpressiveTheme in place of MaterialTheme (THM-01)
 */
data class AppSettings(
    val themeMode: ThemeMode = ThemeMode.System,
    val expressiveTheme: Boolean = false,
    val dynamicColor: Boolean = false,
    val rightToLeft: Boolean = false,
    val fontScale: Float = 1f,
)

@Stable
class AppSettingsState(initial: AppSettings = AppSettings()) {
    var settings by mutableStateOf(initial)
}

/**
 * The one settings state of the process. Both activities read it, so the second activity
 * (catalog row NAV-21) follows the same theme and direction, and a rotation keeps the settings.
 */
object AppSettingsHolder {
    val state = AppSettingsState()
}

val LocalAppSettings = staticCompositionLocalOf<AppSettingsState> {
    error("AppSettingsState was not provided")
}

/** Applies the layout direction and font scale chosen in the settings sheet. */
@Composable
fun AppEnvironment(settings: AppSettings, content: @Composable () -> Unit) {
    val baseDensity = LocalDensity.current
    val density = remember(baseDensity, settings.fontScale) {
        Density(
            density = baseDensity.density,
            fontScale = baseDensity.fontScale * settings.fontScale,
        )
    }
    val direction = if (settings.rightToLeft) LayoutDirection.Rtl else LocalLayoutDirection.current

    CompositionLocalProvider(
        LocalDensity provides density,
        LocalLayoutDirection provides direction,
        content = content,
    )
}
