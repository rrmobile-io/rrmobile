package io.rrmobile.kmp.compose

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.ExperimentalTestApi
import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.runComposeUiTest
import androidx.compose.ui.unit.dp
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.WebViewHandle
import io.rrmobile.kmp.WebViewOptions
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/** `RRWebView` with a made-up target (feature spec 014, rules 57 to 69). The desktop itself has no web view. */
@OptIn(ExperimentalTestApi::class, RRMobileInternalApi::class)
class WebViewWrapperTest {
    /** A target whose web view the test puts in place and takes away. */
    private class Finder : WebViewFinder {
        var webView: Any? = null
        val log = ArrayList<String>()
        val errors = ArrayList<String>()
        var laidOut = 0
        var failRecord = false
        private var changed: (() -> Unit)? = null

        override fun modifier(changed: () -> Unit): Modifier = Modifier

        override fun onLayout(changed: () -> Unit): () -> Unit {
            this.changed = changed
            return { this.changed = null }
        }

        /** The views of the screen were laid out. */
        fun layout() {
            laidOut++
            changed?.invoke()
        }

        val watched: Boolean get() = changed != null

        /** Another web view in the same place, of a screen that is under this one. */
        var under: Any? = null

        override fun find(
            current: Any?,
            taken: (Any) -> Boolean,
        ): Any? = listOfNotNull(under, webView).firstOrNull { !taken(it) }

        override fun record(
            webView: Any,
            options: WebViewOptions,
        ): WebViewHandle {
            if (failRecord) throw IllegalStateException("refused")
            val origins = options.allowedOrigins.joinToString(",")
            log += "record $webView $origins"
            return WebViewHandle { log += "stop $webView $origins" }
        }

        override fun report(error: Throwable) {
            errors += error.message ?: ""
        }
    }

    private val help = WebViewOptions(allowedOrigins = setOf("https://help.example.com"))

    @Test
    fun theWebViewThatIsThereIsHandedOverOnceAndTheAppIsToldItIsReady() =
        runComposeUiTest {
            val finder = Finder().apply { webView = "web-1" }
            var ready = 0
            var again by mutableStateOf(0)
            setContent {
                // Options made anew in each recomposition, as an app writes them, are the same options.
                RRWebView(finder, WebViewOptions(allowedOrigins = setOf("https://help.example.com")), Modifier, true, {
                    ready++
                }) { Box(Modifier.size((10 + again).dp)) }
            }
            waitForIdle()
            assertEquals(listOf("record web-1 https://help.example.com"), finder.log)
            assertEquals(1, ready)

            again = 1
            waitForIdle()
            finder.layout()
            mainClock.advanceTimeBy(3_000)
            assertEquals(listOf("record web-1 https://help.example.com"), finder.log)
            assertEquals(1, ready)
            assertEquals(emptyList(), finder.errors)
        }

    @Test
    fun aWebViewThatAnotherWrapperHasIsNotTakenWhileOneScreenLiesOverAnother() =
        runComposeUiTest {
            val row = Finder().apply { webView = "row" }
            val page = Finder().apply { under = "row" }
            var ready = 0
            var opened by mutableStateOf(false)
            setContent {
                RRWebView(row, help, Modifier, true, {}) {}
                if (opened) RRWebView(page, help, Modifier, true, { ready++ }) {}
            }
            waitForIdle()
            opened = true
            waitForIdle()
            mainClock.advanceTimeBy(300)
            // The page's own web view is not there yet, and the row's is the row's.
            assertEquals(emptyList(), page.log)
            assertEquals(0, ready)
            page.webView = "page"
            mainClock.advanceTimeBy(200)
            waitForIdle()
            assertEquals(listOf("record page https://help.example.com"), page.log)
            assertEquals(1, ready)
            opened = false
            waitForIdle()
            assertEquals(listOf("record row https://help.example.com"), row.log)
            // A web view whose wrapper is gone can be another's.
            row.webView = null
            row.layout()
            opened = true
            waitForIdle()
            assertEquals("record row https://help.example.com", page.log.last())
        }

    @Test
    fun aWebViewThatALibraryMakesLaterIsFoundWithinTwoSeconds() =
        runComposeUiTest {
            val finder = Finder()
            var ready = 0
            setContent { RRWebView(finder, help, Modifier, true, { ready++ }) {} }
            waitForIdle()
            mainClock.advanceTimeBy(700)
            assertEquals(0, ready)
            finder.webView = "web-1"
            mainClock.advanceTimeBy(200)
            waitForIdle()
            assertEquals(listOf("record web-1 https://help.example.com"), finder.log)
            assertEquals(1, ready)
            mainClock.advanceTimeBy(3_000)
            assertEquals(emptyList(), finder.errors)
        }

