package io.rrmobile.demo.kmp

import androidx.compose.ui.ExperimentalComposeUiApi
import androidx.compose.ui.window.ComposeViewport
import io.rrmobile.demo.kmp.navigation.TestLink
import io.rrmobile.demo.kmp.sdk.Recording
import kotlinx.browser.window
import org.w3c.dom.url.URLSearchParams

/**
 * The web entry point, and the one place on the web where the SDK is started: [WebRecorder].
 *
 * A check can name a screen after the `#` of the address, such as `#catalog/TXT`, and a way to
 * start the recording and a collector service after the `?`, such as `?way=record`.
 */
@OptIn(ExperimentalComposeUiApi::class)
fun main() {
    val link = TestLink.parse(window.location.hash.removePrefix("#"))
    val query = URLSearchParams(window.location.search.toJsString())
    val way = when (query.get("way")) {
        "record" -> WebRecorder.Way.Record
        "attach" -> WebRecorder.Way.Attach
        else -> WebRecorder.Way.Uploader
    }
    // Before the canvas is made: the SDK keeps what Compose puts beside it out of rrweb's recording from the start.
    Recording.recorder = WebRecorder(way, query.get("collector"))
    Recording.start()
    ComposeViewport {
        RrmobileApp(openShop = link.openShop, openRoute = link.openRoute)
    }
}
