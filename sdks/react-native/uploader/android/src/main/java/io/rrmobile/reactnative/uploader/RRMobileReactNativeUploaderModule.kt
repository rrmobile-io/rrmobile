package io.rrmobile.reactnative.uploader

import android.app.Application
import com.facebook.react.bridge.Arguments
import com.facebook.react.bridge.ReactApplicationContext
import com.facebook.react.module.annotations.ReactModule
import io.rrmobile.android.uploader.AllowedRedirects
import io.rrmobile.android.uploader.RRMobileUploader
import io.rrmobile.android.uploader.UploaderOptions
import io.rrmobile.reactnative.recorder.JsonValues
import io.rrmobile.reactnative.recorder.MainThread
import io.rrmobile.reactnative.recorder.RRMobileReactNativeRecorderModule
import io.rrmobile.reactnative.recorder.RecordOptionsReader
import io.rrmobile.reactnative.recorder.RecordPlugins
import org.json.JSONObject

/**
 * The uploader's Turbo Module (src/native/NativeRRMobileReactNativeUploader.ts), over the Android
 * SDK's [RRMobileUploader] (specs/platforms/react-native.md, "Uploader").
 *
 * Every call but [getRecordingId] returns at once and runs on the main thread, in the order
 * JavaScript made it, in one queue with the recorder module's calls. [getRecordingId] is
 * synchronous and runs on the JavaScript thread (rule 5). Nothing throws into JavaScript: what goes
 * wrong is sent as an `onError` of the recording, and events are sent as `onEvent` only when
 * JavaScript passed `emit` (rule 4).
 */
