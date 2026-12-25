@file:OptIn(ExperimentalWasmJsInterop::class, RRMobileInternalApi::class)

package io.rrmobile.kmp.internal

import io.rrmobile.kmp.Annotation
import io.rrmobile.kmp.InputSampling
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RRWebEvent
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.SlimDOMOptions
import io.rrmobile.kmp.WebOptions
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlin.js.ExperimentalWasmJsInterop
import kotlin.js.JsAny
import kotlin.time.Duration.Companion.seconds
import kotlin.time.TimeMark
import kotlin.time.TimeSource

// The Compose canvases of a page as guests in rrweb's recording of it (feature spec 015).
//
// rrweb records the page. This SDK reads each canvas into wireframes, as on the desktop, and
// hands each wireframe-format event to the converter's guest, which is JavaScript: it converts
// them and puts them into rrweb's stream through the plugin. Nothing here makes an rrweb event.

/** How long an ask for a full snapshot of a canvas covers the asks that follow it. */
private val SNAPSHOT_WAIT = 2.seconds

/**
 * How long a recording waits for a root composable before it says that there is none. A page
 * starts rrweb before Compose has loaded its fonts and drawn its first frame, which takes seconds.
 */
private const val ROOT_WAIT_MS = 10_000

/** The wireframe format's event types that are made here (specs/format/events.md). */
private const val FULL_SNAPSHOT = 2
private const val META = 4
private const val PLUGIN = 6

/** How many events of the app's are kept while no rrweb runs that could take them. */
private const val MAX_KEPT = 1_000

/** The name of the rrweb plugin that calls `WebOptions.eventProcessor`. A name of the recorder's own. */
private const val PROCESSOR_PLUGIN = "rrmobile/kotlin-event-processor@1"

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
    private val canvasOptions = given.copy(plugins = emptyList(), checkoutEveryNth = null, checkoutEveryNms = null)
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
                if (left || !joined || rootSeen || rootReported) return@jsAfter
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

/**
 * One Compose canvas in rrweb's recording: what the reader of its root composable reads is
 * compared, made into wireframe-format events and handed to a guest of the converter's that
 * stands for this canvas alone, with node IDs of its own.
 */
@RRMobileInternalApi
public class WebCanvas internal constructor(
    private val owner: WebAttachment,
    /** The canvas element, or null where Compose does not say which one a composable draws on. */
    internal val element: JsAny?,
    options: RecordOptions,
) {
    // The session never waits for a root composable: a canvas joins because one is on it.
    private val session = RecordingSession(options, { event, _ -> push(event) }, PlatformInfo("web", "", null, "", ""), Long.MAX_VALUE)
    private val hostState = MutableStateFlow<ReaderHost?>(null)
    private var guest: ComposeGuest? = null
    private var started = false
    private var left = false

    /** Whether the first reading of the canvas was handed over. It is a full snapshot by itself. */
    private var shown = false

    /** Since when a full snapshot of the canvas is on its way, or null when none is. */
    private var awaited: TimeMark? = null

    init {
        val jsOptions = jsObject()
        jsSetAction(jsOptions, "requestSnapshot") { guarded { snapshot() } }
        jsSetListener(jsOptions, "onError") { error -> owner.report(IllegalStateException(jsMessage(error))) }
        // The guest covers Compose's own HTML beside this canvas as soon as it is made (feature spec 015, rule 53).
        element?.let { jsSetAnswer(jsOptions, "canvas", it) }
        guest = composeGuest(jsOptions)
    }

    /** The recording that takes this canvas's readings, or null while no rrweb runs that could show them. */
    public val host: StateFlow<ReaderHost?> get() = hostState

    /** rrweb started with the plugin, or stopped. */
    internal fun active(now: Boolean) {
        if (left) return
        if (!now) {
            hostState.value = null
            return
        }
        if (!started) {
            started = true
            session.start()
        }
        hostState.value = session
    }

    /** The whole canvas, from a new reading: after each full snapshot of rrweb's, which has nothing of the canvas. */
    private fun snapshot() {
        if (left || !started) return
        if (!shown) {
            // The first reading answers every ask before it. In a tab nobody sees Compose draws
            // nothing, and the guest asks again and again: the canvas is only read once more.
            RecorderBridge.requestReading()
            return
        }
        // rrweb asks more than once before a snapshot is there, and one snapshot answers them
        // all. An ask that comes long after is the guest's retry, and is answered again.
        if (awaited?.let { it.elapsedNow() < SNAPSHOT_WAIT } == true) return
        awaited = TimeSource.Monotonic.markNow()
        RecorderBridge.requestReading()
        session.takeFullSnapshot(isCheckout = true)
    }

    private fun push(event: io.rrmobile.kmp.Event) {
        if (left) return
        if (event.type == FULL_SNAPSHOT) {
            shown = true
            awaited = null
        }
        guarded { guest?.push(jsParse(event.toJson())) }
    }

    /** The root composable left the screen, or the recording was left: the canvas is the empty element again. */
    public fun leave() {
        if (left) return
        left = true
        hostState.value = null
        guarded { guest?.leave() }
        if (started) session.stop()
        owner.release(this)
    }

    private inline fun guarded(block: () -> Unit) {
        try {
            block()
        } catch (error: Throwable) {
            owner.report(error)
        }
    }
}

