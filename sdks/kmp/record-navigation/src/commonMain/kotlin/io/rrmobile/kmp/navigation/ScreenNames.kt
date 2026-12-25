package io.rrmobile.kmp.navigation

import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.rememberUpdatedState
import androidx.navigation.NavBackStackEntry
import androidx.navigation.NavController
import io.rrmobile.kmp.RRMobile
import io.rrmobile.kmp.StopHandle

/**
 * Names each screen of Navigation Compose by its destination, in place of a call of
 * `RRMobile.setScreenName` on every navigation. Put it beside the `NavHost`:
 *
 * ```kotlin
 * val navController = rememberNavController()
 * RRScreenNames(navController)
 * NavHost(navController, startDestination = "home") { … }
 * ```
 *
 * While it is in the composition, each destination the controller goes to names the screen. The
 * name is the destination's route as the app declared it, such as `product/{id}`, or the pattern
 * Navigation makes for a route that is a class: the names of a route's arguments, never their
 * values. A destination with no route keeps the current name.
 *
 * [name] gives another name for an entry, or `null` to keep the current one, which is how a
 * dialog or a sheet that is a destination stays unnamed. A name built from an entry's arguments
 * puts those values in the recording. (Feature spec 013, rules 51 to 56.)
 */
@Composable
public fun RRScreenNames(
    navController: NavController,
    name: (NavBackStackEntry) -> String? = ::routeOf,
) {
    val current by rememberUpdatedState(name)
    DisposableEffect(navController) {
        val stop = navController.recordScreenNames { current(it) }
        onDispose { stop() }
    }
}

/**
 * The same outside a composition. The first name is set at once, from the controller's current
 * destination, if it has one. Calling the handle ends it. Call both on the main thread, as
 * Navigation asks for its listeners.
 */
public fun NavController.recordScreenNames(name: (NavBackStackEntry) -> String? = ::routeOf): StopHandle {
    val listener =
        NavController.OnDestinationChangedListener { controller, _, _ ->
            // The entry and not the destination alone, so that `name` can tell a dialog from a screen.
            val entry = controller.currentBackStackEntry ?: return@OnDestinationChangedListener
            val chosen =
                try {
                    name(entry)
                } catch (_: Throwable) {
                    // A `name` that fails keeps the current name, and never breaks a navigation.
                    null
                }
            if (chosen != null) ScreenNames.set(chosen)
        }
    return try {
        addOnDestinationChangedListener(listener)
        StopHandle {
            try {
                removeOnDestinationChangedListener(listener)
            } catch (_: Throwable) {
            }
        }
    } catch (_: Throwable) {
        StopHandle {}
    }
}

/** The default name: the destination's route as declared. A nested graph's destination has its own. */
private fun routeOf(entry: NavBackStackEntry): String? = entry.destination.route

internal object ScreenNames {
    /** Where a name goes. A test puts its own here. */
    var sink: (String) -> Unit = { RRMobile.setScreenName(it) }

    fun set(name: String) {
        try {
            sink(name)
        } catch (_: Throwable) {
        }
    }
}
