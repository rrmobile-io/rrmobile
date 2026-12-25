@file:OptIn(ExperimentalWasmJsInterop::class, RRMobileInternalApi::class)

package io.rrmobile.kmp.internal

import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordOptions
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlin.js.ExperimentalWasmJsInterop
import kotlin.js.JsAny
import kotlin.time.Duration.Companion.seconds
import kotlin.time.TimeMark
import kotlin.time.TimeSource

/** How long an ask for a full snapshot of a canvas covers the asks that follow it. */
private val SNAPSHOT_WAIT = 2.seconds

/** The wireframe format's event type of a full snapshot (specs/format/events.md). */
private const val FULL_SNAPSHOT = 2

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
