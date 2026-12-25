package io.rrmobile.kmp.coil

import coil3.Uri
import coil3.compose.AsyncImagePainter
import coil3.request.ImageRequest
import io.rrmobile.kmp.compose.ImageAddressSource
import io.rrmobile.kmp.compose.ImageAddressSources

/**
 * Reads the address of an image that Coil 3 shows, so that an app need not put
 * `Modifier.rrImageUrl` on each (feature spec 013, rules 57 to 65). Call it once, before or
 * after a recording starts:
 *
 * ```kotlin
 * RRMobileCoil.install()
 * ```
 *
 * It reads `AsyncImage`, `SubcomposeAsyncImage`, and a painter of `rememberAsyncImagePainter`
 * that an `Image` or `Modifier.paint` shows, on iOS, the desktop and the web, where this SDK
 * reads the screen. On Android the Android SDK reads Compose, so the call does nothing there
 * and `Modifier.rrImageUrl` gives the address.
 *
 * Only an `http` or `https` address is recorded: an image of a file, a resource, bytes or a
 * model class of the app's is read as without the module. `Modifier.rrImageUrl` wins where an
 * image has both, and `transformImageUrlFn` sees every address before it is recorded.
 */
public object RRMobileCoil {
    /** Turns the reading on. A second call does nothing. Nothing starts without it. */
    public fun install() {
        ImageAddressSources.add(CoilAddresses)
    }
}

/**
 * Coil's image modifiers say what they hold for tools, as every modifier of Compose may: the one
 * of `AsyncImage` its `request`, the one of `SubcomposeAsyncImage` its `painter`, and Compose's
 * own `paint` the painter it draws. The request and its `data` are read through declarations
 * Coil publishes: no reflection, no private field, and Coil is no friend module (rule 59).
 */
internal object CoilAddresses : ImageAddressSource {
    /** Coil names both of its modifiers `content`. `paint` is Compose's, with a painter of Coil's. */
    override val modifierNames: Set<String> = setOf("content", "paint")

    override fun addressOf(
        modifierName: String,
        values: Map<String, Any?>,
    ): String? {
        val request =
            values["request"] as? ImageRequest
                ?: (values["painter"] as? AsyncImagePainter)?.input?.value?.request
                ?: return null
        return when (val data = request.data) {
            is String -> data

            // Coil's own address type. Any other model has no address the SDK may record (rule 60).
            is Uri -> data.toString()

            else -> null
        }
    }
}
