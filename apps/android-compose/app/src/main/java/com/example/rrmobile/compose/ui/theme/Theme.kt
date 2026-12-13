package com.example.rrmobile.compose.ui.theme

import android.graphics.Color
import android.os.Build
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.LocalActivity
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialExpressiveTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.dynamicDarkColorScheme
import androidx.compose.material3.dynamicLightColorScheme
import androidx.compose.material3.expressiveLightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.movableContentOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.ui.platform.LocalContext
import com.example.rrmobile.compose.settings.ThemeMode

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
    val context = LocalContext.current
    val colors = when {
        dynamicColor && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S ->
            if (dark) dynamicDarkColorScheme(context) else dynamicLightColorScheme(context)
        dark -> DarkColors
        expressive -> expressiveLightColorScheme()
        else -> LightColors
    }

    // The system bars follow the app's theme setting, not the phone's, so their icons stay
    // readable when the app is dark and the phone is light, or the other way round.
    val activity = LocalActivity.current as? ComponentActivity
    DisposableEffect(activity, dark) {
        activity?.enableEdgeToEdge(
            statusBarStyle = SystemBarStyle.auto(Color.TRANSPARENT, Color.TRANSPARENT) { dark },
            navigationBarStyle = SystemBarStyle.auto(LightNavigationScrim, DarkNavigationScrim) { dark },
        )
        onDispose {}
    }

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

// The scrims enableEdgeToEdge uses by default behind three-button navigation.
private val LightNavigationScrim = Color.argb(0xe6, 0xFF, 0xFF, 0xFF)
private val DarkNavigationScrim = Color.argb(0x80, 0x1b, 0x1b, 0x1b)
