package io.rrmobile.kmp.compose

import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.layout.MeasurePolicy
import io.rrmobile.kmp.WebViewHandle
import io.rrmobile.kmp.WebViewOptions
import kotlinx.coroutines.delay
import kotlin.time.Duration.Companion.milliseconds
import kotlin.time.TimeSource

/**
 * Records the pages of the web view that [content] shows, of any library, from common code:
 *
 * ```kotlin
 * RRWebView(WebViewOptions(allowedOrigins = setOf("https://help.example.com")), onReady = { state.load(helpUrl) }) {
 *     HelpWebView(state)
 * }
 * ```
 *
 * On Android and iOS it finds the first `WebView` or `WKWebView` among the native views that
 * Compose shows inside it and hands it to `RRMobile.recordWebView` with [options], with or
 * without a recording, so an app need not have the native view at hand. Only the first one is
 * handed over: an app with two web views puts a wrapper around each.
 *
 * [onReady] is called once each time the wrapper enters the composition: when the web view was
 * handed over. Load the first page there, so that it is recorded from its start. It is called
 * without waiting where there is nothing to wait for: on the desktop and the web, with
 * [enabled] false, and when no web view shows up within two seconds, which is also reported.
 *
 * The wrapper is one layout node that draws nothing and is as large as its content, as a `Box`
 * is; [modifier] is that node's. When it leaves the composition the recording of the web view's
 * pages stops, and when [options] change it stops and starts again. On the desktop and the web
 * it shows its content and does nothing else. (Feature spec 014, rules 57 to 69.)
 */
@Composable
public fun RRWebView(
    options: WebViewOptions,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    onReady: () -> Unit = {},
    content: @Composable () -> Unit,
) {
    RRWebView(rememberWebViewFinder(), options, modifier, enabled, onReady, content)
}

/** The wrapper with the way to find a web view given: the target's own, or a test's. */
@Composable
internal fun RRWebView(
    finder: WebViewFinder?,
    options: WebViewOptions,
    modifier: Modifier,
    enabled: Boolean,
    onReady: () -> Unit,
    content: @Composable () -> Unit,
) {
    val ready by rememberUpdatedState(onReady)
    if (finder == null) {
        // The desktop has no web view in Compose Multiplatform, and a frame on the web is rrweb's (rule 68).
        LaunchedEffect(Unit) { ready() }
        Layout(content, modifier, Hold)
        return
    }
    val watch = remember(finder) { WebViewWatch(finder) { ready() } }
    SideEffect { watch.update(if (enabled) options else null) }
    DisposableEffect(watch) {
        val unwatch = finder.onLayout { watch.look() }
        onDispose {
            unwatch()
            watch.leave()
        }
    }
    LaunchedEffect(watch, enabled) {
        if (!enabled) return@LaunchedEffect
        // A library may make its web view after its first layout: it is looked for until it is
        // there, for two seconds (rule 61).
        val started = TimeSource.Monotonic.markNow()
        var waited = 0
        while (!watch.found && waited < WAIT_MS) {
            watch.look()
            if (watch.found) break
            delay(LOOK_MS.milliseconds)
            waited = maxOf(waited + LOOK_MS, started.elapsedNow().inWholeMilliseconds.toInt())
        }
        if (!watch.found) watch.giveUp()
    }
    Layout(content, modifier.then(finder.modifier { watch.look() }), Hold)
}

private const val WAIT_MS = 2_000
private const val LOOK_MS = 100

/** As large as what it holds, which it measures with what it was given itself. */
private val Hold =
    MeasurePolicy { measurables, constraints ->
        val placeables = measurables.map { it.measure(constraints) }
        val width = placeables.maxOfOrNull { it.width } ?: constraints.minWidth
        val height = placeables.maxOfOrNull { it.height } ?: constraints.minHeight
        layout(width, height) {
            for (placeable in placeables) placeable.place(0, 0)
        }
    }

