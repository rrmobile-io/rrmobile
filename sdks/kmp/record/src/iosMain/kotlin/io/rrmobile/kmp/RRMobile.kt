package io.rrmobile.kmp

import io.rrmobile.kmp.internal.IosAttach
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
 * The Compose screens of the app join that recording as its guests: this SDK reads them and
 * hands the iOS SDK what they show, already masked (rules 8 to 10). They join a recording that
 * Kotlin started, and one that Swift started once the app has called `attach`.
 */
@OptIn(RRMobileInternalApi::class, ExperimentalForeignApi::class)
public actual object RRMobile {
    /**
     * Starts a recording with the iOS SDK and returns the handle that stops it. Call it on the
     * main thread. The options that are data are handed to the iOS SDK. The ones that are Kotlin
     * functions are called for what the Compose screens show, and never for native content
     * (rule 31). [emit] receives each event after the iOS SDK made it, on that SDK's own queue.
     * The event processors of Kotlin plugins run on that queue too, for every event of the
     * recording, before `emit` (rule 34).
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
    public fun recordAsFlow(options: RecordOptions = RecordOptions()): Flow<RecordedEvent> =
        callbackFlow {
            val stop = start(options) { event, isCheckout -> trySend(RecordedEvent(event, isCheckout)) }
            if (stop == null) {
                close()
                return@callbackFlow
            }
            awaitClose { stop() }
        }.buffer(Channel.UNLIMITED)

    /**
     * Joins the Compose screens to the recordings that the app starts in Swift, and returns the
     * handle that leaves them. Call it on the main thread. It may be called before a recording
     * starts: each Compose screen inside an `RRMobileRoot` then joins when one starts, and again
     * each time a new one starts, until the handle is called (rules 19 and 20). The options that
     * are data are the recording's own, set in Swift.
     */
    public fun attach(options: AttachOptions = AttachOptions()): StopHandle {
        if (IosSdk.recorderOrReport(options.errorHandler) == null) return StopHandle {}
        val detach = IosAttach.attach(options)
        return StopHandle { detach() }
    }

    /**
     * Records the pages of a web view. Call it on the main thread, before the web view loads the
     * page to record (specs/platforms/kmp.md, "Web views").
     */
    public fun recordWebView(
        webView: WKWebView,
        options: WebViewOptions,
    ): WebViewHandle {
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

    public actual fun addCustomEvent(
        tag: String,
        payload: Any?,
    ) {
        IosSdk.recorder?.addCustomEvent(tag, IosSdk.outgoing(payload))
    }

    public actual fun addAnnotation(annotation: Annotation) {
        val (type, text) = IosSdk.annotation(annotation)
        IosSdk.recorder?.addAnnotation(type, text)
    }

    /** Starts the iOS SDK's recorder. Null when nothing was started: the reason was reported. */
    private fun start(
        options: RecordOptions,
        emit: (event: Event, isCheckout: Boolean) -> Unit,
    ): StopHandle? {
        val face = IosSdk.recorderOrReport(options.errorHandler) ?: return null
        // The Compose screens join the recording that starts now, with these options (rule 18).
        val ended = IosAttach.started(options)
        var stop: (() -> Unit)? = null
        // A call of this SDK starts the recording, so its meta event says `kmp` (rule 40).
        face.starting(PLATFORM, options.appVersion, options.appBuild) {
            stop =
                face.record(
                    IosSdk.options(options),
                    process = IosSdk.processor(options),
                    emit = { event, isCheckout ->
                        try {
                            if (event != null) emit(IosSdk.event(event), isCheckout)
                        } catch (error: Throwable) {
                            IosSdk.report(options.errorHandler, error)
                        }
                    },
                    error = IosSdk.errors(options.errorHandler),
                )
        }
        val started = stop
        if (started == null) {
            ended()
            return null
        }
        return StopHandle {
            started()
            ended()
        }
    }

    /** The meta event's `platform` of a recording that a call of this SDK started. */
    @RRMobileInternalApi
    public const val PLATFORM: String = "kmp"
}
