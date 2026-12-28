package io.rrmobile.kmp.upload.internal

import io.ktor.client.HttpClient
import io.ktor.client.plugins.HttpTimeoutConfig
import io.ktor.client.plugins.timeout
import io.ktor.client.plugins.websocket.DefaultClientWebSocketSession
import io.ktor.client.plugins.websocket.webSocketSession
import io.ktor.client.request.header
import io.ktor.client.request.prepareRequest
import io.ktor.client.request.setBody
import io.ktor.client.request.url
import io.ktor.http.ContentType
import io.ktor.http.HttpHeaders
import io.ktor.http.HttpMethod
import io.ktor.http.URLBuilder
import io.ktor.http.Url
import io.ktor.http.content.OutgoingContent
import io.ktor.http.content.TextContent
import io.ktor.http.headersOf
import io.ktor.http.takeFrom
import io.ktor.websocket.CloseReason
import io.ktor.websocket.Frame
import io.ktor.websocket.close
import io.ktor.websocket.readText
import io.rrmobile.kmp.upload.AllowedRedirects
import kotlinx.coroutines.cancel

/** What a backend answered to a request. */
internal class Answer(
    val status: Int,
    val said: String,
)

/** An open WebSocket. */
internal interface Socket {
    /** Hands one text message to the socket. Throws when the socket is broken. */
    suspend fun send(text: String)

    /** The backend's next text message, or null when the socket is closed. */
    suspend fun receive(): String?

    /** Closes in order: what was handed to the socket goes out first. */
    suspend fun close()

    /** Gives the socket up at once. */
    fun cancel()
}

/** The network, as the transport uses it. Tests put a made-up one behind it. */
internal interface Network {
    /** Sends [body] as NDJSON, [compressed] with gzip or as it is, and returns the answer. Throws when there is none. */
    suspend fun post(
        address: String,
        publicApiKey: String,
        body: String,
        compressed: Boolean = false,
    ): Answer

    /** Opens a WebSocket. Throws when it does not open. */
    suspend fun open(address: String): Socket
}

/**
 * The network through Ktor's client. The client follows no redirect itself and stores no cookie:
 * redirects are followed here, by the rules of specs/api/uploader.md, "Redirects and cookies".
 */
internal class KtorNetwork(
    private val client: () -> HttpClient,
    private val redirects: AllowedRedirects,
) : Network {
    override suspend fun post(
        address: String,
        publicApiKey: String,
        body: String,
        compressed: Boolean,
    ): Answer {
        val asked = Url(address)
        var target = asked
        var method = HttpMethod.Post
        var content: OutgoingContent? = if (compressed) Gzipped(gzip(body)) else TextContent(body, NDJSON)
        // The key goes only to the scheme, host and port that were asked. A request that left
        // them does not carry it again, as in a browser.
        var withKey = publicApiKey.isNotEmpty()
        var followed = 0
        while (true) {
            val url = target
            val sends = content
            val (answer, location) =
                client()
                    .prepareRequest {
                        url(url)
                        this.method = method
                        // How long an answer may take is the option `requestTimeout`, whatever the client's own limits.
                        timeout {
                            connectTimeoutMillis = HttpTimeoutConfig.INFINITE_TIMEOUT_MS
                            socketTimeoutMillis = HttpTimeoutConfig.INFINITE_TIMEOUT_MS
                        }
                        if (withKey) header(HttpHeaders.Authorization, "Bearer $publicApiKey")
                        if (sends != null) setBody(sends)
                    }.execute { response ->
                        // The answer's body is not read: only its first line counts.
                        Answer(response.status.value, response.status.description) to response.headers[HttpHeaders.Location]
                    }
            if (answer.status !in REDIRECTS || location == null || redirects == AllowedRedirects.NONE ||
                followed++ >= MOST_REDIRECTS
            ) {
                return answer
            }
            val next =
                try {
                    URLBuilder().takeFrom(url).takeFrom(location).build()
                } catch (_: Throwable) {
                    return answer
                }
            // A redirect that is not followed is the answer, and it is not a success.
            if (!follows(asked, next, redirects)) return answer
            if (!sameOrigin(next, asked)) withKey = false
            if (answer.status != 307 && answer.status != 308) {
                // As a browser does: the request goes on as a GET, without its body.
                method = HttpMethod.Get
                content = null
            }
            target = next
        }
    }

    // The opening of the WebSocket follows no redirect: a backend that answers it with one does
    // not open a socket, and gets the events by POST (specs/platforms/kmp.md, "Uploader").
    override suspend fun open(address: String): Socket = KtorSocket(client().webSocketSession(address))

    /** Events that were compressed, with the header that says so. */
    private class Gzipped(
        private val packed: ByteArray,
    ) : OutgoingContent.ByteArrayContent() {
        override val contentType = NDJSON
        override val contentLength = packed.size.toLong()
        override val headers = headersOf(HttpHeaders.ContentEncoding, "gzip")

        override fun bytes() = packed
    }

    private class KtorSocket(
        private val session: DefaultClientWebSocketSession,
    ) : Socket {
        override suspend fun send(text: String) = session.send(Frame.Text(text))

        override suspend fun receive(): String? {
            while (true) {
                val frame = session.incoming.receiveCatching().getOrNull() ?: return null
                if (frame is Frame.Text) return frame.readText()
            }
        }

        override suspend fun close() = session.close(CloseReason(CloseReason.Codes.NORMAL, ""))

        override fun cancel() = session.cancel()
    }

    internal companion object {
        val NDJSON = ContentType("application", "x-ndjson")
        val REDIRECTS = setOf(300, 301, 302, 303, 307, 308)
        const val MOST_REDIRECTS = 20

        fun sameOrigin(
            a: Url,
            b: Url,
        ): Boolean = a.protocol.name == b.protocol.name && a.host.equals(b.host, ignoreCase = true) && a.port == b.port

        /** Whether a request for [asked] goes on to [to]. */
        fun follows(
            asked: Url,
            to: Url,
            redirects: AllowedRedirects,
        ): Boolean =
            when {
                to.protocol.name != "http" && to.protocol.name != "https" -> false
                redirects == AllowedRedirects.NONE -> false
                redirects == AllowedRedirects.SAME_HOST -> sameOrigin(to, asked)
                else -> true
            }
    }
}
