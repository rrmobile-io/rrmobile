package io.rrmobile.demo.kmp

import io.rrmobile.demo.kmp.sdk.PlatformRecorder
import io.rrmobile.demo.kmp.sdk.Recording
import io.rrmobile.kmp.Event
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.uploader.RRMobileUploader
import io.rrmobile.kmp.uploader.UploaderOptions
import io.rrmobile.kmp.uploader.VisitorStore
import java.io.File
import java.io.Writer

/**
 * Starts and stops the SDK's uploader on the desktop, which records the app and sends the
 * recording to the collector service.
 *
 * Three system properties change a run, for checks:
 * - `rrmobile.server`: where the events go, in place of the collector service on port 4100;
 * - `rrmobile.includePii`: `true` records with `includePii`;
 * - `rrmobile.sessions`: the folder of the exported session, in place of `rrmobile-kmp` under
 *   the system's folder for temporary files.
 */
internal class DesktopRecorder : PlatformRecorder {
    private val lock = Any()
    private var file: File? = null
    private var writer: Writer? = null
    private var fileOf: String? = null

    override val serverUrl: String = System.getProperty("rrmobile.server") ?: Recording.defaultServerUrl

    override fun start(): String? {
        val options = UploaderOptions(
            serverUrl = serverUrl,
            publicApiKey = PUBLIC_API_KEY,
            meta = mapOf("app" to "kmp-desktop"),
            record = RecordOptions(
                includePii = java.lang.Boolean.getBoolean("rrmobile.includePii"),
                errorHandler = { error -> System.err.println("rrmobile: ${error.message}") },
            ),
            emit = ::emitted,
            // A desktop app has no ID of its own: this is the one the other targets of this app have.
            domain = "io.rrmobile.demo.kmp",
        )
        // Must be called on the thread that runs Compose: main() calls this from the composition.
        RRMobileUploader.start(options, VisitorStore.preferences("rrmobile-kmp"))
        val id = RRMobileUploader.getRecordingId()
        synchronized(lock) { if (id != fileOf) open(id) }
        return id
    }

    override fun stop(reset: Boolean) {
        RRMobileUploader.stop(reset)
    }

    override fun export(): String? = synchronized(lock) { file?.takeIf { it.exists() }?.path }

    /** Every event of the recorder, on the uploader's thread: for the app's counters and for the exported session (SDK-05, SDK-06). */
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

    /** A new file for a new recording: one event per line, which is what the converter reads. */
    private fun open(id: String) {
        writer?.close()
        val folder = File(System.getProperty("rrmobile.sessions") ?: File(System.getProperty("java.io.tmpdir"), "rrmobile-kmp").path)
        folder.mkdirs()
        // A recording is for the user who made it: no one else on the machine may read the folder.
        folder.setReadable(false, false)
        folder.setExecutable(false, false)
        folder.setWritable(false, false)
        folder.setReadable(true, true)
        folder.setExecutable(true, true)
        folder.setWritable(true, true)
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
        /** Made up. The collector service stores which key a recording used and does not check it. */
        const val PUBLIC_API_KEY = "public_key_kmp_desktop"
    }
}
