package io.rrmobile.kmp

import android.app.Application
import android.webkit.WebView
import io.rrmobile.kmp.internal.Native
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.channels.awaitClose
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.buffer
import kotlinx.coroutines.flow.callbackFlow
import kotlinx.coroutines.withContext
import io.rrmobile.android.RRMobile as NativeRRMobile

/**
 * The recorder on Android. The Android SDK records there: every call here is a call of the
 * Android SDK's, and this SDK reads and emits nothing itself (feature spec 014, rules 1 to 6).
 * A recording that a call here starts says `platform: kmp` and `os: android` (rules 40 and 46).
 */
@OptIn(RRMobileInternalApi::class)
public actual object RRMobile {
    /**
     * Starts a recording with the Android SDK and returns the handle that stops it. Call it on
     * the main thread, as the Android SDK's `record`: in the `Application`.
     */
    public fun record(
        application: Application,
        options: RecordOptions = RecordOptions(),
        emit: (event: Event, isCheckout: Boolean) -> Unit,
    ): StopHandle {
        val handle =
            Native.starting(options) {
                NativeRRMobile.record(application, Native.options(options)) { event, isCheckout ->
                    emit(Native.event(event), isCheckout)
                }
            }
        return StopHandle { handle() }
    }

    /**
     * The events as a cold flow: collecting it starts the recording, and cancelling the
     * collector stops it. No event is dropped because the collector is slow. It fails when a
     * recording is already active, as the Android SDK's flow does.
     */
    public fun recordAsFlow(
        application: Application,
        options: RecordOptions = RecordOptions(),
    ): Flow<RecordedEvent> =
        callbackFlow {
            // The Android SDK's own flow starts its recording where this SDK cannot say who starts
            // it, so the flow is made here, over the Android SDK's `record`.
            var refused: Throwable? = null
            var starting = true
            val errors: (Throwable) -> Unit = { error ->
                // `record` reports a recording that is already active, and starts nothing. The flow fails with it.
                val isRefusal = error is IllegalStateException && error.message == ALREADY_ACTIVE
                if (starting && refused == null && isRefusal) {
                    refused = error
                } else {
                    options.errorHandler?.invoke(error)
                }
            }
            val handle =
                withContext(Dispatchers.Main.immediate) {
                    Native
                        .starting(options) {
                            NativeRRMobile.record(application, Native.options(options, errors)) { event, isCheckout ->
                                trySend(RecordedEvent(Native.event(event), isCheckout))
                            }
                        }.also { starting = false }
                }
            refused?.let { close(it) }
            awaitClose { handle() }
        }.buffer(Channel.UNLIMITED)

    /** What the Android SDK's `record` reports when a recording is already active. */
    private const val ALREADY_ACTIVE = "A recording is already active"

    /**
     * Records the pages of a web view. Call it before the web view loads the page to record
     * (specs/platforms/kmp.md, "Web views").
     */
    public fun recordWebView(
        webView: WebView,
        options: WebViewOptions,
    ): WebViewHandle {
        val handle = NativeRRMobile.recordWebView(webView, Native.webView(options))
        return WebViewHandle { handle.stop() }
    }

    // The calls of shared code. They reach the recording of the Android SDK, also one that the
    // app started with the Android SDK itself (feature spec 014, rule 6).

    public actual fun takeFullSnapshot(isCheckout: Boolean) {
        NativeRRMobile.takeFullSnapshot(isCheckout)
    }

    public actual fun setScreenName(name: String) {
        NativeRRMobile.setScreenName(name)
    }

    public actual fun addCustomEvent(
        tag: String,
        payload: Any?,
    ) {
        NativeRRMobile.addCustomEvent(tag, payload)
    }

    public actual fun addAnnotation(annotation: Annotation) {
        NativeRRMobile.addAnnotation(Native.annotation(annotation))
    }
}
