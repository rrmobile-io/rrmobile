package io.rrmobile.demo.kmp

import androidx.compose.ui.ExperimentalComposeUiApi
import androidx.compose.ui.window.ComposeViewport
import io.rrmobile.demo.kmp.navigation.TestLink
import kotlinx.browser.window

/**
 * The web entry point, and the one place on the web where the SDK's `record()` will be called.
 * sdks/kmp does not exist yet, so nothing is recorded.
 *
 * A check can name a screen after the `#` of the address, such as `#catalog/TXT`.
 */
@OptIn(ExperimentalComposeUiApi::class)
fun main() {
    val link = TestLink.parse(window.location.hash.removePrefix("#"))
    // Recording.recorder = WebRecorder(); Recording.start()
    ComposeViewport {
        RrmobileApp(openShop = link.openShop, openRoute = link.openRoute)
    }
}
