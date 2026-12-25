@file:OptIn(ExperimentalWasmJsInterop::class, RRMobileInternalApi::class)

package io.rrmobile.kmp

import io.rrmobile.kmp.internal.WebAttachment
import io.rrmobile.kmp.internal.WebRecording
import io.rrmobile.kmp.internal.jsCall
import io.rrmobile.kmp.internal.jsIsFunction
import io.rrmobile.kmp.internal.jsSetEmit
import io.rrmobile.kmp.internal.record
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.channels.awaitClose
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.buffer
import kotlinx.coroutines.flow.callbackFlow
import kotlin.js.ExperimentalWasmJsInterop
import kotlin.js.JsAny

/**
 * The recorder on the web (specs/platforms/kmp.md, "Web", and feature spec 015).
 *
 * rrweb records the page and owns the recording. This SDK is its guest: it reads each Compose
 * canvas, which rrweb sees as one empty element, and adds what the canvas shows to rrweb's
 * recording, through a record plugin of rrweb's that the converter's npm package holds. Each
 * canvas of the page with an `RRMobileRoot` on it joins by itself.
 *
 * A plugin of [RecordOptions.plugins] has its `observer` run while rrweb records, in each of the
 * three ways to start, and what it reports is a plugin event of rrweb's under the plugin's name.
 * Its `eventProcessor` is not called: the events are rrweb's own objects.
 */
public actual object RRMobile {
    /**
     * Starts rrweb for the page, with the plugin, and joins each canvas. [options] hold for the
     * canvases, and those that mean the same in rrweb are handed to it for the page; [web] are
     * rrweb's own options for the HTML. [emit] receives every event of the page, rrweb's and
     * the canvas's. The handle stops rrweb. Never throws.
     */
    public fun record(
        options: RecordOptions = RecordOptions(),
        web: WebOptions = WebOptions(),
        emit: (event: RRWebEvent, isCheckout: Boolean) -> Unit,
    ): StopHandle {
        if (WebRecording.attachment.value != null) {
            report(options, IllegalStateException("A recording is active already. Nothing was started."))
            return StopHandle {}
        }
        var attachment: WebAttachment? = null
        try {
            val rrwebOptions = WebRecording.rrwebOptions(options, web)
            jsSetEmit(rrwebOptions, "emit") { event, isCheckout ->
                try {
                    emit(RRWebEvent(event), isCheckout)
                } catch (error: Throwable) {
                    report(options, error)
                }
            }
            // The app's side first: a canvas joins as soon as rrweb has taken its first full snapshot.
            val attached = WebRecording.attach(options)
            attachment = attached
            val stop = startRrweb(rrwebOptions)
            if (!jsIsFunction(stop)) {
                // rrweb answers nothing when it could not start, such as with no `emit`.
                WebRecording.detach(attached)
                report(options, IllegalStateException("rrweb did not start. Nothing is recorded."))
                return StopHandle {}
            }
            WebRecording.stopRrweb = stop
            return StopHandle {
                if (WebRecording.attachment.value !== attached) return@StopHandle
                WebRecording.stopRrweb = null
                try {
                    jsCall(stop!!)
                } catch (error: Throwable) {
                    report(options, error)
                }
                WebRecording.detach(attached)
            }
        } catch (error: Throwable) {
            attachment?.let { WebRecording.detach(it) }
            report(options, error)
            return StopHandle {}
        }
    }

    /**
     * The events as a cold flow: collecting it starts the recording, and cancelling the
     * collector stops it. No event is dropped because the collector is slow.
     */
    public fun recordAsFlow(
        options: RecordOptions = RecordOptions(),
        web: WebOptions = WebOptions(),
    ): Flow<RecordedRRWebEvent> =
        callbackFlow {
            if (WebRecording.attachment.value != null) {
                close(IllegalStateException("A recording is active already."))
                return@callbackFlow
            }
            val stop = record(options, web) { event, isCheckout -> trySend(RecordedRRWebEvent(event, isCheckout)) }
            awaitClose { stop() }
        }.buffer(Channel.UNLIMITED)

    /**
     * Joins each canvas to a recording that the page started in JavaScript, with the converter's
     * `composePlugin()` among rrweb's `plugins`. [options] hold for the canvases; those that are
     * rrweb's, such as the checkouts, are not used. It may be called before rrweb starts: a
     * canvas joins when a running rrweb has the plugin, and again each time rrweb starts anew.
     * On a page whose rrweb has no plugin, nothing happens. The handle leaves the recording.
     */
    public fun attach(options: RecordOptions = RecordOptions()): StopHandle {
        if (WebRecording.attachment.value != null) {
            report(options, IllegalStateException("The canvas is attached already. Nothing was changed."))
            return StopHandle {}
        }
        return try {
            val attached = WebRecording.attach(options)
            StopHandle { WebRecording.detach(attached) }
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
        val attached = WebRecording.attachment.value ?: return
        if (WebRecording.stopRrweb == null) {
            WebRecording.cannotSnapshot()
            return
        }
        try {
            record.takeFullSnapshot(isCheckout)
        } catch (error: Throwable) {
            attached.report(error)
        }
    }

    public actual fun setScreenName(name: String) {
        WebRecording.attachment.value?.setScreenName(name)
    }

    public actual fun addCustomEvent(
        tag: String,
        payload: Any?,
    ) {
        WebRecording.attachment.value?.addCustomEvent(tag, payload)
    }

    public actual fun addAnnotation(annotation: Annotation) {
        WebRecording.attachment.value?.addAnnotation(annotation)
    }

    private fun report(
        options: RecordOptions,
        error: Throwable,
    ) {
        try {
            options.errorHandler?.invoke(error)
        } catch (_: Throwable) {
        }
    }
}

private fun startRrweb(options: JsAny): JsAny? = callRecord(record, options)

private fun callRecord(
    callee: JsAny,
    options: JsAny,
): JsAny? = js("callee(options)")
