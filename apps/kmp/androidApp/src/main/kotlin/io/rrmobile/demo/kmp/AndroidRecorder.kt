package io.rrmobile.demo.kmp

import android.app.Application
import android.util.Log
import io.rrmobile.demo.kmp.sdk.PlatformRecorder
import io.rrmobile.demo.kmp.sdk.Recording
import io.rrmobile.kmp.Event
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.upload.RRMobileUpload
import io.rrmobile.kmp.upload.UploadOptions
import java.io.File
import java.io.Writer

/**
 * Starts and stops the SDK's uploader on Android. There it is the Android SDK's: the Android SDK
 * records the app and sends the recording to the collector service.
 *
 * `COLLECTOR_URL` in local.properties names another address for the service than
 * `http://localhost:4100`, which a device reaches through `adb reverse tcp:4100 tcp:4100`.
 */
internal class AndroidRecorder(private val application: Application) : PlatformRecorder {
    private val lock = Any()
    private var file: File? = null
    private var writer: Writer? = null
    private var fileOf: String? = null

    override val serverUrl: String = BuildConfig.COLLECTOR_URL + "/recordings/{recordingId}/events/ws"

    override fun start(): String? {
        val options = UploadOptions(
            serverUrl = serverUrl,
            publicApiKey = PUBLIC_API_KEY,
            meta = mapOf("app" to "kmp-android"),
            record = RecordOptions(errorHandler = { error -> Log.w(TAG, error) }),
            emit = ::emitted,
        )
        // Must be called on the main thread: the Application calls this from onCreate.
        RRMobileUpload.start(application, options)
        val id = RRMobileUpload.getRecordingId()
        synchronized(lock) { if (id != fileOf) open(id) }
        return id
    }

    override fun stop(reset: Boolean) {
        RRMobileUpload.stop(reset)
    }

    override fun addMeta(payload: Map<String, Any>) {
        RRMobileUpload.addMeta(payload)
    }

    override fun export(): String? = synchronized(lock) { file?.takeIf { it.exists() }?.path }

    /** Every event of the recorder, on its background thread: for the app's counters and for the exported session (SDK-05, SDK-06). */
    private fun emitted(event: Event, isCheckout: Boolean, sequenceId: Long?) {
        val line = event.toJson()
        synchronized(lock) {
            writer?.let { out ->
                out.write(line)
                out.write("\n")
                out.flush()
            }
        }
        Recording.emitted(kindOf(event.type), event.timestamp, line.length)
    }

    /** A new file for a new recording, in the app's own cache: one event per line, which is what the converter reads. */
    private fun open(id: String) {
        writer?.close()
        val folder = File(application.cacheDir, "rrmobile-kmp")
        folder.mkdirs()
        // One session is kept: the one being recorded.
        folder.listFiles()?.forEach { it.delete() }
        val target = File(folder, "$id.ndjson")
        writer = target.bufferedWriter()
        file = target
        fileOf = id
    }

    private fun kindOf(type: Int): String = when (type) {
        2 -> "full snapshot"
        3 -> "incremental"
        4 -> "meta"
        5 -> "custom"
        6 -> "plugin"
        8 -> "annotation"
        else -> "type $type"
    }

    private companion object {
        const val TAG = "rrmobile-kmp"

        /** Made up. The collector service stores which key a recording used and does not check it. */
        const val PUBLIC_API_KEY = "public_key_kmp_android"
    }
}