    @Test
    fun noWebViewWithinTwoSecondsIsReportedOnceAndTheAppNeedNotWait() =
        runComposeUiTest {
            val finder = Finder()
            var ready = 0
            setContent { RRWebView(finder, help, Modifier, true, { ready++ }) {} }
            waitForIdle()
            mainClock.advanceTimeBy(1_500)
            assertEquals(0, ready)
            assertEquals(emptyList(), finder.errors)
            mainClock.advanceTimeBy(800)
            waitForIdle()
            assertEquals(1, ready)
            assertEquals(1, finder.errors.size)
            assertTrue(finder.errors[0].contains("two seconds"))

            // One that shows up after that is still handed over, when the screen is laid out again.
            finder.webView = "late"
            finder.layout()
            assertEquals(listOf("record late https://help.example.com"), finder.log)
            assertEquals(1, ready)
            assertEquals(1, finder.errors.size)
        }

    @Test
    fun leavingStopsAndOtherOptionsStopAndStartAgain() =
        runComposeUiTest {
            val finder = Finder().apply { webView = "web-1" }
            var options by mutableStateOf(help)
            var shown by mutableStateOf(true)
            var ready = 0
            setContent {
                if (shown) RRWebView(finder, options, Modifier, true, { ready++ }) {}
            }
            waitForIdle()
            options = WebViewOptions(allowedOrigins = setOf("https://docs.example.com"))
            waitForIdle()
            assertEquals(
                listOf(
                    "record web-1 https://help.example.com",
                    "stop web-1 https://help.example.com",
                    "record web-1 https://docs.example.com",
                ),
                finder.log,
            )
            shown = false
            waitForIdle()
            assertEquals("stop web-1 https://docs.example.com", finder.log.last())
            assertTrue(!finder.watched)
            // Ready is said once each time the wrapper enters the composition.
            assertEquals(1, ready)
            shown = true
            waitForIdle()
            assertEquals(2, ready)
        }

    @Test
    fun aWebViewThatIsReplacedIsStoppedAndTheNewOneHandedOver() =
        runComposeUiTest {
            val finder = Finder().apply { webView = "web-1" }
            setContent { RRWebView(finder, help, Modifier, true, {}) {} }
            waitForIdle()
            finder.webView = "web-2"
            finder.layout()
            finder.webView = null
            finder.layout()
            assertEquals(
                listOf(
                    "record web-1 https://help.example.com",
                    "stop web-1 https://help.example.com",
                    "record web-2 https://help.example.com",
                    "stop web-2 https://help.example.com",
                ),
                finder.log,
            )
        }

    @Test
    fun notEnabledHandsNothingOverAndIsReadyAtOnce() =
        runComposeUiTest {
            val finder = Finder().apply { webView = "web-1" }
            var enabled by mutableStateOf(false)
            var ready = 0
            setContent { RRWebView(finder, help, Modifier, enabled, { ready++ }) {} }
            waitForIdle()
            mainClock.advanceTimeBy(3_000)
            assertEquals(emptyList(), finder.log)
            assertEquals(emptyList(), finder.errors)
            assertEquals(1, ready)

            enabled = true
            waitForIdle()
            assertEquals(listOf("record web-1 https://help.example.com"), finder.log)
            enabled = false
            waitForIdle()
            assertEquals("stop web-1 https://help.example.com", finder.log.last())
            assertEquals(1, ready)
        }

    @Test
    fun aHandOverThatFailsIsReportedAndTheAppIsStillTold() =
        runComposeUiTest {
            val finder =
                Finder().apply {
                    webView = "web-1"
                    failRecord = true
                }
            var ready = 0
            setContent { RRWebView(finder, help, Modifier, true, { ready++ }) {} }
            waitForIdle()
            assertEquals(listOf("refused"), finder.errors)
            assertEquals(1, ready)
        }

    @Test
    fun onTheDesktopItShowsItsContentAndIsReadyAtOnce() =
        runComposeUiTest {
            var ready = 0
            setContent {
                RRWebView(help, onReady = { ready++ }) { Box(Modifier.size(30.dp).testTag("inside")) }
            }
            waitForIdle()
            assertEquals(1, ready)
            onNodeWithTag("inside").assertExists()
        }

    @Test
    fun itIsAsLargeAsItsContentAndTakesAModifier() =
        runComposeUiTest {
            setContent {
                Column(Modifier.width(200.dp)) {
                    RRWebView(help, Modifier.testTag("plain")) { Box(Modifier.size(40.dp, 20.dp)) }
                    RRWebView(help, Modifier.fillMaxWidth().height(50.dp).testTag("sized")) {
                        Box(Modifier.fillMaxWidth().height(50.dp).testTag("filled"))
                    }
                }
            }
            val plain = onNodeWithTag("plain").getUnclippedBoundsInRoot()
            assertEquals(40.dp, plain.right - plain.left)
            assertEquals(20.dp, plain.bottom - plain.top)
            val filled = onNodeWithTag("filled").getUnclippedBoundsInRoot()
            assertEquals(200.dp, filled.right - filled.left)
            assertEquals(20.dp, filled.top)
        }
}
