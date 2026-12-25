package io.rrmobile.android

import android.app.Application
import android.os.Looper
import android.webkit.WebView
import io.rrmobile.android.internal.Guests
import io.rrmobile.android.internal.recorder.Recorder
import io.rrmobile.android.internal.web.WebViewRegistry
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.channels.awaitClose
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.buffer
import kotlinx.coroutines.flow.callbackFlow
import kotlinx.coroutines.withContext

/** The recorder's entry point. The contract is in specs/api/recorder.md. */
public object RRMobile {
    private val lock = Any()
    private var active: Recorder? = null

    /** A screen name set while no recording was active. The next recording uses it. */
    private var screenName: String? = null

    /**
     * Starts a recording and returns the handle that stops it.
     *
     * Must be called on the main thread. [emit] receives every event, one at a
     * time and in order, on the recorder's background thread or on
     * [RecordOptions.emitExecutor].
     */
    @JvmStatic
    @JvmOverloads
    public fun record(
        application: Application,
        options: RecordOptions = RecordOptions(),
        emit: (event: Event, isCheckout: Boolean) -> Unit,
    ): StopHandle {
        if (Looper.myLooper() != Looper.getMainLooper()) {
            report(options, IllegalStateException("RRMobile.record must be called on the main thread"))
            return StopHandle {}
        }
        val handle = start(application, options, emit)
        if (handle == null) {
            report(options, IllegalStateException("A recording is already active"))
            return StopHandle {}
        }
        return handle
    }

    /**
     * The events of a recording as a cold flow. Collecting it starts the recording and
     * cancelling the collector stops it. The flow never drops an event because the collector is
     * slow. It fails when a recording is already active.
     */
    @JvmStatic
    @JvmOverloads
    public fun recordAsFlow(
        application: Application,
        options: RecordOptions = RecordOptions(),
    ): Flow<RecordedEvent> =
        callbackFlow {
            val handle =
                withContext(Dispatchers.Main.immediate) {
                    start(application, options) { event, isCheckout -> trySend(RecordedEvent(event, isCheckout)) }
                }
            if (handle == null) {
                close(IllegalStateException("A recording is already active"))
            }
            awaitClose { handle?.invoke() }
        }.buffer(Channel.UNLIMITED)

    /** Main thread. Null when a recording is already active. */
    private fun start(
        application: Application,
        options: RecordOptions,
        emit: (Event, Boolean) -> Unit,
    ): StopHandle? {
        val recorder =
            synchronized(lock) {
                if (active != null) {
                    null
                } else {
                    Recorder(application, options, emit, screenName, ::release).also {
                        active = it
                        screenName = null
                    }
                }
            } ?: return null
        recorder.start()
        WebViewRegistry.recordingStarted(recorder)
        Guests.recordingStarted(recorder)
        return StopHandle { release(recorder) }
    }

    private fun release(recorder: Recorder) {
        synchronized(lock) { if (active === recorder) active = null }
        recorder.stop()
        WebViewRegistry.recordingStopped(recorder)
        Guests.recordingStopped(recorder)
    }

    /**
     * Records the pages this web view shows from now on, with rrweb's recorder in the page
     * (specs/api/web-views.md). A page is recorded while a recording is active. Must be called on
     * the main thread, before the web view loads the page to record: a page that was already
     * loaded is recorded from the next one. A second call for the same web view replaces the first.
     * Errors go to the `errorHandler` of the active recording, or of the next one.
     */
    @JvmStatic
    public fun recordWebView(
        webView: WebView,
        options: WebViewOptions,
    ): WebViewHandle = WebViewRegistry.record(webView, options)

    /**
     * Emits a meta event and a full snapshot now. Does nothing when no
     * recording is active or its first snapshot has not been taken yet.
     */
    @JvmStatic
    @JvmOverloads
    public fun takeFullSnapshot(isCheckout: Boolean = false) {
        synchronized(lock) { active }?.takeFullSnapshot(isCheckout)
    }

    /**
     * Names the current screen. The name holds until the next call or until another activity
     * comes to the front. With no recording active, the next recording starts with it.
     */
    @JvmStatic
    public fun setScreenName(name: String) {
        val recorder =
            synchronized(lock) {
                if (active == null) screenName = name
                active
            }
        recorder?.setScreenName(name)
    }

    /**
     * Adds a custom event. [payload] is any value that can be written as JSON: strings, numbers,
     * booleans, lists and maps with string keys. Does nothing when no recording is active.
     */
    @JvmStatic
    @JvmOverloads
    public fun addCustomEvent(
        tag: String,
        payload: Any? = null,
    ) {
        synchronized(lock) { active }?.addCustomEvent(tag, payload)
    }

    /** Adds a caption or a timeline marker. Does nothing when no recording is active. */
    @JvmStatic
    public fun addAnnotation(annotation: Annotation) {
        synchronized(lock) { active }?.addAnnotation(annotation)
    }

    private fun report(
        options: RecordOptions,
        error: Throwable,
    ) {
        try {
            options.errorHandler?.invoke(error)
        } catch (_: Throwable) {
            // An error handler that throws must not reach the app either.
        }
    }
}
