package io.rrmobile.demo.kmp.sdk

import androidx.compose.runtime.Composable
import androidx.navigation.NavBackStackEntry
import androidx.navigation.NavController
import io.rrmobile.kmp.compose.RRScreenName
import io.rrmobile.kmp.navigation.RRScreenNames

// The SDK's two ways to name a screen, under the names the screens use. The app shows many
// screens in one window, so without a name every one of them would carry the same one.

/**
 * Names the screen from inside its content, with the SDK's `RRScreenName`: for the shop, whose
 * Navigation 3 has no controller the SDK could follow.
 */
@Composable
fun ScreenName(name: String) {
    RRScreenName(name)
    Recording.noteScreen(name)
}

/**
 * Names each destination of a Navigation Compose controller by its route, with the SDK's
 * `RRScreenNames`. [named] says which destinations get a name: one it refuses keeps the name the
 * screen has.
 */
@Composable
fun ScreenNames(navController: NavController, named: (route: String) -> Boolean = { true }) {
    RRScreenNames(navController) { entry: NavBackStackEntry ->
        entry.destination.route?.takeIf(named)?.also(Recording::noteScreen)
    }
}
