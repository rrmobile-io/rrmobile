package io.rrmobile.demo.kmp

import io.rrmobile.demo.kmp.sdk.PlatformRecorder
import io.rrmobile.demo.kmp.sdk.Recording
import io.rrmobile.kmp.RRMobile
import io.rrmobile.kmp.RRWebEvent
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.StopHandle
import io.rrmobile.kmp.WebOptions
import io.rrmobile.kmp.upload.RRMobileUpload
import io.rrmobile.kmp.upload.UploadOptions
import kotlin.js.ExperimentalWasmJsInterop
import kotlin.js.JsAny

/**
 * Starts and stops a recording on the web, where rrweb records the page and the SDK adds the
 * Compose canvas to rrweb's recording.
 *
 * The SDK has three ways to start there, and a check picks one with `?way=` in the address:
 * - no `way`: `RRMobileUpload.start`, which starts rrweb's browser client and sends the
 *   recording to the collector service;
 * - `way=record`: `RRMobile.record`, whose events only feed this app's counters and its log;
 * - `way=attach`: `RRMobile.attach`, for a page whose own JavaScript starts rrweb with the
 *   converter's `composePlugin()`. This app's page does not, so a check adds that script.
 *
 * `?collector=` names another collector service than the one on port 4100. Only one on this
 * machine is taken, so that a link cannot make the app send its recording somewhere else.
 */
internal class WebRecorder(private val way: Way, collector: String?) : PlatformRecorder {
    enum class Way { Uploader, Record, Attach }

    private var handle: StopHandle? = null

    override val serverUrl: String = when {
        way == Way.Record -> "nowhere: with way=record the events stay in this page"
        way == Way.Attach -> "wherever the page's own rrweb sends them (way=attach)"
        collector == null || !LOCAL_COLLECTOR.matches(collector) -> Recording.defaultServerUrl
        else -> "${collector.trimEnd('/')}/recordings/{recordingId}/events/ws"
    }

    private val options = RecordOptions(errorHandler = { error -> println("rrmobile: ${error.message}") })

    /**
     * rrweb's own options for the page. The address of this page says where the app sends its
     * recording and which way it starts, in its query string, which is nothing a recording
     * needs: the processor takes the query string out of the address in rrweb's meta events,
     * before an event is delivered or sent. A demo token in the address's fragment goes the same
     * way, should the entry point not have taken it out.
     */
    private val web = WebOptions(
        eventProcessor = { event ->
            if (event.type == META) cutQuery(event.raw)
            event
        },
    )

    override fun start(): String? {
        when (way) {
            Way.Uploader -> {
                RRMobileUpload.start(
                    UploadOptions(
                        serverUrl = serverUrl,
                        publicApiKey = PUBLIC_API_KEY,
                        meta = mapOf("app" to "kmp-web"),
                        record = options,
                    ),
                    web,
                )
                return RRMobileUpload.getRecordingId()
            }
            Way.Record -> {
                if (handle == null) handle = RRMobile.record(options, web, ::emitted)
                return "in this page only (way=record)"
            }
            Way.Attach -> {
                if (handle == null) handle = RRMobile.attach(options)
                return "of the page's own rrweb (way=attach)"
            }
        }
    }

    /** Only the uploader has metadata: the other two ways send nothing. */
    override fun addMeta(payload: Map<String, Any>) {
        if (way == Way.Uploader) RRMobileUpload.addMeta(payload)
    }

    override fun stop(reset: Boolean) {
        if (way == Way.Uploader) {
            RRMobileUpload.stop(reset)
            return
        }
        handle?.invoke()
        handle = null
    }

    /** Every event of the page, rrweb's and the canvas's, for the app's counters and its log (SDK-05). */
    private fun emitted(event: RRWebEvent, isCheckout: Boolean) {
        Recording.emitted(kindOf(event.type), event.timestamp, event.toJson().length)
    }

    private fun kindOf(type: Int): String = when (type) {
        0 -> "DOM content loaded"
        1 -> "load"
        2 -> "full snapshot"
        3 -> "incremental"
        4 -> "meta"
        5 -> "custom"
        6 -> "plugin"
        8 -> "annotation"
        else -> "type $type"
    }

    private companion object {
        /** rrweb's type of the event that holds the page's address. */
        const val META = 4

        /** A collector service on the development machine, by its port. */
        val LOCAL_COLLECTOR = Regex("http://(localhost|127\\.0\\.0\\.1)(:[0-9]{1,5})?/?")

        /** Made up. The collector service stores which key a recording used and does not check it. */
        const val PUBLIC_API_KEY = "public_key_kmp_web"
    }
}

/**
 * The address of a meta event without its query string, and without its fragment when that holds a
 * demo token. Any other event, or an address that is none, stays as it is.
 */
@OptIn(ExperimentalWasmJsInterop::class)
private fun cutQuery(raw: JsAny): Unit = js(
    "{ try { if (raw.data && typeof raw.data.href === 'string') { const url = new URL(raw.data.href); url.search = ''; if (url.hash.indexOf('rrmobileDemo=') !== -1) url.hash = ''; raw.data.href = url.toString(); } } catch (error) {} }",
)
