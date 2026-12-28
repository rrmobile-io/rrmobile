package io.rrmobile.android.upload

import io.rrmobile.android.Annotation
import io.rrmobile.android.Event
import io.rrmobile.android.RecordOptions
import io.rrmobile.android.upload.internal.Platform
import io.rrmobile.android.upload.internal.RecorderPort
import io.rrmobile.android.upload.internal.Timing
import io.rrmobile.android.upload.internal.Uploader
import mockwebserver3.Dispatcher
import mockwebserver3.MockResponse
import mockwebserver3.MockWebServer
import mockwebserver3.RecordedRequest
import okhttp3.OkHttpClient
import okhttp3.Response
import okhttp3.WebSocket
import okhttp3.WebSocketListener
import okio.Buffer
import okio.ByteString
import okio.GzipSource
import okio.buffer
import org.json.JSONObject
import org.junit.After
import org.junit.Before
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.Executors
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.TimeUnit

/**
 * A backend on this machine and a made-up recorder, for the tests of the uploader. They run on the
 * plain JVM.
 */
abstract class UploaderHarness {
    /** One request to the POST address. */
    internal class Post(
        val path: String,
        val authorization: String?,
        val contentType: String?,
        val body: String,
        val cookie: String? = null,
        val encoding: String? = null,
        /** How many bytes the body had on its way. */
        val sent: Int = body.toByteArray().size,
    ) {
        val lines: List<JSONObject> get() = body.split("\n").map(::JSONObject)
    }

    internal val server = MockWebServer()
    internal val posts = LinkedBlockingQueue<Post>()
    internal val messages = LinkedBlockingQueue<String>()
    internal val upgrades = CopyOnWriteArrayList<String>()
    internal val closedSockets = LinkedBlockingQueue<Int>()

    @Volatile internal var acceptSocket = false

    @Volatile internal var postCode = 200

    /** The answer to a compressed POST, when it is another one. */
    @Volatile internal var compressedPostCode: Int? = null

    /** How long the backend takes to answer a POST, in milliseconds. */
    @Volatile internal var postDelay = 0L

    /** Where a POST is sent on, with a 307, unless it already came to `/moved`. */
    @Volatile internal var redirectPostsTo: String? = null

    /** Where the opening of a WebSocket is sent on, with a 307, unless it already came to `/moved`. */
    @Volatile internal var redirectSocketsTo: String? = null

    @Volatile internal var serverSocket: WebSocket? = null

    internal val errors = CopyOnWriteArrayList<Throwable>()
    internal val emitted = CopyOnWriteArrayList<Pair<Event, Long?>>()
    internal val timer = Executors.newSingleThreadScheduledExecutor()
    internal val client = OkHttpClient()

    @Volatile internal var clock = 1_000L

    internal inner class MadeUpRecorder : RecorderPort {
        @Volatile var emit: ((Event, Boolean) -> Unit)? = null
        val snapshotsAsked = LinkedBlockingQueue<Unit>()
        val added = CopyOnWriteArrayList<String>()
        var starts = 0

        override fun record(
            options: RecordOptions,
            emit: (event: Event, isCheckout: Boolean) -> Unit,
        ): () -> Unit {
            starts++
            this.emit = emit
            return { if (this.emit === emit) this.emit = null }
        }

        override fun addCustomEvent(
            tag: String,
            payload: Any?,
        ) {
            added += tag
            emit?.invoke(Event(5, linkedMapOf("tag" to tag, "payload" to payload), clock), false)
        }

        override fun addAnnotation(annotation: Annotation) {
            added += "annotation"
        }

        override fun takeFullSnapshot() {
            snapshotsAsked += Unit
        }

        fun send(
            event: Event,
            isCheckout: Boolean = false,
        ) = emit!!.invoke(event, isCheckout)
    }

    internal val recorder = MadeUpRecorder()

    internal val platform =
        Platform("com.example.app", { "en-US" }) {
            linkedMapOf(
                "visitor" to "visitor-1",
                "timezone" to "Europe/Berlin",
                "screenWidth" to 412,
                "screenHeight" to 915,
                "devicePixelRatio" to 2.625,
            )
        }

    @Before
    fun startServer() {
        server.dispatcher =
            object : Dispatcher() {
                override fun dispatch(request: RecordedRequest): MockResponse =
                    if (request.method == "GET") answerToUpgrade(request) else answerToPost(request)
            }
        server.start()
    }

    private fun redirect(target: String): MockResponse =
        MockResponse
            .Builder()
            .code(307)
            .addHeader("Location", target)
            .build()

    private fun answerToUpgrade(request: RecordedRequest): MockResponse {
        upgrades += request.target
        val target = redirectSocketsTo
        return when {
            target != null && !request.target.startsWith("/moved") -> redirect(target)
            acceptSocket -> MockResponse.Builder().webSocketUpgrade(socketListener).build()
            else -> MockResponse.Builder().code(404).build()
        }
    }

