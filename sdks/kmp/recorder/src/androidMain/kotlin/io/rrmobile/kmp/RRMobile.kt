package io.rrmobile.kmp

import android.app.Application
import android.webkit.WebView
import io.rrmobile.kmp.internal.Native
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map
import io.rrmobile.android.RRMobile as NativeRRMobile

/**
 * The recorder on Android. The Android SDK records there: every call here is a call of the
 * Android SDK's, and this SDK reads and emits nothing itself (feature spec 014, rules 1 to 6).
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
        val handle = NativeRRMobile.record(application, Native.options(options)) { event, isCheckout ->
            emit(Native.event(event), isCheckout)
        }
        return StopHandle { handle() }
    }

    /**
     * The events as a cold flow: collecting it starts the recording, and cancelling the
     * collector stops it. No event is dropped because the collector is slow.
     */
    public fun recordAsFlow(application: Application, options: RecordOptions = RecordOptions()): Flow<RecordedEvent> =
        NativeRRMobile.recordAsFlow(application, Native.options(options)).map { RecordedEvent(Native.event(it.event), it.isCheckout) }

    /**
     * Records the pages of a web view. Call it before the web view loads the page to record
     * (specs/platforms/kmp.md, "Web views").
     */
    public fun recordWebView(webView: WebView, options: WebViewOptions): WebViewHandle {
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

    public actual fun addCustomEvent(tag: String, payload: Any?) {
        NativeRRMobile.addCustomEvent(tag, payload)
    }

    public actual fun addAnnotation(annotation: Annotation) {
        NativeRRMobile.addAnnotation(Native.annotation(annotation))
    }
}