/**
 * What the web target of the uploader needs of the recorder: rrweb's options, with the plugin,
 * for rrweb's browser client, which starts rrweb itself.
 */
@RRMobileInternalApi
public object WebRecording {
    private val attachmentState = MutableStateFlow<WebAttachment?>(null)

    /** What the app attached with, for the root composables, or null while it is not attached. */
    public val attachment: StateFlow<WebAttachment?> get() = attachmentState

    /** Whether `record`, `attach` or `start` was called and its handle was not. */
    public val isAttached: Boolean get() = attachmentState.value != null

    /** How rrweb was started in this page, as far as Kotlin knows. */
    internal var stopRrweb: JsAny? = null
    private var snapshotReported = false

    /** `record`, `attach` and `start` begin here. Compose's own HTML is blocked from this call on (feature spec 015, rule 56). */
    internal fun attach(options: RecordOptions): WebAttachment = WebAttachment(options).also { attachmentState.value = it }

    internal fun detach(attachment: WebAttachment) {
        if (attachmentState.value === attachment) attachmentState.value = null
        attachment.leave()
    }

    /**
     * rrweb's record options for the page: the ones of [options] that mean the same in rrweb,
     * those of [web], and the plugin that adds the Compose canvas. No `emit`.
     */
    public fun rrwebOptions(
        options: RecordOptions,
        web: WebOptions,
    ): JsAny {
        val out = jsObject()
        options.checkoutEveryNth?.let { jsSetNumber(out, "checkoutEveryNth", it.toDouble()) }
        options.checkoutEveryNms?.let { jsSetNumber(out, "checkoutEveryNms", it.toDouble()) }
        jsSetBoolean(out, "maskAllInputs", options.maskAllInputs)

        val inputs = LinkedHashMap<String, Boolean>()
        for ((kind, masked) in options.maskInputOptions) inputs[kind.key] = masked
        web.maskInputOptions?.let { inputs.putAll(it) }
        if (inputs.isNotEmpty()) jsSet(out, "maskInputOptions", flags(inputs))

        val sampling = jsObject()
        val move = options.sampling.touchMove
        if (move == null) jsSetBoolean(sampling, "mousemove", false) else jsSetNumber(sampling, "mousemove", move.toDouble())
        jsSetNumber(sampling, "mousemoveCallback", options.sampling.touchMoveCallback.toDouble())
        if (!options.sampling.touchInteraction) {
            jsSetBoolean(sampling, "mouseInteraction", false)
        } else if (options.sampling.touchInteractions.isNotEmpty()) {
            // rrweb names each kind as this SDK's enum does.
            jsSet(sampling, "mouseInteraction", flags(options.sampling.touchInteractions.mapKeys { it.key.name }))
        }
        jsSetNumber(sampling, "scroll", options.sampling.scroll.toDouble())
        jsSetString(sampling, "input", if (options.sampling.input == InputSampling.Last) "last" else "all")
        web.sampling?.media?.let { jsSetNumber(sampling, "media", it.toDouble()) }
        jsSet(out, "sampling", sampling)

        options.errorHandler?.let { handler ->
            jsSetListener(out, "errorHandler") { error ->
                try {
                    handler(IllegalStateException(jsMessage(error)))
                } catch (_: Throwable) {
                }
            }
        }

        web.blockClass?.let { jsSetString(out, "blockClass", it) }
        web.blockSelector?.let { jsSetString(out, "blockSelector", it) }
        web.ignoreClass?.let { jsSetString(out, "ignoreClass", it) }
        web.ignoreSelector?.let { jsSetString(out, "ignoreSelector", it) }
        web.maskTextClass?.let { jsSetString(out, "maskTextClass", it) }
        web.maskTextSelector?.let { jsSetString(out, "maskTextSelector", it) }
        when (val slim = web.slimDOMOptions) {
            null -> {}

            SlimDOMOptions.All -> {
                jsSetString(out, "slimDOMOptions", "all")
            }

            SlimDOMOptions.Common -> {
                jsSetBoolean(out, "slimDOMOptions", true)
            }

            is SlimDOMOptions.Custom -> {
                jsSet(out, "slimDOMOptions", flags(slim.options))
            }
        }
        web.ignoreCSSAttributes?.let { names ->
            val list = jsArray()
            for (name in names) jsPush(list, name.toJsString())
            jsSet(out, "ignoreCSSAttributes", jsSetOf(list))
        }
        web.inlineStylesheet?.let { jsSetBoolean(out, "inlineStylesheet", it) }
        web.recordDOM?.let { jsSetBoolean(out, "recordDOM", it) }
        web.recordCrossOriginIframes?.let { jsSetBoolean(out, "recordCrossOriginIframes", it) }
        web.recordAfter?.let { jsSetString(out, "recordAfter", it.key) }
        web.userTriggeredOnInput?.let { jsSetBoolean(out, "userTriggeredOnInput", it) }
        web.collectFonts?.let { jsSetBoolean(out, "collectFonts", it) }

        // The plugin puts rrweb's class for a blocked element on Compose's own HTML beside the canvas.
        val pluginOptions = jsObject()
        web.blockClass?.let { jsSetString(pluginOptions, "blockClass", it) }
        val plugins = jsArray()
        jsPush(plugins, composePlugin(pluginOptions))
        // The app's own processor comes last, so it sees each event as it will be recorded: the
        // plugin above has by then turned a canvas's plugin event into the event it carries
        // (feature spec 015, rules 67 and 68).
        web.eventProcessor?.let { processor ->
            val own = jsObject()
            jsSetString(own, "name", PROCESSOR_PLUGIN)
            jsSetProcessor(own, "eventProcessor") { event ->
                try {
                    processor(RRWebEvent(event)).raw
                } catch (error: Throwable) {
                    // A failed processor is skipped for that event (specs/api/plugins.md).
                    try {
                        options.errorHandler?.invoke(error)
                    } catch (_: Throwable) {
                    }
                    event
                }
            }
            jsPush(plugins, own)
        }
        jsSet(out, "plugins", plugins)
        return out
    }

    /** A map, a list, a string, a number or a boolean as JavaScript's own value. */
    public fun toJs(value: Any?): JsAny? = jsParse(Json.write(value))

    /** rrweb's data for an annotation, or null for one that is ignored. */
    public fun annotation(annotation: Annotation): JsAny? = Events.annotation(annotation)?.let { toJs(it) }

    /** A full snapshot cannot be asked of an rrweb this SDK did not start with `RRMobile.record`. */
    internal fun cannotSnapshot() {
        if (snapshotReported) return
        snapshotReported = true
        attachmentState.value?.report(
            IllegalStateException(
                "RRMobile.takeFullSnapshot reaches rrweb only where RRMobile.record started it. Where the page or rrweb's browser client started rrweb, call rrweb's own takeFullSnapshot.",
            ),
        )
    }

    private fun flags(values: Map<String, Boolean>): JsAny {
        val out = jsObject()
        for ((key, value) in values) jsSetBoolean(out, key, value)
        return out
    }
}

private fun jsSetOf(list: JsAny): JsAny = js("new Set(list)")
