@file:OptIn(ExperimentalWasmJsInterop::class)

package io.rrmobile.kmp.upload

import io.rrmobile.kmp.Annotation
import io.rrmobile.kmp.RRMobile
import io.rrmobile.kmp.RRWebEvent
import io.rrmobile.kmp.StopHandle
import io.rrmobile.kmp.WebOptions
import io.rrmobile.kmp.internal.WebRecording
import io.rrmobile.kmp.upload.internal.clientAddAnnotation
import io.rrmobile.kmp.upload.internal.clientAddCustomEvent
import io.rrmobile.kmp.upload.internal.clientAddMeta
import io.rrmobile.kmp.upload.internal.clientAddPageviewMeta
import io.rrmobile.kmp.upload.internal.clientRecordingId
import io.rrmobile.kmp.upload.internal.clientStart
import io.rrmobile.kmp.upload.internal.clientStop
import kotlin.js.ExperimentalWasmJsInterop
import kotlin.js.JsAny

/**
 * The uploader on the web (specs/platforms/kmp.md, "Uploader", rule 17). rrmobile has no uploader
 * of its own there: this starts rrweb's browser client, `@rrweb/browser-client`, with the plugin
 * that adds the Compose canvas. The client starts rrweb, sends, keeps the queue and the recording
 * ID and numbers the events, by its own rules.
 */
public actual object RRMobileUpload {
    private var leave: StopHandle? = null
    private var errorHandler: ((Throwable) -> Unit)? = null

    /**
     * Starts rrweb's browser client for the page, and joins each canvas. `serverUrl`,
     * `publicApiKey`, `meta` and `record.includePii` are handed to the client, with `eventFormat:
     * rrweb` among the metadata; [web] are rrweb's own options for the HTML. `sessionTimeout`,
     * `maxQueueBytes`, `sendInterval`, `maxRetryInterval`, `requestTimeout`, `maxRequestBytes`,
     * `maxSocketMessageBytes`, `compressRequests`, `allowedRedirects`, `domain` and
     * [UploadOptions.emit] are not used on the web. When it is already started, it is stopped first as `stop(false)` does. Never
     * throws.
     *
     * [emit] also receives every event the client sends for the page, rrweb's and the canvases',
     * after the client has numbered it: rrweb's own object, not copied, and the number the client
     * gave it, which is also the event's `sequenceId` in its JSON. It is the client's own `emit`
     * option. The client does not say whether an event belongs to a checkout, and it does not
     * hand over the events it makes itself: the `recording-meta` event that opens a recording,
     * and the event that closes one.
     */
    public fun start(
        options: UploadOptions,
        web: WebOptions = WebOptions(),
        emit: ((event: RRWebEvent, sequenceId: Long?) -> Unit)? = null,
    ) {
        errorHandler = options.record.errorHandler
        guarded {
            if (leave != null) stop(resetRecordingId = false)
            val client = clientOptions(options, web, emit, ::report)
            // The canvases first: each joins once the client's rrweb has taken its first full snapshot.
            val handle = RRMobile.attach(options.record)
            try {
                clientStart(client)
            } catch (error: Throwable) {
                handle()
                throw error
            }
            leave = handle
        }
    }

    public actual fun stop(resetRecordingId: Boolean) {
        val handle = leave ?: return
        leave = null
        guarded { clientStop(resetRecordingId) }
        guarded { handle() }
    }

    /** The client's recording ID, which it keeps for the tab. The empty text while it has none. */
    public actual fun getRecordingId(): String =
        try {
            clientRecordingId()?.toString().orEmpty()
        } catch (error: Throwable) {
            report(error)
            ""
        }

    public actual fun addCustomEvent(
        tag: String,
        payload: Any?,
    ) {
        guarded { clientAddCustomEvent(tag, WebRecording.toJs(payload)) }
    }

    public actual fun addAnnotation(annotation: Annotation) {
        guarded { WebRecording.annotation(annotation)?.let { clientAddAnnotation(it) } }
    }

    public actual fun addMeta(payload: Map<String, Any>) {
        guarded { WebRecording.toJs(payload)?.let { clientAddMeta(it) } }
    }

    public actual fun addPageviewMeta(payload: Map<String, Any>) {
        guarded { WebRecording.toJs(payload)?.let { clientAddPageviewMeta(it) } }
    }

    private fun report(error: Throwable) {
        try {
            errorHandler?.invoke(error)
        } catch (_: Throwable) {
        }
    }

    /** Nothing the SDK does may throw into the app (principle 5). */
    private inline fun guarded(block: () -> Unit) {
        try {
            block()
        } catch (error: Throwable) {
            report(error)
        }
    }
}

/** What the events of a recording from the web are: rrweb's own, and not the wireframe format. */
private const val EVENT_FORMAT: String = "rrweb"

/**
 * The options of rrweb's browser client for [options]: rrweb's own, with the plugin, and the
 * client's. Throws when nothing may be started.
 */
internal fun clientOptions(
    options: UploadOptions,
    web: WebOptions,
    emit: ((event: RRWebEvent, sequenceId: Long?) -> Unit)?,
    report: (Throwable) -> Unit,
): JsAny {
    // The client's own default is rrweb's service. Nothing goes where the app did not say.
    require(options.serverUrl.isNotBlank()) { "RRMobileUpload.start needs a serverUrl. Nothing was started." }
    if (options.emit != null) {
        report(
            IllegalArgumentException(
                "UploadOptions.emit is not called on the web: its events are in the wireframe format, and the web has rrweb's own. " +
                    "Give emit to RRMobileUpload.start(options, web, emit).",
            ),
        )
    }
    val client = WebRecording.rrwebOptions(options.record, web)
    setString(client, "serverUrl", options.serverUrl)
    setString(client, "publicApiKey", options.publicApiKey)
    setBoolean(client, "includePii", options.record.includePii)
    setString(client, "jsEntrypoint", "rrmobile-kmp")
    // The client says nothing about its events, which are always rrweb's. An uploader of
    // rrmobile's says it, so that a backend converts only what is in the wireframe format
    // (specs/api/uploader.md, "Recording metadata"). The app's `meta` cannot replace it.
    set(client, "meta", WebRecording.toJs(options.meta + ("eventFormat" to EVENT_FORMAT)))
    if (emit != null) {
        // The client calls its `emit` option with each event, once it has numbered it.
        setEmit(client, "emit") { event, sequenceId ->
            try {
                emit(RRWebEvent(event), if (sequenceId < 0) null else sequenceId.toLong())
            } catch (error: Throwable) {
                report(error)
            }
        }
    }
    return client
}

/** The client's `emit`: an event, and the number the client gave it, or -1 for an event that has none. */
private fun setEmit(
    target: JsAny,
    key: String,
    emit: (JsAny, Double) -> Unit,
): Unit =
    js(
        "{ target[key] = (event) => { if (event && typeof event === 'object') emit(event, typeof event.sequenceId === 'number' ? event.sequenceId : -1); }; }",
    )

private fun set(
    target: JsAny,
    key: String,
    value: JsAny?,
): Unit = js("{ target[key] = value; }")

private fun setString(
    target: JsAny,
    key: String,
    value: String,
): Unit = js("{ target[key] = value; }")

private fun setBoolean(
    target: JsAny,
    key: String,
    value: Boolean,
): Unit = js("{ target[key] = value; }")
