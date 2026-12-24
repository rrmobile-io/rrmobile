package io.rrmobile.demo.kmp

import androidx.compose.ui.ExperimentalComposeUiApi
import androidx.compose.ui.window.ComposeViewport
import io.rrmobile.demo.kmp.navigation.TestLink
import io.rrmobile.demo.kmp.sdk.DemoMode
import io.rrmobile.demo.kmp.sdk.Recording
import kotlin.js.ExperimentalWasmJsInterop
import kotlinx.browser.window
import org.w3c.dom.url.URLSearchParams

/**
 * The web entry point, and the one place on the web where the SDK is started: [WebRecorder].
 *
 * A check can name a screen after the `#` of the address, such as `#catalog/TXT`, and a way to
 * start the recording and a collector service after the `?`, such as `?way=record`.
 *
 * The website's demo opens the page with a token after the `#`, `#rrmobileDemo=<token>`, and the
 * app then opens the shop in demo mode (sdk/DemoMode.kt).
 */
@OptIn(ExperimentalComposeUiApi::class)
fun main() {
    val demo = DemoMode.tokenInFragment(window.location.hash)
    val link = if (demo != null) TestLink(openShop = true) else TestLink.parse(window.location.hash.removePrefix("#"))
    // The token is the key to the visitor's replay: it leaves the address before rrweb reads it.
    if (demo != null) clearFragment()
    val query = URLSearchParams(window.location.search.toJsString())
    val way = when (query.get("way")) {
        "record" -> WebRecorder.Way.Record
        "attach" -> WebRecorder.Way.Attach
        else -> WebRecorder.Way.Uploader
    }
    // Before the canvas is made: the SDK keeps what Compose puts beside it out of rrweb's recording from the start.
    Recording.recorder = WebRecorder(way, query.get("collector"))
    Recording.start()
    demo?.let(DemoMode::begin)
    ComposeViewport {
        RrmobileApp(openShop = link.openShop, openRoute = link.openRoute)
    }
}

/** Takes the fragment out of the page's address, without a new entry in the browser's history. */
@OptIn(ExperimentalWasmJsInterop::class)
private fun clearFragment(): Unit = js(
    "{ try { history.replaceState(history.state, '', location.pathname + location.search); } catch (error) {} }",
)
