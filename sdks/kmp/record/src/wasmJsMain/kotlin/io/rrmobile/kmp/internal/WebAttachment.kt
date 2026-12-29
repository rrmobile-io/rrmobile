@file:OptIn(ExperimentalWasmJsInterop::class, RRMobileInternalApi::class)

package io.rrmobile.kmp.internal

import io.rrmobile.kmp.Annotation
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordOptions
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlin.js.ExperimentalWasmJsInterop
import kotlin.js.JsAny

// The Compose canvases of a page as guests in rrweb's recording of it (feature spec 015).
//
// rrweb records the page. This SDK reads each canvas into wireframes, as on the desktop, and
// hands each wireframe-format event to the converter's guest, which is JavaScript: it converts
// them and puts them into rrweb's stream through the plugin. Nothing here makes an rrweb event.

/**
 * How long a recording waits for a root composable before it says that there is none. A page
 * starts rrweb before Compose has loaded its fonts and drawn its first frame, which takes seconds.
 */
private const val ROOT_WAIT_MS = 10_000

/** The wireframe format's event types that are made here (specs/format/events.md). */
private const val META = 4
private const val PLUGIN = 6

/** How many events of the app's are kept while no rrweb runs that could take them. */
private const val MAX_KEPT = 1_000

/**
 * What `RRMobile.record`, `RRMobile.attach` and `RRMobileUpload.start` begin on the web: the
 * app's side of rrweb's recording, from the call until its handle is called.
 *
 * It holds what belongs to the recording and to no canvas: the app's calls, the screen's name and
 * the record plugins of Kotlin. Each root composable joins with the canvas it draws on, as a
 * [WebCanvas] of its own.
 */
