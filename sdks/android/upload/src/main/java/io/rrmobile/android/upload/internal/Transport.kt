package io.rrmobile.android.upload.internal

import io.rrmobile.android.upload.UploadOptions
import okhttp3.Call
import okhttp3.Callback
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

/**
 * Sends one recording's events: over a WebSocket while it is open, otherwise by POST from a
 * queue in memory. The behavior is defined in specs/api/uploader.md, "Sending".
 *
 * Every method may be called from any thread. Nothing here blocks on the network.
 */
internal class Transport(
    client: OkHttpClient,
    private val options: UploadOptions,
    private val addresses: Addresses,
    private val timing: Timing,
    private val timer: ScheduledExecutorService,
    private val log: (message: String, error: Throwable?) -> Unit,
    /** The queue is full and events are being dropped. Called on the timer's thread. */
    private val onLoss: () -> Unit,
    /** The queue has been sent after a loss. Called on the timer's thread. */
    private val onRoom: () -> Unit,
) {
    private val socketClient = socketClient(client, options.allowedRedirects)
    private val postClient = postClient(client, options.allowedRedirects, options.requestTimeout)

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
    private var postWait = options.sendInterval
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
            if (oversized(item)) {
                postAlone(item)
                return
            }
            if (socket == null && !background) connect()
            if (usable() && drainToSocket() && socket?.send(item.json) == true) return
            if (queue.isNotEmpty() && !item.isRecordingMeta && queuedBytes + item.bytes > options.maxQueueBytes) {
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

    /** An event this large never goes over the WebSocket. */
    private fun oversized(item: Outgoing): Boolean = item.bytes > options.maxSocketMessageBytes

    private fun add(item: Outgoing) {
        queue.addLast(item)
        queuedBytes += item.bytes
    }

    /** True when the queue is empty afterwards. */
    private fun drainToSocket(): Boolean {
        val socket = socket ?: return false
        while (true) {
            val item = queue.peekFirst() ?: break
            if (oversized(item) || !socket.send(item.json)) return false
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
            if (batch.isNotEmpty() && size + separator + item.bytes > options.maxRequestBytes) break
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
            postWait = options.sendInterval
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
            putBack(batch)
            val most = maxOf(options.maxRetryInterval, options.sendInterval)
            postWait = if (postWait > most - postWait) most else postWait * 2
            if (look == null) lookIn(postWait)
        }
    }

    private fun putBack(items: List<Outgoing>) {
        for (item in items.asReversed()) {
            queue.addFirst(item)
            queuedBytes += item.bytes
        }
    }

    /** An event too large for the socket: a request of its own, at once. When that fails it waits in the queue. */
    private fun postAlone(item: Outgoing) {
        post(item.json).enqueue(
            object : Callback {
                override fun onResponse(
                    call: Call,
                    response: Response,
                ) {
                    response.use {
                        if (!it.isSuccessful) failedAlone(item, IOException("Bad response from POST: ${it.code} ${it.message}"))
                    }
                }

                override fun onFailure(
                    call: Call,
                    e: IOException,
                ) = failedAlone(item, e)
            },
        )
    }

    private fun failedAlone(
        item: Outgoing,
        error: IOException,
    ) {
        synchronized(lock) {
            log(if (closed) "Could not send an oversized event" else "Could not POST an oversized event; it will be sent again", error)
            if (closed) return
            putBack(listOf(item))
            if (look == null && !posting) lookIn(postWait)
        }
    }

    private fun post(body: String): Call =
        postClient.newCall(
            Request
                .Builder()
                .url(addresses.post)
                .header("Authorization", "Bearer ${options.publicApiKey}")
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
