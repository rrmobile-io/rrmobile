package io.rrmobile.android.upload.internal

import io.rrmobile.android.upload.AllowedRedirects
import okhttp3.Call
import okhttp3.Callback
import okhttp3.HttpUrl
import okhttp3.Interceptor
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import okhttp3.Response
import okhttp3.WebSocket
import okhttp3.WebSocketListener
import org.json.JSONObject
import java.io.IOException
import java.util.ArrayDeque
import java.util.concurrent.ScheduledExecutorService
import java.util.concurrent.ScheduledFuture
import java.util.concurrent.TimeUnit
import kotlin.random.Random

/**
 * Lets OkHttp follow a redirect only to the scheme, host and port that were asked. For any other it
 * takes the `Location` header away, so the redirect itself is the answer, which is not a success.
 */
internal object SameHostRedirects : Interceptor {
    override fun intercept(chain: Interceptor.Chain): Response {
        val request = chain.request()
        val response = chain.proceed(request)
        if (!response.isRedirect) return response
        val target = response.header("Location")?.let { request.url.resolve(it) }
        return if (same(request.url, target)) response else response.newBuilder().removeHeader("Location").build()
    }

    fun same(
        asked: HttpUrl,
        target: HttpUrl?,
    ): Boolean = target != null && target.scheme == asked.scheme && target.host == asked.host && target.port == asked.port
}

/**
 * The same rule for the opening of a WebSocket. OkHttp runs no network interceptor there, so this
 * one follows a redirect to the same host itself, on a client that follows none.
 */
internal object SameHostSocketRedirects : Interceptor {
    private const val MOST = 20

    override fun intercept(chain: Interceptor.Chain): Response {
        var request = chain.request()
        var response = chain.proceed(request)
        var followed = 0
        while (response.isRedirect && followed++ < MOST) {
            val target = response.header("Location")?.let { request.url.resolve(it) }
            if (target == null || !SameHostRedirects.same(request.url, target)) break
            response.close()
            request = request.newBuilder().url(target).build()
            response = chain.proceed(request)
        }
        return response
    }
}

/** The numbers of specs/api/uploader.md, "Sending". They are rrweb's; tests use shorter times. */
internal class Timing(
    /** How long an event waits in the queue before the queue is looked at. */
    val postEvery: Long = 5_000,
    /** The longest wait after requests that failed. */
    val postEveryMax: Long = 60_000,
    /** A request that has no answer after this long has failed. */
    val postTimeout: Long = 30_000,
    /** The first wait before the WebSocket is opened again. */
    val reconnectFirst: Long = 500 + Random.nextLong(1001),
    /** The wait doubles this many times at most. */
    val reconnectDoublings: Int = 6,
    /** The most one request carries, unless a single event is larger. */
    val batchBytes: Int = 65_000,
    /** An event with more characters than this never goes over the WebSocket. */
    val socketLimit: Int = 1_000_000,
)

/** One event on its way to the backend. */
internal class Outgoing(
    val json: String,
    /** A `recording-meta` event. It is never dropped. */
    val isRecordingMeta: Boolean = false,
    /** A meta event. A checkout starts with one, so sending can carry on from it after a gap. */
    val isMeta: Boolean = false,
) {
    val bytes: Int = utf8Length(json)

    private companion object {
        fun utf8Length(text: String): Int {
            var count = 0
            var i = 0
            while (i < text.length) {
                val c = text[i]
                when {
                    c.code < 0x80 -> {
                        count += 1
                    }

                    c.code < 0x800 -> {
                        count += 2
                    }

                    Character.isHighSurrogate(c) && i + 1 < text.length -> {
                        count += 4
                        i++
                    }

                    else -> {
                        count += 3
                    }
                }
                i++
            }
            return count
        }
    }
}

/**
 * Sends one recording's events: over a WebSocket while it is open, otherwise by POST from a
 * queue in memory. The behavior is defined in specs/api/uploader.md, "Sending".
 *
 * Every method may be called from any thread. Nothing here blocks on the network.
 */
