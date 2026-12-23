package io.rrmobile.kmp

import io.rrmobile.kmp.internal.IosSdk
import kotlinx.cinterop.ExperimentalForeignApi
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.channels.awaitClose
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.buffer
import kotlinx.coroutines.flow.callbackFlow
import platform.WebKit.WKWebView

/**
 * The recorder on iOS. The iOS SDK records there: it makes every event, keeps the clock and calls
 * `emit` (specs/platforms/kmp.md, "iOS"). The app adds the rrmobile Swift package itself, and
 * this SDK finds it when a call first needs it. In an app without the package, `record` and
 * `attach` report that and start nothing, and every other call does nothing (feature spec 014,
 * rules 48 and 49).
 *
 * This is the first of two steps (rules 50 to 54): the Compose screens do not join the
 * recording yet, and are not read.
 */
@OptIn(RRMobileInternalApi::class, ExperimentalForeignApi::class)
public actual object RRMobile {
    /**
     * Starts a recording with the iOS SDK and returns the handle that stops it. Call it on the
     * main thread. The options that are data are handed to the iOS SDK. The ones that are Kotlin
     * functions are for Compose screens, which do not join yet, so they are called for nothing.
     * [emit] receives each event after the iOS SDK made it, on that SDK's own queue.
     */
    public fun record(
        options: RecordOptions = RecordOptions(),
        emit: (event: Event, isCheckout: Boolean) -> Unit,
    ): StopHandle = start(options, emit) ?: StopHandle {}

    /**
     * The events as a cold flow: collecting it starts the recording, and cancelling the
     * collector stops it. No event is dropped because the collector is slow. The flow ends at
     * once when no recording was started, as when one is active already.
     */
    public fun recordAsFlow(options: RecordOptions = RecordOptions()): Flow<RecordedEvent> = callbackFlow {
        val stop = start(options) { event, isCheckout -> trySend(RecordedEvent(event, isCheckout)) }
        if (stop == null) {
            close()
            return@callbackFlow
        }
        awaitClose { stop() }
    }.buffer(Channel.UNLIMITED)

    /**
     * Joins the Compose screens to a recording that the app started in Swift, and returns the
     * handle that leaves it. Not built yet: Compose screens are not recorded on iOS in this
     * step. It reports that to `errorHandler` and returns a handle that does nothing (feature
     * spec 014, rule 51).
     */
    public fun attach(options: AttachOptions = AttachOptions()): StopHandle {
        if (IosSdk.recorderOrReport(options.errorHandler) != null) {
            IosSdk.report(options.errorHandler, IllegalStateException(COMPOSE_NOT_RECORDED))
        }
        return StopHandle {}
    }

    /**
     * Records the pages of a web view. Call it on the main thread, before the web view loads the
     * page to record (specs/platforms/kmp.md, "Web views").
     */
    public fun recordWebView(webView: WKWebView, options: WebViewOptions): WebViewHandle {
        val stop = IosSdk.recorder?.recordWebView(webView, IosSdk.webView(options))
        return WebViewHandle { stop?.invoke() }
    }

    // The calls of shared code. They reach the recording of the iOS SDK, also one that the app
    // started in Swift (feature spec 014, rule 43).

    public actual fun takeFullSnapshot(isCheckout: Boolean) {
        IosSdk.recorder?.takeFullSnapshot(isCheckout)
    }

    public actual fun setScreenName(name: String) {
        IosSdk.recorder?.setScreenName(name)
    }

    public actual fun addCustomEvent(tag: String, payload: Any?) {
        IosSdk.recorder?.addCustomEvent(tag, IosSdk.outgoing(payload))
    }

    public actual fun addAnnotation(annotation: Annotation) {
        val (type, text) = IosSdk.annotation(annotation)
        IosSdk.recorder?.addAnnotation(type, text)
    }

    /** Starts the iOS SDK's recorder. Null when nothing was started: the reason was reported. */
    private fun start(options: RecordOptions, emit: (event: Event, isCheckout: Boolean) -> Unit): StopHandle? {
        val face = IosSdk.recorderOrReport(options.errorHandler) ?: return null
        if (options.plugins.isNotEmpty()) IosSdk.report(options.errorHandler, IllegalStateException(PLUGINS_NOT_RUN))
        val stop = face.record(
            IosSdk.options(options),
            emit = { event, isCheckout ->
                try {
                    if (event != null) emit(IosSdk.event(event), isCheckout)
                } catch (error: Throwable) {
                    IosSdk.report(options.errorHandler, error)
                }
            },
            error = IosSdk.errors(options.errorHandler),
        ) ?: return null
        return StopHandle { stop() }
    }

    private const val COMPOSE_NOT_RECORDED =
        "rrmobile does not record Compose screens on iOS yet. Nothing was attached."

    /** Also what the uploader reports for the plugins of its `record` options. */
    @RRMobileInternalApi
    public const val PLUGINS_NOT_RUN: String =
        "rrmobile does not run Kotlin plugins on iOS yet. The plugins were left out."
}
