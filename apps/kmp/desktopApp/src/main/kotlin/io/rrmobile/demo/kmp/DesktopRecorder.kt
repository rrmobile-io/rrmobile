package io.rrmobile.demo.kmp

import io.rrmobile.demo.kmp.sdk.PlatformRecorder
import io.rrmobile.demo.kmp.sdk.Recording
import io.rrmobile.kmp.RRMobile
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.StopHandle
import java.io.File
import java.io.Writer
import java.util.UUID

/**
 * Starts and stops the SDK's recording on the desktop.
 *
 * The SDK has no uploader yet, so the events go nowhere but a file: one event per line, which is
 * what the converter reads. The file is in the folder named by the system property
 * `rrmobile.sessions`, or in `rrmobile-kmp` under the system's folder for temporary files.
 */
internal class DesktopRecorder : PlatformRecorder {
    private var stop: StopHandle? = null
    private var recordingId: String? = null
    private var file: File? = null
    private var writer: Writer? = null

    override fun start(): String? {
        if (stop != null) return recordingId
        val id = recordingId ?: UUID.randomUUID().toString().also { recordingId = it }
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
        val out = target.bufferedWriter().also { writer = it }
        file = target
        val options = RecordOptions(errorHandler = { error -> System.err.println("rrmobile: ${error.message}") })
        // Must be called on the thread that runs Compose: main() calls this from the composition.
        stop = RRMobile.record(options) { event, _ ->
            val line = event.toJson()
            synchronized(out) {
                out.write(line)
                out.write("\n")
                out.flush()
            }
            Recording.emitted(kindOf(event.type), event.timestamp, line.length)
        }
        return id
    }

    override fun stop(reset: Boolean) {
        stop?.invoke()
        stop = null
        writer?.let { out -> synchronized(out) { out.close() } }
        writer = null
        if (reset) recordingId = null
    }

    override fun export(): String? = file?.takeIf { it.exists() }?.path

    private fun kindOf(type: Int): String = when (type) {
        2 -> "full snapshot"
        3 -> "incremental"
        4 -> "meta"
        5 -> "custom"
        6 -> "plugin"
        8 -> "annotation"
        else -> "type $type"
    }
}