internal class Transport(
    client: OkHttpClient,
    redirects: AllowedRedirects,
    private val addresses: Addresses,
    private val publicApiKey: String,
    private val maxQueueBytes: Long,
    private val timing: Timing,
    private val timer: ScheduledExecutorService,
    private val log: (message: String, error: Throwable?) -> Unit,
    /** The queue is full and events are being dropped. Called on the timer's thread. */
    private val onLoss: () -> Unit,
    /** The queue has been sent after a loss. Called on the timer's thread. */
    private val onRoom: () -> Unit,
) {
    private val socketClient =
        when (redirects) {
            AllowedRedirects.ANY -> {
                client
            }

            AllowedRedirects.NONE -> {
                client
                    .newBuilder()
                    .followRedirects(false)
                    .followSslRedirects(false)
                    .build()
            }

            AllowedRedirects.SAME_HOST -> {
                client
                    .newBuilder()
                    .followRedirects(false)
                    .followSslRedirects(false)
                    .addInterceptor(SameHostSocketRedirects)
                    .build()
            }
        }
    private val postClient =
        client
            .newBuilder()
            .callTimeout(timing.postTimeout, TimeUnit.MILLISECONDS)
            .apply {
                when (redirects) {
                    AllowedRedirects.ANY -> Unit
                    AllowedRedirects.NONE -> followRedirects(false).followSslRedirects(false)
                    AllowedRedirects.SAME_HOST -> addNetworkInterceptor(SameHostRedirects)
                }
            }.build()

    private val lock = Any()
    private val queue = ArrayDeque<Outgoing>()
    private var queuedBytes = 0L

    private var socket: WebSocket? = null
    private var open = false

    /** The backend answered with an error. Nothing more goes over the socket until the app returns from the background. */
    private var rejected = false
    private var failures = 0
    private var reconnect: ScheduledFuture<*>? = null

    private var posting = false
    private var postWait = timing.postEvery
    private var look: ScheduledFuture<*>? = null

    private var background = false
    private var closed = false
    private var dropping = false

    /** [onRoom] was called for the current loss. */
    private var askedForRoom = false

    fun send(item: Outgoing) {
        synchronized(lock) {
            if (closed) return
            if (dropping) {
                if (item.isMeta) {
                    dropping = false
                } else if (!item.isRecordingMeta) {
                    return
                }
            }
            if (item.json.length > timing.socketLimit) {
                postAlone(item)
                return
            }
            if (socket == null && !background) connect()
            if (usable() && drainToSocket() && socket?.send(item.json) == true) return
            if (queue.isNotEmpty() && !item.isRecordingMeta && queuedBytes + item.bytes > maxQueueBytes) {
                dropping = true
                askedForRoom = false
                timer.execute(onLoss)
                return
            }
            add(item)
            if (look == null && !posting) lookIn(postWait)
        }
    }

    /** The app went to the background: send what waits, and hold no socket. */
    fun background() {
        synchronized(lock) {
            if (closed) return
            background = true
            reconnect?.cancel(false)
            reconnect = null
            if (usable()) drainToSocket()
            dropSocket()
            rejected = false
            if (queue.isNotEmpty() && !posting) {
                look?.cancel(false)
                look = null
                postNext()
            }
        }
    }

    /** The app returned. The socket is opened by the next event. */
    fun foreground() {
        synchronized(lock) { background = false }
    }

    /**
     * Ends this transport. With [closing], that event is sent last and what the queue still
     * holds is sent once. Without it the queue is thrown away: the recorder never emitted.
     */
    fun close(closing: Outgoing?) {
        synchronized(lock) {
            if (closed) return
            closed = true
            look?.cancel(false)
            reconnect?.cancel(false)
            if (closing == null) {
                queue.clear()
                queuedBytes = 0
            } else if (!(usable() && drainToSocket() && socket?.send(closing.json) == true)) {
                add(closing)
            }
            dropSocket()
            if (queue.isNotEmpty() && !posting) postNext()
        }
    }

    // Everything below runs with the lock held.

    private fun usable(): Boolean = open && !rejected && socket != null

    private fun add(item: Outgoing) {
        queue.addLast(item)
        queuedBytes += item.bytes
    }

    /** True when the queue is empty afterwards. */
    private fun drainToSocket(): Boolean {
        val socket = socket ?: return false
        while (true) {
            val item = queue.peekFirst() ?: break
            if (!socket.send(item.json)) return false
            queue.removeFirst()
            queuedBytes -= item.bytes
        }
        sent()
        return true
    }

    /** The queue is empty because it was sent. */
    private fun sent() {
        if (dropping && !askedForRoom && !closed) {
            askedForRoom = true
            timer.execute(onRoom)
        }
    }

    private fun dropSocket() {
        // Messages already handed to an open socket go out before it closes.
        if (open) socket?.close(NORMAL_CLOSURE, null) else socket?.cancel()
        socket = null
        open = false
    }

    private fun connect() {
        socket = socketClient.newWebSocket(Request.Builder().url(addresses.socket).build(), listener)
    }

    private fun lookIn(wait: Long) {
        look = timer.schedule(::lookNow, wait, TimeUnit.MILLISECONDS)
    }

    private fun lookNow() {
        synchronized(lock) {
            look = null
            if (closed || posting || queue.isEmpty()) return
            if (usable() && drainToSocket()) return
            postNext()
        }
    }

    /** Sends the front of the queue in one request, and the rest in the requests after it. */
    private fun postNext() {
        val batch = ArrayList<Outgoing>()
        var size = 0
        while (true) {
            val item = queue.peekFirst() ?: break
            val separator = if (batch.isEmpty()) 0 else 1
            if (batch.isNotEmpty() && size + separator + item.bytes >= timing.batchBytes) break
            batch += queue.removeFirst()
            queuedBytes -= item.bytes
            size += separator + item.bytes
        }
        if (batch.isEmpty()) return
        posting = true
        post(batch.joinToString("\n") { it.json }).enqueue(
            object : Callback {
                override fun onResponse(
                    call: Call,
                    response: Response,
                ) {
                    val failure =
                        response.use { if (it.isSuccessful) null else IOException("Bad response from POST: ${it.code} ${it.message}") }
                    if (failure == null) posted() else failed(batch, failure)
                }

                override fun onFailure(
                    call: Call,
                    e: IOException,
                ) = failed(batch, e)
            },
        )
    }

    private fun posted() {
        synchronized(lock) {
            posting = false
            postWait = timing.postEvery
            when {
                queue.isEmpty() -> sent()
                closed || !(usable() && drainToSocket()) -> postNext()
            }
        }
    }

    private fun failed(
        batch: List<Outgoing>,
        error: IOException,
    ) {
        synchronized(lock) {
            posting = false
            log(if (closed) "Could not send the last events" else "Could not POST events; they will be sent again", error)
            // After stop there is one attempt only.
            if (closed) return
            for (item in batch.asReversed()) {
                queue.addFirst(item)
                queuedBytes += item.bytes
            }
            postWait = minOf(postWait * 2, timing.postEveryMax)
            if (look == null) lookIn(postWait)
        }
    }

    /** An event too large for the socket: one request, one attempt. */
    private fun postAlone(item: Outgoing) {
        post(item.json).enqueue(
            object : Callback {
                override fun onResponse(
                    call: Call,
                    response: Response,
                ) {
                    response.use { if (!it.isSuccessful) log("Could not POST an oversized event: ${it.code} ${it.message}", null) }
                }

                override fun onFailure(
                    call: Call,
                    e: IOException,
                ) = log("Could not POST an oversized event", e)
            },
        )
    }

    private fun post(body: String): Call =
        postClient.newCall(
            Request
                .Builder()
                .url(addresses.post)
                .header("Authorization", "Bearer $publicApiKey")
                .post(body.toRequestBody(NDJSON))
                .build(),
        )

    private val listener =
        object : WebSocketListener() {
            override fun onOpen(
                webSocket: WebSocket,
                response: Response,
            ) {
                synchronized(lock) {
                    if (webSocket !== socket) return
                    open = true
                    failures = 0
                    if (!rejected) drainToSocket()
                }
            }

            override fun onMessage(
                webSocket: WebSocket,
                text: String,
            ) {
                val message =
                    try {
                        JSONObject(text)
                    } catch (_: Exception) {
                        return
                    }
                val type = message.opt("type")
                if (type == "error" || (type == "upstream-result" && message.opt("ok") != true)) {
                    log("The backend refused the WebSocket; sending by POST instead: $text", null)
                    synchronized(lock) { if (webSocket === socket) rejected = true }
                }
            }

            override fun onClosing(
                webSocket: WebSocket,
                code: Int,
                reason: String,
            ) {
                webSocket.close(NORMAL_CLOSURE, null)
            }

            override fun onClosed(
                webSocket: WebSocket,
                code: Int,
                reason: String,
            ) = lost(webSocket)

            override fun onFailure(
                webSocket: WebSocket,
                t: Throwable,
                response: Response?,
            ) {
                response?.close()
                lost(webSocket)
            }
        }

    /** The socket failed or the backend closed it. Opens it again after a wait that doubles. */
    private fun lost(webSocket: WebSocket) {
        synchronized(lock) {
            if (webSocket !== socket) return
            socket = null
            open = false
            if (closed || background) return
            val wait = timing.reconnectFirst shl minOf(failures, timing.reconnectDoublings)
            failures++
            reconnect =
                timer.schedule({
                    synchronized(lock) {
                        reconnect = null
                        if (!closed && !background && socket == null) connect()
                    }
                }, wait, TimeUnit.MILLISECONDS)
            // What was waiting for the socket goes by POST in the meantime.
            if (queue.isNotEmpty() && look == null && !posting) lookIn(postWait)
        }
    }

    private companion object {
        const val NORMAL_CLOSURE = 1000
        val NDJSON = "application/x-ndjson".toMediaType()
    }
}
