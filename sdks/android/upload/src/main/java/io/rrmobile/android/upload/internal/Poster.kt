package io.rrmobile.android.upload.internal

import io.rrmobile.android.upload.UploadOptions
import okhttp3.Call
import okhttp3.Callback
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody
import okhttp3.RequestBody.Companion.toRequestBody
import okhttp3.Response
import okio.Buffer
import okio.BufferedSink
import okio.GzipSink
import okio.buffer
import java.io.IOException
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Whether requests are compressed, from one `start` to the next (specs/api/uploader.md,
 * "Compressed requests"). [report] is called once, when the backend turns out not to read them.
 */
internal class Compression(
    wanted: Boolean,
    private val report: (Throwable) -> Unit,
) {
    private val on = AtomicBoolean(wanted)

    fun applies(bytes: Int): Boolean = bytes >= LEAST_BYTES && on.get()

    /** The backend answered a compressed request with [status]. True when it is to be sent again uncompressed. */
    fun refused(status: Int): Boolean {
        if (status !in CANNOT_READ) return false
        if (on.getAndSet(false)) {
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

/** Sends the requests of one recording. Nothing here blocks on the network. */
internal class Poster(
    client: OkHttpClient,
    private val options: UploadOptions,
    private val addresses: Addresses,
    private val compression: Compression,
) {
    private val client = postClient(client, options.allowedRedirects, options.requestTimeout)

    /** Sends [events] in one request. [done] gets what went wrong, or null, on a thread of the network's own. */
    fun send(
        events: List<Outgoing>,
        done: (IOException?) -> Unit,
    ) {
        val plain = events.joinToString("\n") { it.json }.toRequestBody(NDJSON)
        if (!compression.applies(plain.contentLength().toInt())) {
            send(plain, compressed = false, done)
            return
        }
        send(Gzipped(plain), compressed = true) { failure ->
            // A backend that does not read gzip gets the same events again at once.
            if (failure is BadResponse && compression.refused(failure.status)) {
                send(plain, compressed = false, done)
            } else {
                done(failure)
            }
        }
    }

    private fun send(
        body: RequestBody,
        compressed: Boolean,
        done: (IOException?) -> Unit,
    ) {
        val request =
            Request
                .Builder()
                .url(addresses.post)
                .header("Authorization", "Bearer ${options.publicApiKey}")
                .apply { if (compressed) header("Content-Encoding", "gzip") }
                .post(body)
                .build()
        client.newCall(request).enqueue(
            object : Callback {
                override fun onResponse(
                    call: Call,
                    response: Response,
                ) = done(response.use { if (it.isSuccessful) null else BadResponse(it.code, it.message) })

                override fun onFailure(
                    call: Call,
                    e: IOException,
                ) = done(e)
            },
        )
    }

    private class BadResponse(
        val status: Int,
        said: String,
    ) : IOException("Bad response from POST: $status $said")

    /** [plain] with gzip. OkHttp asks for it on its own thread, so that is where the work is done. */
    private class Gzipped(
        private val plain: RequestBody,
    ) : RequestBody() {
        private val packed by lazy {
            Buffer().also { packed -> GzipSink(packed).buffer().use(plain::writeTo) }.readByteString()
        }

        override fun contentType() = plain.contentType()

        override fun contentLength() = packed.size.toLong()

        override fun writeTo(sink: BufferedSink) {
            sink.write(packed)
        }
    }

    private companion object {
        val NDJSON = "application/x-ndjson".toMediaType()
    }
}