@RRMobileInternalApi
public class WebAttachment internal constructor(
    private val given: RecordOptions,
) {
    // The checkouts are rrweb's, and a plugin belongs to the recording and to no canvas (feature spec 015, rule 35).
    private val canvasOptions =
        given.copy {
            plugins = emptyList()
            checkoutEveryNth = null
            checkoutEveryNms = null
        }
    private val canvases = ArrayList<WebCanvas>()
    private val releasedState = MutableStateFlow(0)
    private val pluginStops = ArrayList<() -> Unit>()

    /** The app's plugins, without the ones that took a name of the recorder's own, which are reported. */
    private val plugins = Plugins.allowed(given.plugins, ::report)

    /** What the app added while no rrweb ran, oldest first. */
    private val kept = ArrayList<JsAny?>()

    /** The converter's guest that stands for no canvas: it takes what names no node. */
    private var calls: ComposeGuest? = null
    private var left = false
    private var joined = false

    /** Grows each time rrweb starts or stops: a plugin's callback of an earlier run adds nothing. */
    private var run = 0
    private var screenName: String? = null
    private var rootTimer: JsAny? = null
    private var rootSeen = false
    private var rootWaitsForPage = false
    private var rootReported = false
    private var sharedCanvasReported = false
    private var keptReported = false

    init {
        if (plugins.any { it.eventProcessor != null }) {
            report(
                IllegalArgumentException(
                    "A Kotlin eventProcessor is not called on the web: " +
                        "rrweb makes the events there, and they are not copied into Kotlin. " +
                        "Give rrweb an eventProcessor in JavaScript, or read the events in emit.",
                ),
            )
        }
        val jsOptions = jsObject()
        jsSetFlagListener(jsOptions, "onJoined") { now -> guarded { joined(now) } }
        jsSetListener(jsOptions, "onError") { error -> report(IllegalStateException(jsMessage(error))) }
        calls = composeGuest(jsOptions)
        // An rrweb that runs already told so while the guest was being made.
        guarded { flush() }
    }

    /** Grows each time a canvas is free again, so that a root composable that waits for it can ask again. */
    public val released: StateFlow<Int> get() = releasedState

    /** Whether a running rrweb has the plugin, so that what is added can enter its recording. */
    internal val isJoined: Boolean get() = joined

    /**
     * Joins the canvas that a root composable draws on, or the first Compose canvas of the page
     * when [element] is null: a Compose release that does not say which one it is. One canvas is
     * one guest. Null when another root composable holds that canvas, or after the attachment left.
     */
    public fun canvas(element: JsAny?): WebCanvas? {
        if (left) return null
        if (canvases.any { if (element == null) it.element == null else jsSame(it.element, element) }) {
            if (!sharedCanvasReported) {
                sharedCanvasReported = true
                report(
                    IllegalStateException(
                        "Two RRMobileRoot composables draw on one canvas. The first one is recorded, and the other is not.",
                    ),
                )
            }
            return null
        }
        rootSeen = true
        val canvas = WebCanvas(this, element, canvasOptions)
        canvases.add(canvas)
        canvas.active(joined)
        return canvas
    }

    internal fun release(canvas: WebCanvas) {
        if (canvases.remove(canvas)) releasedState.value += 1
    }

    /** rrweb started with the plugin, or stopped. The canvases are read, and the plugins run, only while one runs. */
    private fun joined(now: Boolean) {
        if (left) return
        run += 1
        stopPlugins()
        joined = now
        if (now) {
            startPlugins()
            flush()
            // Each start of rrweb is told the screen's name: its own meta event has the page's address.
            screenName?.let { screen(it) }
            watchForRoot()
        } else {
            jsCancel(rootTimer)
            rootTimer = null
        }
        for (canvas in canvases.toList()) canvas.active(now)
    }

    /**
     * A plugin's `observer` runs while rrweb records (specs/api/plugins.md). What it reports is a
     * plugin event of rrweb's under the plugin's name.
     */
    private fun startPlugins() {
        val current = run
        for (plugin in plugins) {
            val observer = plugin.observer ?: continue
            try {
                val stop =
                    observer(
                        { payload ->
                            if (current == run && !left) guarded { add(PLUGIN, linkedMapOf("plugin" to plugin.name, "payload" to payload)) }
                        },
                        null,
                        plugin.options,
                    )
                pluginStops.add(stop)
            } catch (error: Throwable) {
                report(error)
            }
        }
    }

    private fun stopPlugins() {
        val stops = ArrayList(pluginStops)
        pluginStops.clear()
        for (stop in stops) {
            try {
                stop()
            } catch (error: Throwable) {
                report(error)
            }
        }
    }

    internal fun setScreenName(name: String) {
        if (left || name == screenName) return
        screenName = name
        if (joined) guarded { screen(name) }
    }

    internal fun addCustomEvent(
        tag: String,
        payload: Any?,
    ) {
        if (!left) guarded { add(Events.CUSTOM, Events.custom(tag, payload)) }
    }

    internal fun addAnnotation(annotation: Annotation) {
        if (left) return
        guarded { Events.annotation(annotation)?.let { add(Events.ANNOTATION, it) } }
    }

    /** The converter's guest turns a meta event with a name into rrweb's, and leaves out an empty name and a repeated one. */
    private fun screen(name: String) {
        calls?.push(event(META, linkedMapOf("href" to name)))
    }

    /** One event that names no node. While no rrweb runs it is kept, and added when one starts. */
    private fun add(
        type: Int,
        data: Map<String, Any?>,
    ) {
        val event = event(type, data)
        val guest = calls
        if (joined && guest != null) {
            guest.push(event)
            return
        }
        if (kept.size >= MAX_KEPT) {
            kept.removeAt(0)
            if (!keptReported) {
                keptReported = true
                report(
                    IllegalStateException(
                        "No rrweb with the plugin runs, and more than $MAX_KEPT events wait for one. The oldest are dropped.",
                    ),
                )
            }
        }
        kept.add(event)
    }

    private fun flush() {
        val guest = calls ?: return
        if (!joined || kept.isEmpty()) return
        val events = ArrayList(kept)
        kept.clear()
        for (event in events) guest.push(event)
    }

    /** The event in the shape the converter's guest takes. rrweb gives it its own time. */
    private fun event(
        type: Int,
        data: Map<String, Any?>,
    ): JsAny? = jsParse(Json.write(linkedMapOf("type" to type, "data" to data, "timestamp" to jsNow().toLong())))

    /**
     * A recording with no root composable says so once (specs/platforms/kmp.md, "How a screen is
     * read", rule 6). Compose draws nothing in a tab nobody sees, so the wait starts when the
     * page is seen.
     */
    private fun watchForRoot() {
        if (rootSeen || rootReported || rootTimer != null) return
        if (jsPageHidden()) {
            if (rootWaitsForPage) return
            rootWaitsForPage = true
            jsWhenSeen {
                rootWaitsForPage = false
                if (!left && joined) watchForRoot()
            }
            return
        }
        rootTimer =
            jsAfter(ROOT_WAIT_MS) {
                rootTimer = null
                val isAnswered = rootSeen || rootReported
                if (left || !joined || isAnswered) return@jsAfter
                rootReported = true
                report(IllegalStateException("rrmobile found no RRMobileRoot around the app's content: the recording holds no canvas."))
            }
    }

    internal fun leave() {
        if (left) return
        left = true
        run += 1
        jsCancel(rootTimer)
        rootTimer = null
        stopPlugins()
        for (canvas in canvases.toList()) canvas.leave()
        guarded { calls?.leave() }
        kept.clear()
    }

    internal fun report(error: Throwable) {
        try {
            given.errorHandler?.invoke(error)
        } catch (_: Throwable) {
        }
    }

    /** Nothing the SDK does may throw into the app, or into rrweb (principle 5). */
    private inline fun guarded(block: () -> Unit) {
        try {
            block()
        } catch (error: Throwable) {
            report(error)
        }
    }
}