@ReactModule(name = NativeRRMobileReactNativeUploaderSpec.NAME)
class RRMobileReactNativeUploaderModule(context: ReactApplicationContext) :
    NativeRRMobileReactNativeUploaderSpec(context) {

    /** The number JavaScript gave the recording of the last start, or 0 after a stop. Main thread only. */
    private var current = 0

    /**
     * Set when React Native tears this module down, as on a reload of the JavaScript. The uploader
     * this module started is stopped, and nothing more is sent to JavaScript.
     */
    @Volatile
    private var invalidated = false

    override fun start(recording: Double, options: String, sendsEvents: Boolean) {
        val number = recording.toInt()
        post(number) {
            val report = { message: String -> sendError(number, message) }
            val json = try {
                JSONObject(options)
            } catch (error: Throwable) {
                report("The uploader's options could not be read, so it does not start: ${RecordOptionsReader.message(error)}")
                return@post
            }
            val uploaderOptions = uploaderOptions(json, number, sendsEvents, report) ?: return@post
            if (current != 0 && current != number) RecordPlugins.forget(current)
            current = number
            RRMobileUploader.start(reactApplicationContext.applicationContext as Application, uploaderOptions)
        }
    }

    override fun stop(resetRecordingId: Boolean) {
        post {
            RRMobileUploader.stop(resetRecordingId)
            RecordPlugins.forget(current)
            current = 0
        }
    }

    override fun getRecordingId(): String = try {
        RRMobileUploader.getRecordingId()
    } catch (_: Throwable) {
        ""
    }

    override fun addCustomEvent(tag: String, payload: String) {
        post { RRMobileUploader.addCustomEvent(tag, JsonValues.parse(payload)) }
    }

    override fun addAnnotation(kind: String, text: String?) {
        post { RRMobileReactNativeRecorderModule.annotation(kind, text)?.let(RRMobileUploader::addAnnotation) }
    }

    override fun addMeta(payload: String) {
        post { RRMobileUploader.addMeta(meta(JSONObject(payload), ::reportCurrent)) }
    }

    override fun addPageviewMeta(payload: String) {
        post { RRMobileUploader.addPageviewMeta(meta(JSONObject(payload), ::reportCurrent)) }
    }

    override fun invalidate() {
        invalidated = true
        // The uploader this module started stops with React Native's instance, as on a reload of the
        // JavaScript: recording goes on only when the new JavaScript starts it again.
        MainThread.post({}) {
            if (current != 0) {
                RRMobileUploader.stop(false)
                RecordPlugins.forget(current)
                current = 0
            }
        }
        super.invalidate()
    }

    /** The uploader's options in [json], or null, after a report, when the uploader cannot start. */
    private fun uploaderOptions(
        json: JSONObject,
        recording: Int,
        sendsEvents: Boolean,
        report: (String) -> Unit,
    ): UploaderOptions? {
        val serverUrl = json.opt("serverUrl") as? String
        val publicApiKey = json.opt("publicApiKey") as? String
        if (serverUrl.isNullOrEmpty()) {
            report("serverUrl is required, so the uploader does not start.")
            return null
        }
        if (publicApiKey.isNullOrEmpty()) {
            report("publicApiKey is required, so the uploader does not start.")
            return null
        }
        val defaults = UploaderOptions(serverUrl, publicApiKey)
        val record = RecordOptionsReader.read(json.optJSONObject("record") ?: JSONObject(), recording, report)
        return UploaderOptions(
            serverUrl = serverUrl,
            publicApiKey = publicApiKey,
            meta = json.optJSONObject("meta")?.let { meta(it, report) } ?: defaults.meta,
            sessionTimeout = number(json, "sessionTimeout", report)?.toLong() ?: defaults.sessionTimeout,
            maxQueueBytes = number(json, "maxQueueBytes", report)?.toLong() ?: defaults.maxQueueBytes,
            record = record,
            emit = if (sendsEvents) {
                { event, isCheckout, sequenceId -> sendEvent(recording, event.toJson(), isCheckout, sequenceId) }
            } else {
                null
            },
            allowedRedirects = when (val value = json.opt("allowedRedirects")) {
                null -> defaults.allowedRedirects
                "any" -> AllowedRedirects.ANY
                "sameHost" -> AllowedRedirects.SAME_HOST
                "none" -> AllowedRedirects.NONE
                else -> {
                    report("allowedRedirects must be 'any', 'sameHost' or 'none', not $value; its default is used.")
                    defaults.allowedRedirects
                }
            },
        )
    }

    private fun number(json: JSONObject, key: String, report: (String) -> Unit): Double? {
        val value = json.opt(key) ?: return null
        val number = (value as? Number)?.toDouble()
        if (number == null || number.isNaN() || number.isInfinite()) {
            report("The option $key must be a number; its default is used.")
            return null
        }
        return number
    }

    /** Metadata: the entries whose values are strings, finite numbers and booleans (rule 6). */
    private fun meta(json: JSONObject, report: (String) -> Unit): Map<String, Any> {
        val out = LinkedHashMap<String, Any>()
        for (key in json.keys()) {
            when (val value = json.opt(key)) {
                is String, is Boolean -> out[key] = value
                is Number -> if (value.toDouble().isFinite()) out[key] = value else report("The value of $key in meta is not finite, and is left out.")
                else -> report("The value of $key in meta is not a string, a number or a boolean, and is left out.")
            }
        }
        return out
    }

    private fun post(recording: Int? = null, block: () -> Unit) {
        MainThread.post({ error -> sendError(recording ?: current, RecordOptionsReader.message(error)) }, block)
    }

    private fun reportCurrent(message: String) = sendError(current, message)

    private fun sendEvent(recording: Int, json: String, isCheckout: Boolean, sequenceId: Long?) {
        if (invalidated) return
        val map = Arguments.createMap()
        map.putInt("recording", recording)
        map.putString("json", json)
        map.putBoolean("isCheckout", isCheckout)
        map.putDouble("sequenceId", sequenceId?.toDouble() ?: -1.0)
        emitOnEvent(map)
    }

    private fun sendError(recording: Int, message: String) {
        if (invalidated) return
        val map = Arguments.createMap()
        map.putInt("recording", recording)
        map.putString("message", message)
        emitOnError(map)
    }
}
