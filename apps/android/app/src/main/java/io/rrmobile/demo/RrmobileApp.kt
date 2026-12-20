package io.rrmobile.demo

import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import io.rrmobile.demo.navigation.AppNavHost
import io.rrmobile.demo.sdk.DemoMode
import io.rrmobile.demo.settings.AppEnvironment
import io.rrmobile.demo.settings.AppSettingsHolder
import io.rrmobile.demo.settings.LocalAppSettings
import io.rrmobile.demo.ui.theme.AppTheme

/** The whole app: settings, theme, then navigation. [openShop] opens the shop at once, for the website's demo. */
@Composable
fun RrmobileApp(openShop: Boolean = false, openRoute: String? = null) {
    AppFrame {
        AppNavHost(openShop = openShop, openRoute = openRoute)
        DemoTimeUpDialog()
    }
}

/** Says that the website's demo is over and where its replay is ([DemoMode]). */
@Composable
private fun DemoTimeUpDialog() {
    if (!DemoMode.timeUp) return
    AlertDialog(
        onDismissRequest = DemoMode::dismiss,
        confirmButton = { TextButton(onClick = DemoMode::dismiss) { Text("OK") } },
        text = { Text("Time's up. Your replay is on www.rrmobile.io.") },
    )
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
