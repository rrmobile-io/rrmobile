package io.rrmobile.demo.kmp.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialExpressiveTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.expressiveLightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.movableContentOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import io.rrmobile.demo.kmp.platform.SystemBars
import io.rrmobile.demo.kmp.platform.dynamicColorScheme
import io.rrmobile.demo.kmp.settings.ThemeMode

/**
 * The app's theme. With [expressive], MaterialExpressiveTheme replaces MaterialTheme (catalog row
 * THM-01): it brings the expressive motion, and in the light theme without wallpaper colors its own
 * light color scheme, as it has no dark one. The type and shapes stay the app's.
 */
@Composable
fun AppTheme(
    themeMode: ThemeMode,
    dynamicColor: Boolean,
    expressive: Boolean,
    content: @Composable () -> Unit,
) {
    val dark = when (themeMode) {
        ThemeMode.System -> isSystemInDarkTheme()
        ThemeMode.Light -> false
        ThemeMode.Dark -> true
    }
    // Wallpaper colors exist on Android 12 and newer only; elsewhere this is null.
    val dynamic = if (dynamicColor) dynamicColorScheme(dark) else null
    val colors = when {
        dynamic != null -> dynamic
        dark -> DarkColors
        expressive -> expressiveLightColorScheme()
        else -> LightColors
    }

    SystemBars(dark)

    // The content is movable, so switching theme moves it from one call to the other with its
    // state, the navigation back stack included. Called at two places without this, it would
    // start again from nothing, back on the home screen.
    val currentContent by rememberUpdatedState(content)
    val movableContent = remember { movableContentOf { currentContent() } }
    if (expressive) {
        MaterialExpressiveTheme(
            colorScheme = colors,
            typography = AppTypography,
            shapes = AppShapes,
            content = movableContent,
        )
    } else {
        MaterialTheme(
            colorScheme = colors,
            typography = AppTypography,
            shapes = AppShapes,
            content = movableContent,
        )
    }
}
