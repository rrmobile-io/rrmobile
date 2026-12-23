@file:OptIn(ExperimentalWasmJsInterop::class, RRMobileInternalApi::class)

package io.rrmobile.kmp

import io.rrmobile.kmp.internal.WebGuest
import io.rrmobile.kmp.internal.WebRecording
import io.rrmobile.kmp.internal.jsCall
import io.rrmobile.kmp.internal.jsIsFunction
import io.rrmobile.kmp.internal.jsSetEmit
import io.rrmobile.kmp.internal.record
import kotlin.js.ExperimentalWasmJsInterop
import kotlin.js.JsAny
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.channels.awaitClose
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.buffer
import kotlinx.coroutines.flow.callbackFlow

/**
 * The recorder on the web (specs/platforms/kmp.md, "Web", and feature spec 015).
 *
 * rrweb records the page and owns the recording. This SDK is its guest: it reads the Compose
 * canvas, which rrweb sees as one empty element, and adds what the canvas shows to rrweb's
 * recording, through a record plugin of rrweb's that the converter's npm package holds.
 */
public actual object RRMobile {
    /**
     * Starts rrweb for the page, with the plugin, and joins the canvas. [options] hold for the
     * canvas, and those that mean the same in rrweb are handed to it for the page; [web] are
     * rrweb's own options for the HTML. [emit] receives every event of the page, rrweb's and
     * the canvas's. The handle stops rrweb. Never throws.
     */
    public fun record(
        options: RecordOptions = RecordOptions(),
        web: WebOptions = WebOptions(),
        emit: (event: RRWebEvent, isCheckout: Boolean) -> Unit,
    ): StopHandle {
        if (WebRecording.guest != null) {
            report(options, IllegalStateException("A recording is active already. Nothing was started."))
            return StopHandle {}
        }
        try {
            val rrwebOptions = WebRecording.rrwebOptions(options, web)
            jsSetEmit(rrwebOptions, "emit") { event, isCheckout ->
                try {
                    emit(RRWebEvent(event), isCheckout)
                } catch (error: Throwable) {
                    report(options, error)
                }
            }
            // The guest first: it joins as soon as rrweb has taken its first full snapshot.
            val guest = WebGuest(options)
            WebRecording.guest = guest
            val stop = startRrweb(rrwebOptions)
            if (!jsIsFunction(stop)) {
                // rrweb answers nothing when it could not start, such as with no `emit`.
                leave(guest)
                report(options, IllegalStateException("rrweb did not start. Nothing is recorded."))
                return StopHandle {}
            }
            WebRecording.stopRrweb = stop
            return StopHandle {
                if (WebRecording.guest !== guest) return@StopHandle
                WebRecording.stopRrweb = null
                try {
                    jsCall(stop!!)
                } catch (error: Throwable) {
                    report(options, error)
                }
                leave(guest)
            }
        } catch (error: Throwable) {
            WebRecording.guest?.let { leave(it) }
            report(options, error)
            return StopHandle {}
        }
    }

    /**
     * The events as a cold flow: collecting it starts the recording, and cancelling the
     * collector stops it. No event is dropped because the collector is slow.
     */
    public fun recordAsFlow(options: RecordOptions = RecordOptions(), web: WebOptions = WebOptions()): Flow<RecordedRRWebEvent> = callbackFlow {
        if (WebRecording.guest != null) {
            close(IllegalStateException("A recording is active already."))
            return@callbackFlow
        }
        val stop = record(options, web) { event, isCheckout -> trySend(RecordedRRWebEvent(event, isCheckout)) }
        awaitClose { stop() }
    }.buffer(Channel.UNLIMITED)

    /**
     * Joins the canvas to a recording that the page started in JavaScript, with the converter's
     * `composePlugin()` among rrweb's `plugins`. [options] hold for the canvas; those that are
     * rrweb's, such as the checkouts, are not used. It may be called before rrweb starts: the
     * canvas joins when a running rrweb has the plugin, and again each time rrweb starts anew.
     * On a page whose rrweb has no plugin, nothing happens. The handle leaves the recording.
     */
    public fun attach(options: RecordOptions = RecordOptions()): StopHandle {
        if (WebRecording.guest != null) {
            report(options, IllegalStateException("The canvas is attached already. Nothing was changed."))
            return StopHandle {}
        }
        return try {
            val guest = WebGuest(options)
            WebRecording.guest = guest
            StopHandle { leave(guest) }
        } catch (error: Throwable) {
            report(options, error)
            StopHandle {}
        }
    }

    /**
     * rrweb's call of the same name, where [record] started rrweb. Where the page or rrweb's
     * browser client started it, this SDK cannot reach that rrweb: the call reports once.
     */
    public actual fun takeFullSnapshot(isCheckout: Boolean) {
        val guest = WebRecording.guest ?: return
        if (WebRecording.stopRrweb == null) {
            WebRecording.cannotSnapshot()
            return
        }
        try {
            record.takeFullSnapshot(isCheckout)
        } catch (error: Throwable) {
            guest.report(error)
        }
    }

    public actual fun setScreenName(name: String) {
        WebRecording.guest?.recording?.setScreenName(name)
    }

    public actual fun addCustomEvent(tag: String, payload: Any?) {
        WebRecording.guest?.recording?.addCustomEvent(tag, payload)
    }

    public actual fun addAnnotation(annotation: Annotation) {
        WebRecording.guest?.recording?.addAnnotation(annotation)
    }

    private fun leave(guest: WebGuest) {
        if (WebRecording.guest === guest) WebRecording.guest = null
        guest.leave()
    }

    private fun report(options: RecordOptions, error: Throwable) {
        try {
            options.errorHandler?.invoke(error)
        } catch (_: Throwable) {
        }
    }
}

private fun startRrweb(options: JsAny): JsAny? = callRecord(record, options)

private fun callRecord(callee: JsAny, options: JsAny): JsAny? = js("callee(options)")
