package io.rrmobile.kmp.compose

import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import io.rrmobile.kmp.RRMobile

/**
 * Names the screen from inside its own content, with any navigation library:
 *
 * ```kotlin
 * @Composable
 * fun CheckoutScreen() {
 *     RRScreenName("Checkout")
 *     // the screen's content
 * }
 * ```
 *
 * When it enters the composition, and each time [name] changes, the screen has that name, as
 * with a call of `RRMobile.setScreenName(name)`. When it leaves, nothing happens: a screen that
 * is composed again when the one over it closes names itself again, and one that stayed composed
 * under a dialog or a sheet keeps the last name set. It draws nothing, adds no node to the
 * layout and needs no `RRMobileRoot` around it. (Feature spec 013, rules 47 to 50.)
 */
@Composable
public fun RRScreenName(name: String) {
    DisposableEffect(name) {
        ScreenNames.set(name)
        onDispose { }
    }
}

internal object ScreenNames {
    /** Where a name goes. A test puts its own here. */
    var sink: (String) -> Unit = { RRMobile.setScreenName(it) }

    fun set(name: String) {
        try {
            sink(name)
        } catch (_: Throwable) {
            // Naming a screen never breaks the app.
        }
    }
}
