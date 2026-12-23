@file:OptIn(ExperimentalWasmJsInterop::class, RRMobileInternalApi::class)

package io.rrmobile.kmp.internal

import io.rrmobile.kmp.Annotation
import io.rrmobile.kmp.InputSampling
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.SlimDOMOptions
import io.rrmobile.kmp.WebOptions
import kotlin.js.ExperimentalWasmJsInterop
import kotlin.js.JsAny
import kotlin.time.Duration.Companion.seconds
import kotlin.time.TimeMark
import kotlin.time.TimeSource

/**
 * The Compose canvas as a guest in rrweb's recording of the page (feature spec 015).
 *
 * rrweb records the page. This SDK reads the canvas into wireframes, as on the desktop, and
 * hands each wireframe-format event to the converter's guest, which is JavaScript: it converts
 * them and puts them into rrweb's stream through the plugin. Nothing here makes an rrweb event.
 */
/**
 * How long an ask for a full snapshot of the canvas covers the asks that follow it. A page that is
 * starting is busy, and the first reading can take most of a second.
 */
private val SNAPSHOT_WAIT = 2.seconds

/**
 * How long the recording waits for a root composable before it says that there is none. A page
 * starts rrweb before Compose has loaded its fonts and drawn its first frame, which takes seconds.
 */
private const val ROOT_WAIT_MS = 10_000L

/** The wireframe format's full snapshot event (specs/format/events.md). */
private const val FULL_SNAPSHOT = 2

internal class WebGuest(private val given: RecordOptions) {
    // The checkouts are rrweb's, and a Kotlin plugin is not handed to rrweb (feature spec 015, rules 35 and 36).
    private val options = given.copy(plugins = emptyList(), checkoutEveryNth = null, checkoutEveryNms = null)
    private val session = RecordingSession(options, { event, _ -> push(event) }, PlatformInfo("web", "", null, "", ""), ROOT_WAIT_MS)
    private var started = false
    private var left = false
    private var joined = false
    private var waiting = false

    /** Since when a full snapshot of the canvas is on its way, or null when none is. */
    private var awaited: TimeMark? = null
    private val guest: ComposeGuest

    init {
        if (given.plugins.isNotEmpty()) {
            report(IllegalArgumentException("A Kotlin plugin and a Kotlin eventProcessor are not used on the web: give rrweb its own plugins in JavaScript."))
        }
        val jsOptions = jsObject()
        jsSetAction(jsOptions, "requestSnapshot") { guarded { snapshot() } }
        jsSetFlagListener(jsOptions, "onJoined") { joined -> guarded { joined(joined) } }
        jsSetListener(jsOptions, "onError") { error -> report(IllegalStateException(jsMessage(error))) }
        guest = composeGuest(jsOptions)
    }

    val recording: RecordingSession get() = session

    /** rrweb started with the plugin, or stopped. The canvas is read only while one runs. */
    private fun joined(joined: Boolean) {
        if (left) return
        this.joined = joined
        if (joined) {
            if (!started) {
                // Compose draws nothing in a tab nobody sees. The session waits for the page to be
                // seen, so that it does not report a root composable that is only not drawn yet.
                if (jsPageHidden()) {
                    if (!waiting) {
                        waiting = true
                        jsWhenSeen { guarded { seen() } }
                    }
                    return
                }
                begin()
            }
            RecorderBridge.setHost(session)
        } else if (RecorderBridge.host.value === session) {
            RecorderBridge.setHost(null)
        }
    }

    private fun begin() {
        started = true
        // The first reading is a full snapshot by itself.
        awaited = TimeSource.Monotonic.markNow()
        session.start()
    }

    private fun seen() {
        waiting = false
        if (left || started) return
        begin()
        if (joined) RecorderBridge.setHost(session)
    }

    /** The whole canvas, from a new reading: after each full snapshot of rrweb's, which has nothing of the canvas. */
    private fun snapshot() {
        if (left || !started) return
        // rrweb's start asks more than once before the first reading is there, and one snapshot
        // answers them all. An ask that comes long after is the guest's retry, and is answered again.
        if (awaited?.let { it.elapsedNow() < SNAPSHOT_WAIT } == true) return
        awaited = TimeSource.Monotonic.markNow()
        RecorderBridge.requestReading()
        session.takeFullSnapshot(isCheckout = true)
    }

    private fun push(event: io.rrmobile.kmp.Event) {
        if (left) return
        if (event.type == FULL_SNAPSHOT) awaited = null
        guarded { guest.push(jsParse(event.toJson())) }
    }

    fun leave() {
        if (left) return
        left = true
        if (RecorderBridge.host.value === session) RecorderBridge.setHost(null)
        guarded { guest.leave() }
        if (started) session.stop()
    }

    fun report(error: Throwable) {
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
 * What the web target of the uploader needs of the recorder: rrweb's options, with the plugin,
 * for rrweb's browser client, which starts rrweb itself.
 */
@RRMobileInternalApi
public object WebRecording {
    internal var guest: WebGuest? = null

    /** How rrweb was started in this page, as far as Kotlin knows. */
    internal var stopRrweb: JsAny? = null
    private var snapshotReported = false

    /**
     * rrweb's record options for the page: the ones of [options] that mean the same in rrweb,
     * those of [web], and the plugin that adds the Compose canvas. No `emit`.
     */
    public fun rrwebOptions(options: RecordOptions, web: WebOptions): JsAny {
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
            SlimDOMOptions.All -> jsSetString(out, "slimDOMOptions", "all")
            SlimDOMOptions.Common -> jsSetBoolean(out, "slimDOMOptions", true)
            is SlimDOMOptions.Custom -> jsSet(out, "slimDOMOptions", flags(slim.options))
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
        guest?.report(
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
