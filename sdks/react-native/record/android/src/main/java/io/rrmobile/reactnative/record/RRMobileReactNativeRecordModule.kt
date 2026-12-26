package io.rrmobile.reactnative.record

import android.app.Application
import com.facebook.react.bridge.Arguments
import com.facebook.react.bridge.Promise
import com.facebook.react.bridge.ReactApplicationContext
import com.facebook.react.module.annotations.ReactModule
import io.rrmobile.android.Annotation
import io.rrmobile.android.RRMobile
import io.rrmobile.android.StopHandle
import io.rrmobile.android.WebViewHandle
import org.json.JSONObject

/**
 * The recorder's Turbo Module (src/native/NativeRRMobileReactNativeRecord.ts), over the Android
 * SDK's [RRMobile].
 *
 * Every call returns at once and runs on the main thread, in the order JavaScript made it
 * (specs/platforms/react-native.md, "Recording", rule 2). Nothing throws into JavaScript: what
 * goes wrong is sent as an `onError` of the recording, which JavaScript hands to its
 * `errorHandler` (rule 7). Events are sent as `onEvent`, as the JSON the SDK writes, only for a
 * recording that asked for them.
 */
@ReactModule(name = NativeRRMobileReactNativeRecordSpec.NAME)
class RRMobileReactNativeRecordModule(
    context: ReactApplicationContext,
) : NativeRRMobileReactNativeRecordSpec(context) {
    /** The recordings this module started and has not stopped. Main thread only. */
    private val stops = HashMap<Int, StopHandle>()

    /** The recording started last, whose errorHandler gets the errors of calls made during it. Main thread only. */
    private var current = 0

    /** The web views of `RRWebView` whose pages are recorded, by the number JavaScript has. Main thread only. */
    private val webViews = HashMap<Int, WebViewHandle>()
    private var nextWebView = 1

    /** Set when React Native tears this module down. Nothing is sent to JavaScript after it. */
    @Volatile
    private var invalidated = false

    override fun record(
        recording: Double,
        options: String,
        sendsEvents: Boolean,
    ) {
        val number = recording.toInt()
        post(number) {
            val report = { message: String -> sendError(number, message) }
            val json =
                try {
                    JSONObject(options)
                } catch (error: Throwable) {
                    report("The options could not be read, so their defaults are used: ${RecordOptionsReader.message(error)}")
                    JSONObject()
                }
            val recordOptions = RecordOptionsReader.read(json, number, report)
            val application = reactApplicationContext.applicationContext as Application
            current = number
            stops[number] =
                RRMobile.record(application, recordOptions) { event, isCheckout ->
                    if (sendsEvents) sendEvent(number, event.toJson(), isCheckout)
                }
        }
    }

    override fun stop(recording: Double) {
        val number = recording.toInt()
        post(number) {
            RecordPlugins.forget(number)
            stops.remove(number)?.invoke()
        }
    }

    override fun setScreenName(name: String) {
        post { RRMobile.setScreenName(name) }
    }

    override fun addCustomEvent(
        tag: String,
        payload: String,
    ) {
        post { RRMobile.addCustomEvent(tag, JsonValues.parse(payload)) }
    }

    override fun addAnnotation(
        kind: String,
        text: String?,
    ) {
        post { annotation(kind, text)?.let(RRMobile::addAnnotation) }
    }

    override fun takeFullSnapshot(isCheckout: Boolean) {
        post { RRMobile.takeFullSnapshot(isCheckout) }
    }

    override fun addPluginEvent(
        recording: Double,
        plugin: Double,
        payload: String,
    ) {
        val number = recording.toInt()
        post(number) { RecordPlugins.add(number, plugin.toInt(), JsonValues.parse(payload)) }
    }

    /**
     * Records the pages of the WebView inside the view [viewTag] (specs/platforms/react-native.md,
     * "Web views", rule 3). Resolves once the SDK has it, with a number for [stopWebView], or with
     * 0 when the options cannot be read or no WebView came in time: `RRWebView` loads its page
     * all the same.
     */
    override fun recordWebView(
        viewTag: Double,
        options: String,
        promise: Promise,
    ) {
        val tag = viewTag.toInt()
        MainThread.post({ error ->
            sendError(current, RecordOptionsReader.message(error))
            promise.resolve(0)
        }) {
            val webViewOptions =
                try {
                    WebViewFinder.options(options)
                } catch (error: Throwable) {
                    sendError(
                        current,
                        "rrmobile: the options of RRWebView could not be read, so its pages are not recorded: ${RecordOptionsReader.message(
                            error,
                        )}",
                    )
                    promise.resolve(0)
                    return@post
                }
            WebViewFinder.find(reactApplicationContext, tag) { webView ->
                if (webView == null || invalidated) {
                    if (webView ==
                        null
                    ) {
                        sendError(current, "rrmobile: RRWebView found no web view to record, so its pages are not recorded.")
                    }
                    promise.resolve(0)
                } else {
                    val number = nextWebView++
                    webViews[number] = RRMobile.recordWebView(webView, webViewOptions)
                    promise.resolve(number)
                }
            }
        }
    }

    override fun stopWebView(handle: Double) {
        post { webViews.remove(handle.toInt())?.stop() }
    }

    /**
     * React Native is tearing this module down, as on a reload of the JavaScript. Its recordings
     * stop: their events have nowhere to go, and a new recording could not start beside them.
     */
    override fun invalidate() {
        invalidated = true
        MainThread.post({}) {
            stops.keys.forEach(RecordPlugins::forget)
            stops.values.forEach { it() }
            stops.clear()
            webViews.values.forEach(WebViewHandle::stop)
            webViews.clear()
        }
        super.invalidate()
    }

    /** Posts [block] to the main thread. What it throws is an error of [recording], or of the current one. */
    private fun post(
        recording: Int? = null,
        block: () -> Unit,
    ) {
        MainThread.post({ error -> sendError(recording ?: current, RecordOptionsReader.message(error)) }, block)
    }

    private fun sendEvent(
        recording: Int,
        json: String,
        isCheckout: Boolean,
    ) {
        if (invalidated) return
        val map = Arguments.createMap()
        map.putInt("recording", recording)
        map.putString("json", json)
        map.putBoolean("isCheckout", isCheckout)
        emitOnEvent(map)
    }

    private fun sendError(
        recording: Int,
        message: String,
    ) {
        if (invalidated) return
        val map = Arguments.createMap()
        map.putInt("recording", recording)
        map.putString("message", message)
        emitOnError(map)
    }

    companion object {
        /** The annotation JavaScript names by [kind] ('caption' or 'timelineMarker'), or null for another kind. */
        fun annotation(
            kind: String,
            text: String?,
        ): Annotation? =
            when (kind) {
                "caption" -> Annotation.Caption(text)
                "timelineMarker" -> text?.let { Annotation.TimelineMarker(it) }
                else -> null
            }
    }
}