/** How a target finds the web view inside a wrapper and hands it over. */
internal interface WebViewFinder {
    /** A modifier for the wrapper's node: it tells the finder where the wrapper is, and calls [changed] when that changes. */
    fun modifier(changed: () -> Unit): Modifier

    /** Calls [changed] each time the views of the screen are laid out, where the target can tell. The answer ends it. */
    fun onLayout(changed: () -> Unit): () -> Unit

    /**
     * The first web view inside the wrapper, or `null`. [current] is the one that was handed
     * over, if any. A web view that is [taken] is another wrapper's.
     */
    fun find(
        current: Any?,
        taken: (Any) -> Boolean,
    ): Any?

    fun record(
        webView: Any,
        options: WebViewOptions,
    ): WebViewHandle

    fun report(error: Throwable)
}

/** The finder of this target, or `null` where Compose shows no web view the SDK could record. */
@Composable
internal expect fun rememberWebViewFinder(): WebViewFinder?

/**
 * What one wrapper has handed over. Everything runs on the thread that runs Compose.
 * (Feature spec 014, rules 58 to 63 and 66.)
 */
internal class WebViewWatch(
    private val finder: WebViewFinder,
    private val onReady: () -> Unit,
) {
    /** The options to record with. `null` while the wrapper is not enabled. */
    private var options: WebViewOptions? = null
    private var webView: Any? = null
    private var handle: WebViewHandle? = null

    /** False until the wrapper has said its options once: not enabled is then something to act on too. */
    private var told = false
    private var readySaid = false
    private var missingSaid = false
    private var left = false

    val found: Boolean get() = webView != null

    /** The wrapper's options now. Other options stop the recording and start it again (rule 62). */
    fun update(next: WebViewOptions?) {
        if (left || (told && same(options, next))) return
        told = true
        stop()
        options = next
        if (next == null) ready() else look()
    }

    /** Looks for the web view, and hands over one that is new. One that is gone is stopped. */
    fun look() {
        if (left) return
        val with = options ?: return
        val now =
            try {
                finder.find(webView, ::isTaken)
            } catch (_: Throwable) {
                // A release of Compose that keeps its native views another way: nothing is found.
                null
            }
        if (now == webView) return
        stop()
        if (now == null) return
        webView = now
        holding += this
        try {
            handle = finder.record(now, with)
        } catch (error: Throwable) {
            finder.report(error)
        }
        ready()
    }

    /** Two seconds passed with no web view: said once, and the app need not wait any longer (rule 61). */
    fun giveUp() {
        if (left || webView != null || options == null) return
        if (!missingSaid) {
            missingSaid = true
            finder.report(IllegalStateException("RRWebView found no web view inside it within two seconds. Its pages are not recorded."))
        }
        ready()
    }

    fun leave() {
        left = true
        stop()
    }

    private fun stop() {
        val had = handle
        handle = null
        webView = null
        holding -= this
        try {
            had?.stop()
        } catch (_: Throwable) {
        }
    }

    private fun ready() {
        if (readySaid) return
        readySaid = true
        try {
            onReady()
        } catch (error: Throwable) {
            finder.report(error)
        }
    }

    /** Two screens lie over each other while one opens: a web view stays with the wrapper that has it. */
    private fun isTaken(webView: Any): Boolean = holding.any { it !== this && it.webView === webView }

    private fun same(
        first: WebViewOptions?,
        second: WebViewOptions?,
    ): Boolean {
        if (first == null || second == null) return first == null && second == null
        return first.allowedOrigins == second.allowedOrigins && first.scriptUrl == second.scriptUrl &&
            first.scriptIntegrity == second.scriptIntegrity && first.keepDataUrls == second.keepDataUrls
    }

    private companion object {
        /** The wrappers that have a web view. One that leaves the composition is taken out. */
        val holding = ArrayList<WebViewWatch>()
    }
}
