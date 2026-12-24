package io.rrmobile.demo.kmp

import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import io.rrmobile.demo.kmp.navigation.AppNavHost
import io.rrmobile.demo.kmp.settings.AppEnvironment
import io.rrmobile.demo.kmp.settings.AppSettingsHolder
import io.rrmobile.demo.kmp.settings.LocalAppSettings
import io.rrmobile.demo.kmp.ui.components.DemoNotice
import io.rrmobile.demo.kmp.ui.theme.AppTheme
import io.rrmobile.kmp.compose.RRMobileRoot

/** The whole app: settings, theme, then navigation. [openRoute] opens one screen at once, for checks. */
@Composable
fun RrmobileApp(openShop: Boolean = false, openRoute: String? = null) {
    AppFrame {
        // The SDK's root: it shows nothing, and is how the SDK finds the screen on iOS, the
        // desktop and the web.
        RRMobileRoot {
            AppNavHost(openShop = openShop, openRoute = openRoute)
            // The website's demo: stops the recording when its time is up, and says so.
            DemoNotice()
        }
    }
}

/**
 * What every window of the app renders under: the settings, the direction and font scale they
 * choose, and the theme. The native screen of catalog row NAV-21 uses it too.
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