    private fun answerToPost(request: RecordedRequest): MockResponse {
        val target = redirectPostsTo
        if (target != null && request.url.encodedPath != "/moved") return redirect(target)
        // Read before a test can see the request, and change what the next one gets.
        val encoding = request.headers["Content-Encoding"]
        val code = compressedPostCode?.takeIf { encoding != null } ?: postCode
        val sent = request.body ?: ByteString.EMPTY
        val body = if (encoding == "gzip") GzipSource(Buffer().write(sent)).buffer().readByteString() else sent
        posts +=
            Post(
                request.url.encodedPath,
                request.headers["Authorization"],
                request.headers["Content-Type"],
                body.utf8(),
                request.headers["Cookie"],
                encoding,
                sent.size,
            )
        // Every answer sets a cookie. The uploader keeps none.
        return MockResponse
            .Builder()
            .code(code)
            .headersDelay(postDelay, TimeUnit.MILLISECONDS)
            .addHeader("Set-Cookie", "sid=abc123; Path=/")
            .body("{\"ok\":true}")
            .build()
    }

    private val socketListener =
        object : WebSocketListener() {
            override fun onOpen(
                webSocket: WebSocket,
                response: Response,
            ) {
                serverSocket = webSocket
            }

            override fun onMessage(
                webSocket: WebSocket,
                text: String,
            ) {
                messages += text
            }

            override fun onClosing(
                webSocket: WebSocket,
                code: Int,
                reason: String,
            ) {
                closedSockets += code
                webSocket.close(1000, null)
            }
        }

    @After
    fun stopServer() {
        timer.shutdownNow()
        client.dispatcher.executorService.shutdownNow()
        client.connectionPool.evictAll()
        server.close()
    }

    internal fun uploader(leastWait: Long = 1) =
        Uploader(recorder, { client }, timer, Timing(leastWait, reconnectFirst = 50), { clock }, { _, _ -> })

    internal fun options(
        serverUrl: String = "http://${server.hostName}:${server.port}/recordings/{recordingId}/events/ws",
        meta: Map<String, Any> = emptyMap(),
        sessionTimeout: Long = 30 * 60 * 1000L,
        maxQueueBytes: Long = 10_000_000,
        includePii: Boolean = false,
        allowedRedirects: AllowedRedirects = AllowedRedirects.ANY,
        sendInterval: Long = 100,
        maxRetryInterval: Long = 400,
        requestTimeout: Long = 2_000,
        maxRequestBytes: Long = 65_000,
        maxSocketMessageBytes: Long = 1_000_000,
        compressRequests: Boolean = false,
    ) = UploadOptions(serverUrl = serverUrl, publicApiKey = "key_1") {
        this.allowedRedirects = allowedRedirects
        this.meta = meta
        this.sessionTimeout = sessionTimeout
        this.maxQueueBytes = maxQueueBytes
        this.sendInterval = sendInterval
        this.maxRetryInterval = maxRetryInterval
        this.requestTimeout = requestTimeout
        this.maxRequestBytes = maxRequestBytes
        this.maxSocketMessageBytes = maxSocketMessageBytes
        this.compressRequests = compressRequests
        record =
            RecordOptions {
                errorHandler = { errors += it }
                this.includePii = includePii
            }
        this.emit = { event, _, sequenceId -> emitted += event to sequenceId }
    }

    internal fun meta(timestamp: Long) = Event(4, linkedMapOf("width" to 412, "height" to 915), timestamp)

    internal fun snapshot(
        timestamp: Long,
        filler: String = "",
    ) = Event(2, linkedMapOf("node" to linkedMapOf("id" to 1, "text" to filler)), timestamp)

    internal fun change(
        timestamp: Long,
        filler: String = "",
    ) = Event(3, linkedMapOf("source" to 0, "text" to filler), timestamp)

    internal fun lifecycle(
        state: String,
        timestamp: Long,
    ) = Event(6, linkedMapOf("plugin" to "rrmobile/lifecycle@1", "payload" to linkedMapOf("state" to state)), timestamp)

    /** Waits for [count] events by POST and returns them with the path they were sent to. */
    internal fun posted(count: Int): List<Pair<String, JSONObject>> {
        val lines = ArrayList<Pair<String, JSONObject>>()
        while (lines.size < count) {
            val post =
                posts.poll(5, TimeUnit.SECONDS) ?: error("Only ${lines.size} of $count events arrived by POST: ${lines.map { it.second }}")
            if (post.body.isNotEmpty()) for (line in post.lines) lines += post.path to line
        }
        return lines
    }

    internal fun message(): JSONObject = JSONObject(messages.poll(5, TimeUnit.SECONDS) ?: error("No WebSocket message arrived"))

    internal fun JSONObject.tag(): String? = optJSONObject("data")?.optString("tag", null)

    internal fun JSONObject.sequenceId(): Long? = if (has("sequenceId")) getLong("sequenceId") else null

    internal fun String.recordingId(): String = split("/")[2]
}
