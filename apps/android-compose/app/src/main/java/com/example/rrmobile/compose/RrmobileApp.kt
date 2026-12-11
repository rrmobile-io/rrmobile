package com.example.rrmobile.compose

import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.remember
import com.example.rrmobile.compose.navigation.AppNavHost
import com.example.rrmobile.compose.settings.AppEnvironment
import com.example.rrmobile.compose.settings.AppSettingsState
import com.example.rrmobile.compose.settings.LocalAppSettings
import com.example.rrmobile.compose.ui.theme.AppTheme

/** The whole app: settings, theme, then navigation. */
@Composable
fun RrmobileApp() {
    val settingsState = remember { AppSettingsState() }
    val settings = settingsState.settings

    CompositionLocalProvider(LocalAppSettings provides settingsState) {
        AppEnvironment(settings = settings) {
            AppTheme(themeMode = settings.themeMode, dynamicColor = settings.dynamicColor) {
                AppNavHost()
            }
        }
    }
}
