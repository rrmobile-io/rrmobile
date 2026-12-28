package io.rrmobile.kmp.upload.internal

import io.ktor.util.GZipEncoder
import io.ktor.utils.io.ByteReadChannel
import io.ktor.utils.io.toByteArray
import kotlinx.coroutines.currentCoroutineContext

/**
 * Whether requests are compressed, from one `start` to the next (specs/api/uploader.md,
 * "Compressed requests"). [report] is called once, when the backend turns out not to read them.
 */
internal class Compression(
    wanted: Boolean,
    private val report: (Throwable) -> Unit,
) {
    private var on = wanted

    fun applies(bytes: Int): Boolean = on && bytes >= LEAST_BYTES

    /** The backend answered a compressed request with [status]. True when it is to be sent again uncompressed. */
    fun refused(status: Int): Boolean {
        if (status !in CANNOT_READ) return false
        if (on) {
            on = false
            report(IllegalStateException("The backend answered a compressed request with $status. Requests are sent uncompressed."))
        }
        return true
    }

    private companion object {
        /** A shorter body is sent as it is. */
        const val LEAST_BYTES = 1_024

        /** Bad Request and Unsupported Media Type. */
        val CANNOT_READ = setOf(400, 415)
    }
}

/** [text] in UTF-8, with gzip. The work is done on the caller's thread. */
internal suspend fun gzip(text: String): ByteArray =
    GZipEncoder.encode(ByteReadChannel(text.encodeToByteArray()), currentCoroutineContext()).toByteArray()
