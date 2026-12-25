package io.rrmobile.kmp.upload.internal

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.currentCoroutineContext
import kotlinx.coroutines.delay
import kotlinx.coroutines.ensureActive
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import kotlinx.coroutines.withTimeoutOrNull

/**
 * Sends one recording's events: over a WebSocket while it is open, otherwise by POST from a
 * queue in memory. The behavior is defined in specs/api/uploader.md, "Sending".
 *
 * Everything here runs on the one thread of [scope], so there is no lock. An event leaves the
 * queue when the socket has taken it or a request for it was made, and nothing takes from the
 * queue while one of the two is under way.
 */
internal class Transport(
    private val scope: CoroutineScope,
    private val network: Network,
    private val addresses: Addresses,
    private val publicApiKey: String,
    private val maxQueueBytes: Long,
    private val timing: Timing,
    private val log: (message: String) -> Unit,
    /** The queue is full and events are being dropped. */
    private val onLoss: () -> Unit,
    /** The queue has been sent after a loss. */
    private val onRoom: () -> Unit,
) {
    /** One try to have a socket: from the start of its opening until it is lost or given up. */
    private class Link {
        var socket: Socket? = null
    }

    private val queue = ArrayDeque<Outgoing>()
    private var queuedBytes = 0L
    private var link: Link? = null
    private var linkJob: Job? = null

    /** The backend answered with an error. Nothing more goes over a socket until the app returns from the background. */
    private var rejected = false
    private var failures = 0
    private var reconnect: Job? = null

    /** The socket is taking events from the queue. */
    private var pumping = false
    private var posting = false
    private var postWait = timing.postEvery
    private var look: Job? = null

    /** The queue is to be sent now, not at the next look. */
    private var urgent = false
    private var background = false
    private var closed = false
    private var dropping = false

    /** [onRoom] was called for the current loss. */
    private var askedForRoom = false

    fun send(item: Outgoing) {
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
        if (link == null && reconnect == null && !background) connect()
        if (queue.isNotEmpty() && !item.isRecordingMeta && queuedBytes + item.bytes > maxQueueBytes) {
            dropping = true
            askedForRoom = false
            onLoss()
            return
        }
        add(item)
        step()
    }

    /** The app went to the background: send what waits, and hold no socket. */
    fun background() {
        if (closed) return
        background = true
        reconnect?.cancel()
        reconnect = null
        step(atOnce = true)
        // A backend that refused the socket is tried again when the app returns.
        rejected = false
    }

    /** The app returned. The socket is opened by the next event. */
    fun foreground() {
        background = false
    }

    /**
     * Ends this transport. With [closing], that event is sent last and what the queue still
     * holds is sent once. Without it the queue is thrown away: the recorder never emitted.
     */
    fun close(closing: Outgoing?) {
        if (closed) return
        closed = true
        look?.cancel()
        look = null
        reconnect?.cancel()
        reconnect = null
        if (closing == null) {
            queue.clear()
            queuedBytes = 0
        } else {
            add(closing)
        }
        step(atOnce = true)
    }

    private fun usable(): Boolean = link?.socket != null && !rejected

    private fun add(item: Outgoing) {
        queue.addLast(item)
        queuedBytes += item.bytes
    }

    /** Moves the queue on: to the socket when there is one, otherwise by POST, now or at the next look. */
    private fun step(atOnce: Boolean = false) {
        if (atOnce) urgent = true
        if (pumping || posting) return
        if (queue.isEmpty()) {
            urgent = false
            if (closed || background) dropSocket()
            return
        }
        if (usable()) {
            pump()
            return
        }
        if (closed || background) dropSocket()
        if (urgent || closed) {
            urgent = false
            look?.cancel()
            look = null
            postNext()
        } else if (look == null) {
            look =
                scope.launch {
                    delay(postWait)
                    look = null
                    step(atOnce = true)
                }
        }
    }

    /** The queue is empty because it was sent. */
    private fun sent() {
        if (dropping && !askedForRoom && !closed) {
            askedForRoom = true
            onRoom()
        }
    }

    private fun connect() {
        val mine = Link()
        link = mine
        linkJob =
            scope.launch {
                val socket =
                    try {
                        network.open(addresses.socket)
                    } catch (error: Throwable) {
                        currentCoroutineContext().ensureActive()
                        // One line for a row of failures: the socket is tried again for as long as the app runs.
                        if (failures == 0) say("Could not open the WebSocket; sending by POST meanwhile: ${describe(error)}")
                        lost(mine)
                        return@launch
                    }
                if (link !== mine) {
                    socket.cancel()
                    return@launch
                }
                mine.socket = socket
                failures = 0
                step()
                while (true) {
                    val text =
                        try {
                            socket.receive()
                        } catch (error: Throwable) {
                            currentCoroutineContext().ensureActive()
                            null
                        } ?: break
                    if (refuses(text)) {
                        say("The backend refused the WebSocket; sending by POST instead: ${text.take(SAID)}")
                        if (link === mine) {
                            rejected = true
                            step()
                        }
                    }
                }
                lost(mine)
            }
    }

    /** The socket failed or the backend closed it. Opens it again after a wait that doubles. */
    private fun lost(mine: Link) {
        if (link !== mine) return
        mine.socket?.cancel()
        link = null
        linkJob = null
        if (!closed && !background) {
            val wait = timing.reconnectFirst shl minOf(failures, timing.reconnectDoublings)
            failures++
            reconnect =
                scope.launch {
                    delay(wait)
                    reconnect = null
                    if (!closed && !background && link == null) connect()
                }
        }
        // What was waiting for the socket goes by POST in the meantime.
        step()
    }

    private fun dropSocket() {
        val mine = link ?: return
        val job = linkJob
        link = null
        linkJob = null
        job?.cancel()
        val socket = mine.socket ?: return
        // Messages already handed to an open socket go out before it closes.
        scope.launch {
            try {
                socket.close()
            } catch (_: Throwable) {
                socket.cancel()
            }
        }
    }

    /** Hands the queue to the socket, one event after the other. */
    private fun pump() {
        val mine = link ?: return
        val socket = mine.socket ?: return
        pumping = true
        scope.launch {
            var broken = false
            try {
                while (link === mine && usable()) {
                    val item = queue.firstOrNull() ?: break
                    socket.send(item.json)
                    if (queue.firstOrNull() === item) {
                        queue.removeFirst()
                        queuedBytes -= item.bytes
                    }
                }
            } catch (_: Throwable) {
                broken = true
            }
            pumping = false
            if (!currentCoroutineContext().isActive) return@launch
            if (broken) {
                lost(mine)
            } else {
                if (queue.isEmpty()) sent()
                step()
            }
        }
    }

    /** Sends the front of the queue in one request, and the rest in the requests after it. */
    private fun postNext() {
        val batch = ArrayList<Outgoing>()
        var size = 0
        while (true) {
            val item = queue.firstOrNull() ?: break
            val separator = if (batch.isEmpty()) 0 else 1
            if (batch.isNotEmpty() && size + separator + item.bytes > timing.batchBytes) break
            batch += queue.removeFirst()
            queuedBytes -= item.bytes
            size += separator + item.bytes
        }
        if (batch.isEmpty()) return
        posting = true
        scope.launch {
            val failure = post(batch.joinToString("\n") { it.json })
            posting = false
            if (failure == null) {
                postWait = timing.postEvery
                if (queue.isEmpty()) sent()
                step(atOnce = queue.isNotEmpty())
                return@launch
            }
            if (closed) {
                // After stop there is one attempt only.
                say("Could not send the last events: $failure")
                queue.clear()
                queuedBytes = 0
            } else {
                say("Could not POST events; they will be sent again: $failure")
                for (item in batch.asReversed()) {
                    queue.addFirst(item)
                    queuedBytes += item.bytes
                }
                postWait = minOf(postWait * 2, timing.postEveryMax)
                urgent = false
            }
            step()
        }
    }

    /** An event too large for the socket: one request, one attempt. */
    private fun postAlone(item: Outgoing) {
        scope.launch {
            post(item.json)?.let { say("Could not POST an oversized event: $it") }
        }
    }

    /** Null when the backend accepted [body]; otherwise what went wrong. */
    private suspend fun post(body: String): String? =
        try {
            val answer = withTimeoutOrNull(timing.postTimeout) { network.post(addresses.post, publicApiKey, body) }
            when {
                answer == null -> "no answer in ${timing.postTimeout} ms"
                answer.status in 200..299 -> null
                else -> "${answer.status} ${answer.said.take(SAID)}"
            }
        } catch (error: Throwable) {
            currentCoroutineContext().ensureActive()
            describe(error)
        }

    private fun describe(error: Throwable): String = "${error::class.simpleName}: ${error.message.orEmpty().take(SAID)}"

    /**
     * One line for the log, without the key and without what could break the line. The key is
     * taken out as it is and as an address carries it: an error can quote the socket's address.
     */
    private fun say(message: String) {
        var text = TOKEN.replace(message, "token=<key>")
        if (publicApiKey.isNotEmpty()) text = text.replace(publicApiKey, "<key>")
        log(text.map { if (it < ' ' || it in '\u007f'..'\u009f') ' ' else it }.joinToString(""))
    }

    private companion object {
        /** How much of what a backend said goes to the log. */
        const val SAID = 200

        val TOKEN = Regex("token=[^&\\s\\]\\[,)\"']*")
    }
}
