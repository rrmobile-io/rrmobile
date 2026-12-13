package io.rrmobile.demo

import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import io.rrmobile.demo.navigation.AppNavHost
import io.rrmobile.demo.settings.AppEnvironment
import io.rrmobile.demo.settings.AppSettingsHolder
import io.rrmobile.demo.settings.LocalAppSettings
import io.rrmobile.demo.ui.theme.AppTheme

/** The whole app: settings, theme, then navigation. */
@Composable
fun RrmobileApp() {
    AppFrame {
        AppNavHost()
    }
}

/**
 * What every activity of the app renders under: the settings, the direction and font scale they
 * choose, and the theme. The second activity of catalog row NAV-21 uses it too.
 */
@Composable
fun AppFrame(content: @Composable () -> Unit) {
    val settingsState = AppSettingsHolder.state
    val settings = settingsState.settings

    CompositionLocalProvider(LocalAppSettings provides settingsState) {
        AppEnvironment(settings = settings) {
            AppTheme(
                themeMode = settings.themeMode,
                dynamicColor = settings.dynamicColor,
                expressive = settings.expressiveTheme,
                content = content,
            )
        }
    }
}
