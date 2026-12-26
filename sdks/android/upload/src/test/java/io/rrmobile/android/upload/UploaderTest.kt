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
import org.json.JSONObject
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.Executors
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.TimeUnit

/** The uploader against a backend on this machine, with a made-up recorder. Runs on the plain JVM. */
class UploaderTest {
    /** One request to the POST address. */
    private class Post(
        val path: String,
        val authorization: String?,
        val contentType: String?,
        val body: String,
        val cookie: String? = null,
    ) {
        val lines: List<JSONObject> get() = body.split("\n").map(::JSONObject)
    }

    private val server = MockWebServer()
    private val posts = LinkedBlockingQueue<Post>()
    private val messages = LinkedBlockingQueue<String>()
    private val upgrades = CopyOnWriteArrayList<String>()
    private val closedSockets = LinkedBlockingQueue<Int>()

    @Volatile private var acceptSocket = false

    @Volatile private var postCode = 200

    /** Where a POST is sent on, with a 307, unless it already came to `/moved`. */
    @Volatile private var redirectPostsTo: String? = null

    /** Where the opening of a WebSocket is sent on, with a 307, unless it already came to `/moved`. */
    @Volatile private var redirectSocketsTo: String? = null

    @Volatile private var serverSocket: WebSocket? = null

    private val errors = CopyOnWriteArrayList<Throwable>()
    private val emitted = CopyOnWriteArrayList<Pair<Event, Long?>>()
    private val timer = Executors.newSingleThreadScheduledExecutor()
    private val client = OkHttpClient()

    @Volatile private var clock = 1_000L

    private val recorder =
        object : RecorderPort {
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

    private val platform =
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
                override fun dispatch(request: RecordedRequest): MockResponse {
                    if (request.method == "GET") {
                        upgrades += request.target
                        redirectSocketsTo?.let { target ->
                            if (!request.target.startsWith("/moved")) {
                                return MockResponse
                                    .Builder()
                                    .code(307)
                                    .addHeader("Location", target)
                                    .build()
                            }
                        }
                        if (!acceptSocket) return MockResponse.Builder().code(404).build()
                        return MockResponse
                            .Builder()
                            .webSocketUpgrade(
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
                                },
                            ).build()
                    }
                    redirectPostsTo?.let { target ->
                        if (request.url.encodedPath != "/moved") {
                            return MockResponse
                                .Builder()
                                .code(307)
                                .addHeader("Location", target)
                                .build()
                        }
                    }
                    posts +=
                        Post(
                            request.url.encodedPath,
                            request.headers["Authorization"],
                            request.headers["Content-Type"],
                            request.body?.utf8().orEmpty(),
                            request.headers["Cookie"],
                        )
                    // Every answer sets a cookie. The uploader keeps none.
                    return MockResponse
                        .Builder()
                        .code(postCode)
                        .addHeader("Set-Cookie", "sid=abc123; Path=/")
                        .body("{\"ok\":true}")
                        .build()
                }
            }
        server.start()
    }

    @After
    fun stopServer() {
        timer.shutdownNow()
        client.dispatcher.executorService.shutdownNow()
        client.connectionPool.evictAll()
        server.close()
    }

    private fun uploader(timing: Timing = Timing(postEvery = 100, postEveryMax = 400, postTimeout = 2_000, reconnectFirst = 50)) =
        Uploader(recorder, { client }, timer, timing, { clock }, { _, _ -> })

    private fun options(
        serverUrl: String = "http://${server.hostName}:${server.port}/recordings/{recordingId}/events/ws",
        meta: Map<String, Any> = emptyMap(),
        sessionTimeout: Long = 30 * 60 * 1000L,
        maxQueueBytes: Long = 10_000_000,
        includePii: Boolean = false,
        allowedRedirects: AllowedRedirects = AllowedRedirects.ANY,
    ) = UploadOptions(serverUrl = serverUrl, publicApiKey = "key_1") {
        this.allowedRedirects = allowedRedirects
        this.meta = meta
        this.sessionTimeout = sessionTimeout
        this.maxQueueBytes = maxQueueBytes
        record =
            RecordOptions {
                errorHandler = { errors += it }
                this.includePii = includePii
            }
        this.emit = { event, _, sequenceId -> emitted += event to sequenceId }
    }

    private fun meta(timestamp: Long) = Event(4, linkedMapOf("width" to 412, "height" to 915), timestamp)

    private fun snapshot(
        timestamp: Long,
        filler: String = "",
    ) = Event(2, linkedMapOf("node" to linkedMapOf("id" to 1, "text" to filler)), timestamp)

    private fun change(
        timestamp: Long,
        filler: String = "",
    ) = Event(3, linkedMapOf("source" to 0, "text" to filler), timestamp)

    private fun lifecycle(
        state: String,
        timestamp: Long,
    ) = Event(6, linkedMapOf("plugin" to "rrmobile/lifecycle@1", "payload" to linkedMapOf("state" to state)), timestamp)

    /** Waits for [count] events by POST and returns them with the path they were sent to. */
    private fun posted(count: Int): List<Pair<String, JSONObject>> {
        val lines = ArrayList<Pair<String, JSONObject>>()
        while (lines.size < count) {
            val post =
                posts.poll(5, TimeUnit.SECONDS) ?: error("Only ${lines.size} of $count events arrived by POST: ${lines.map { it.second }}")
            if (post.body.isNotEmpty()) for (line in post.lines) lines += post.path to line
        }
        return lines
    }

    private fun message(): JSONObject = JSONObject(messages.poll(5, TimeUnit.SECONDS) ?: error("No WebSocket message arrived"))

    private fun JSONObject.tag(): String? = optJSONObject("data")?.optString("tag", null)

    private fun JSONObject.sequenceId(): Long? = if (has("sequenceId")) getLong("sequenceId") else null

    private fun String.recordingId(): String = split("/")[2]

    @Test
    fun withoutAWebSocketEventsGoByPost() {
        val uploader = uploader()
        uploader.start(options(), platform)
        val id = uploader.getRecordingId()
        // Nothing is sent before the recorder emits.
        assertNull(posts.poll(300, TimeUnit.MILLISECONDS))
        assertTrue(upgrades.isEmpty())

        recorder.send(meta(1_000), true)
        recorder.send(snapshot(1_001), true)
        recorder.send(change(1_100))
        val lines = posted(4)

        assertEquals("/recordings/$id/events", lines[0].first)
        assertEquals("recording-meta", lines[0].second.tag())
        assertNull(lines[0].second.sequenceId())
        val payload = lines[0].second.getJSONObject("data").getJSONObject("payload")
        assertEquals("com.example.app", payload.getString("domain"))
        assertEquals(false, payload.getBoolean("includePii"))
        assertEquals(Uploader.VERSION, payload.getString("recordVersion"))
        assertEquals("wireframe", payload.getString("eventFormat"))
        assertFalse(payload.has("visitor"))
        assertFalse(payload.has("recordingId"))
        // The language is sent with and without includePii.
        assertEquals("en-US", payload.getString("language"))
        assertFalse(payload.has("timezone"))

        assertEquals(listOf(4, 2, 3), lines.drop(1).map { it.second.getInt("type") })
        assertEquals(listOf(0L, 1L, 2L), lines.drop(1).map { it.second.sequenceId() })
        assertEquals(1_100L, lines[3].second.getLong("timestamp"))

        // The socket was tried first, with the key as its token.
        assertEquals("/recordings/$id/events/ws?token=key_1", upgrades.first())
        assertEquals(listOf(0L, 1L, 2L), emitted.map { it.second })
        assertTrue(errors.isEmpty())
    }

    @Test
    fun aPostCarriesTheKeyAndNdjson() {
        uploader().start(options(), platform)
        recorder.send(meta(1_000))
        val post = posts.poll(5, TimeUnit.SECONDS)!!
        assertEquals("Bearer key_1", post.authorization)
        assertTrue(post.contentType!!.startsWith("application/x-ndjson"))
        assertEquals(2, post.lines.size)
    }

    @Test
    fun eventsStreamOverTheWebSocket() {
        acceptSocket = true
        uploader().start(options(), platform)
        recorder.send(meta(1_000))
        recorder.send(snapshot(1_001))
        recorder.send(change(1_100))

        assertEquals("recording-meta", message().tag())
        assertEquals(listOf(0L, 1L, 2L), List(3) { message().sequenceId() })
        // An open socket is the only route.
        assertNull(posts.poll(400, TimeUnit.MILLISECONDS))
    }

    @Test
    fun aSocketTheBackendRefusesIsLeftForPost() {
        acceptSocket = true
        uploader().start(options(), platform)
        recorder.send(meta(1_000))
        repeat(2) { message() }

        serverSocket!!.send("""{"type":"upstream-result","ok":false}""")
        Thread.sleep(300)
        recorder.send(change(1_200))

        assertEquals(1L, posted(1).single().second.sequenceId())
        assertNull(messages.poll(200, TimeUnit.MILLISECONDS))
    }

    @Test
    fun aSocketThatClosesIsOpenedAgain() {
        acceptSocket = true
        uploader().start(options(), platform)
        recorder.send(meta(1_000))
        repeat(2) { message() }

        serverSocket!!.close(1001, "going away")
        val deadline = System.currentTimeMillis() + 5_000
        while (upgrades.size < 2 && System.currentTimeMillis() < deadline) Thread.sleep(20)
        assertEquals(2, upgrades.size)

        Thread.sleep(200)
        recorder.send(change(1_300))
        assertEquals(1L, message().sequenceId())
    }

    @Test
    fun aFailedPostIsSentAgain() {
        postCode = 500
        uploader().start(options(), platform)
        recorder.send(meta(1_000))
        recorder.send(snapshot(1_001))

        val first = posts.poll(5, TimeUnit.SECONDS)!!
        postCode = 200
        recorder.send(change(1_100))
        var again = posts.poll(5, TimeUnit.SECONDS)!!
        // A request that was already on its way when the backend recovered may still have failed.
        while (!again.body.contains("\"sequenceId\":2")) again = posts.poll(5, TimeUnit.SECONDS)!!

        assertTrue(again.body.startsWith(first.body))
        assertEquals(listOf(null, 0L, 1L, 2L), again.lines.map { it.sequenceId() })
        assertNull(posts.poll(500, TimeUnit.MILLISECONDS))
    }

    @Test
    fun oneRequestCarriesALimitedNumberOfBytes() {
        val uploader = uploader(Timing(postEvery = 200, postEveryMax = 400, postTimeout = 2_000, reconnectFirst = 50, batchBytes = 400))
        uploader.start(options(), platform)
        recorder.send(meta(1_000))
        repeat(8) { recorder.send(change(1_100L + it, filler = "x".repeat(60))) }
        // Larger than a request may be: it travels alone.
        recorder.send(snapshot(1_200, filler = "y".repeat(600)))
        recorder.send(change(1_300))

        val bodies = ArrayList<Post>()
        while (bodies.sumOf { it.lines.size } < 12) bodies += posts.poll(5, TimeUnit.SECONDS)!!

        assertTrue(bodies.size > 3)
        assertEquals(listOf(null) + (0L..10L).toList(), bodies.flatMap { it.lines }.map { it.sequenceId() })
        for (post in bodies) assertTrue(post.body.toByteArray().size < 400 || post.lines.size == 1)
        assertEquals(1, bodies.single { it.body.contains("yyyy") }.lines.size)
    }

    @Test
    fun anOversizedEventNeverUsesTheSocket() {
        acceptSocket = true
        val uploader = uploader(Timing(postEvery = 100, postEveryMax = 400, postTimeout = 2_000, reconnectFirst = 50, socketLimit = 500))
        uploader.start(options(), platform)
        recorder.send(meta(1_000))
        recorder.send(snapshot(1_001, filler = "y".repeat(600)))
        recorder.send(change(1_100))

        assertEquals(listOf(null, 0L, 2L), List(3) { message().sequenceId() })
        val post = posts.poll(5, TimeUnit.SECONDS)!!
        assertEquals(1L, post.lines.single().sequenceId())
    }

    @Test
    fun stopClosesTheRecordingAndStartCarriesOn() {
        val uploader = uploader()
        uploader.start(options(), platform)
        val id = uploader.getRecordingId()
        recorder.send(meta(1_000))
        recorder.send(snapshot(1_001))
        clock = 2_000
        uploader.stop(false)
        assertNull(recorder.emit)

        var lines = posted(4)
        assertEquals("close-temporary", lines[3].second.tag())
        assertEquals(2L, lines[3].second.sequenceId())
        assertEquals(2_000L, lines[3].second.getLong("timestamp"))

        // The same recording, numbered on.
        uploader.start(options(), platform)
        assertEquals(id, uploader.getRecordingId())
        recorder.send(meta(3_000))
        uploader.stop(true)
        lines = posted(3)
        assertEquals(listOf(id, id, id), lines.map { it.first.recordingId() })
        assertEquals(listOf("recording-meta", null, "close-permanent"), lines.map { it.second.tag() })
        assertEquals(listOf(null, 3L, 4L), lines.map { it.second.sequenceId() })

        // A new recording, numbered from 0.
        uploader.start(options(), platform)
        assertNotEquals(id, uploader.getRecordingId())
        recorder.send(meta(4_000))
        lines = posted(2)
        assertEquals(uploader.getRecordingId(), lines[1].first.recordingId())
        assertEquals(0L, lines[1].second.sequenceId())
    }

    @Test
    fun stopBeforeTheRecorderEmitsSendsNothing() {
        val uploader = uploader()
        uploader.start(options(), platform)
        uploader.stop(false)
        assertNull(posts.poll(400, TimeUnit.MILLISECONDS))
        assertTrue(upgrades.isEmpty())
    }

    @Test
    fun startWhileStartedStopsFirst() {
        val uploader = uploader()
        uploader.start(options(), platform)
        recorder.send(meta(1_000))
        uploader.start(options(), platform)
        recorder.send(meta(2_000))

        val lines = posted(5)
        assertEquals(listOf("recording-meta", null, "close-temporary", "recording-meta", null), lines.map { it.second.tag() })
        assertEquals(listOf(null, 0L, 1L, null, 2L), lines.map { it.second.sequenceId() })
        assertEquals(1, lines.map { it.first }.distinct().size)
        assertEquals(2, recorder.starts)
    }

    @Test
    fun aLongTimeInTheBackgroundStartsANewRecording() {
        val uploader = uploader()
        uploader.start(options(sessionTimeout = 1_000), platform)
        val first = uploader.getRecordingId()
        recorder.send(meta(10_000))
        recorder.send(snapshot(10_001))

        // A short absence stays in the recording.
        recorder.send(lifecycle("background", 11_000))
        recorder.send(lifecycle("foreground", 11_500))
        assertEquals(first, uploader.getRecordingId())

        recorder.send(lifecycle("background", 12_000))
        recorder.send(lifecycle("foreground", 20_000))
        recorder.send(meta(20_001), true)
        recorder.send(snapshot(20_002), true)
        val second = uploader.getRecordingId()
        assertNotEquals(first, second)

        val lines = posted(11)
        val old = lines.filter { it.first.recordingId() == first }.map { it.second }
        val new = lines.filter { it.first.recordingId() == second }.map { it.second }
        assertEquals(listOf(null, 0L, 1L, 2L, 3L, 4L, 5L), old.map { it.sequenceId() })
        assertEquals("close-permanent", old.last().tag())
        // The old recording ended when the app left.
        assertEquals(12_000L, old.last().getLong("timestamp"))

        assertEquals(listOf("recording-meta", null, null, null), new.map { it.tag() })
        assertEquals(listOf(null, 0L, 1L, 2L), new.map { it.sequenceId() })
        assertEquals(listOf(5, 6, 4, 2), new.map { it.getInt("type") })
        assertEquals(20_000L, new[0].getLong("timestamp"))
    }

    @Test
    fun eventsAddedBeforeTheRecordingStartsAreKept() {
        val uploader = uploader()
        val payload = hashMapOf<String, Any>("step" to 1)
        clock = 500
        uploader.addCustomEvent("early", payload)
        payload["step"] = 2
        clock = 600
        uploader.addAnnotation(Annotation.TimelineMarker("Checkout started"))
        uploader.addAnnotation(Annotation.TimelineMarker(""))

        uploader.start(options(), platform)
        clock = 700
        uploader.addCustomEvent("recording-meta", mapOf("plan" to "pro"))
        recorder.send(meta(1_000))
        assertTrue(recorder.added.isEmpty())
        recorder.send(snapshot(1_001))

        val lines = posted(6).map { it.second }
        assertEquals(listOf(null, 0L, 1L, 2L, 3L, null), lines.map { it.sequenceId() })
        assertEquals("early", lines[3].tag())
        assertEquals(500L, lines[3].getLong("timestamp"))
        // The payload as it was at the call.
        assertEquals(1, lines[3].getJSONObject("data").getJSONObject("payload").getInt("step"))
        assertEquals(8, lines[4].getInt("type"))
        assertEquals("timelineMarker", lines[4].getJSONObject("data").getString("type"))
        assertEquals(600L, lines[4].getLong("timestamp"))
        assertEquals("pro", lines[5].getJSONObject("data").getJSONObject("payload").getString("plan"))
        assertEquals(listOf(0L, 1L, 2L, 3L, null), emitted.map { it.second })

        // Once the recorder is recording, the calls are its own.
        uploader.addCustomEvent("late", null)
        uploader.addAnnotation(Annotation.Caption("A caption"))
        assertEquals(listOf("late", "annotation"), recorder.added.toList())
        assertEquals(4L, posted(1).single().second.sequenceId())
    }

    @Test
    fun aCallAfterStopIsNotKept() {
        val uploader = uploader()
        uploader.start(options(), platform)
        recorder.send(meta(1_000))
        recorder.send(snapshot(1_001))
        posted(3)
        uploader.stop(false)
        posted(1)
        // The app stopped the recording, for example because its user said no to it.
        uploader.addCustomEvent("after-stop", null)
        uploader.addAnnotation(Annotation.TimelineMarker("after stop"))
        uploader.start(options(), platform)
        uploader.addCustomEvent("after-start", null)
        recorder.send(meta(2_000))
        recorder.send(snapshot(2_001))
        val tags = posted(4).map { it.second.tag() ?: it.second.getInt("type").toString() }
        assertEquals(listOf("recording-meta", "4", "2", "after-start"), tags)
        assertNull(posts.poll(400, TimeUnit.MILLISECONDS))
    }

    @Test
    fun atMostAThousandCallsAreKeptAndTheOldestGoFirst() {
        val uploader = uploader()
        for (index in 0 until 1_005) uploader.addCustomEvent("early", mapOf("index" to index))
        uploader.start(options(), platform)
        recorder.send(meta(1_000))
        recorder.send(snapshot(1_001))
        val kept = posted(1_003).map { it.second }.filter { it.tag() == "early" }
        assertEquals(1_000, kept.size)
        assertEquals(
            5,
            kept
                .first()
                .getJSONObject("data")
                .getJSONObject("payload")
                .getInt("index"),
        )
        assertEquals(
            1_004,
            kept
                .last()
                .getJSONObject("data")
                .getJSONObject("payload")
                .getInt("index"),
        )
        assertNull(posts.poll(400, TimeUnit.MILLISECONDS))
    }

    @Test
    fun noCookieIsStoredOrSent() {
        val uploader = uploader()
        uploader.start(options(), platform)
        recorder.send(meta(1_000))
        recorder.send(snapshot(1_001))
        assertNull(posts.poll(5, TimeUnit.SECONDS)!!.cookie)

        // The backend's answer set a cookie. The requests after it do not carry it.
        recorder.send(change(1_100))
        assertNull(posts.poll(5, TimeUnit.SECONDS)!!.cookie)
        recorder.send(change(1_500))
        assertNull(posts.poll(5, TimeUnit.SECONDS)!!.cookie)
        uploader.stop(true)
    }

    @Test
    fun aRedirectIsFollowedUnlessTheAppSaysOtherwise() {
        MockWebServer().use { other ->
            other.enqueue(MockResponse.Builder().code(200).build())
            other.start()
            redirectPostsTo = other.url("/elsewhere").toString()
            val uploader = uploader()
            uploader.start(options(), platform)
            recorder.send(meta(1_000))
            val request = other.takeRequest(5, TimeUnit.SECONDS)
            assertNotNull("the redirect to another host was not followed", request)
            assertTrue(request!!.body!!.utf8().contains("recording-meta"))
            // The key does not go to a host the app did not give.
            assertNull(request.headers["Authorization"])
            uploader.stop(true)
        }
    }

    @Test
    fun sameHostFollowsARedirectOnlyToTheSameHost() {
        MockWebServer().use { other ->
            other.start()
            redirectPostsTo = other.url("/elsewhere").toString()
            val uploader = uploader()
            uploader.start(options(allowedRedirects = AllowedRedirects.SAME_HOST), platform)
            recorder.send(meta(1_000))
            // The events are tried again and again, and never leave the host that was asked.
            assertNull(other.takeRequest(700, TimeUnit.MILLISECONDS))
            assertEquals(0, other.requestCount)
            assertNull(posts.poll(100, TimeUnit.MILLISECONDS))

            // The same host under another path is followed, and the events arrive there.
            redirectPostsTo = "/moved"
            val moved = posts.poll(5, TimeUnit.SECONDS)!!
            assertEquals("/moved", moved.path)
            // The key goes along to the same host.
            assertEquals("Bearer key_1", moved.authorization)
            uploader.stop(true)
        }
    }

    @Test
    fun theOpeningOfTheSocketFollowsTheSameRule() {
        acceptSocket = true
        redirectSocketsTo = "/moved/ws"
        val uploader = uploader()
        uploader.start(options(allowedRedirects = AllowedRedirects.SAME_HOST), platform)
        recorder.send(meta(1_000))
        // The same host: the socket opens at the new address and carries the events.
        assertEquals("recording-meta", message().tag())
        assertEquals(4, message().getInt("type"))
        assertTrue(upgrades.any { it.startsWith("/moved/ws") })
        uploader.stop(true)
        message()
        upgrades.clear()

        // No redirect is followed: the socket does not open, and the events go by POST.
        uploader.start(options(allowedRedirects = AllowedRedirects.NONE), platform)
        recorder.send(meta(2_000))
        assertEquals("recording-meta", posted(2).first().second.tag())
        assertTrue(upgrades.none { it.startsWith("/moved") })
        uploader.stop(true)
    }

    @Test
    fun noneFollowsNoRedirect() {
        redirectPostsTo = "/moved"
        val uploader = uploader()
        uploader.start(options(allowedRedirects = AllowedRedirects.NONE), platform)
        recorder.send(meta(1_000))
        assertNull(posts.poll(700, TimeUnit.MILLISECONDS))
        // Once the backend answers without a redirect, what waited is sent.
        redirectPostsTo = null
        assertEquals("recording-meta", posted(2).first().second.tag())
        uploader.stop(true)
    }

    @Test
    fun stopDiscardsEventsThatAreStillWaiting() {
        val uploader = uploader()
        uploader.addCustomEvent("early", null)
        uploader.stop(false)
        uploader.start(options(), platform)
        recorder.send(meta(1_000))
        recorder.send(snapshot(1_001))
        assertEquals(listOf(null, 0L, 1L), posted(3).map { it.second.sequenceId() })
        assertNull(posts.poll(400, TimeUnit.MILLISECONDS))
    }

    @Test
    fun aFullQueueDropsEventsAndCarriesOnFromACheckout() {
        postCode = 500
        val uploader = uploader()
        uploader.start(options(maxQueueBytes = 600), platform)
        recorder.send(meta(1_000))
        recorder.send(snapshot(1_001))
        repeat(20) { recorder.send(change(1_100L + it, filler = "x".repeat(40))) }

        val deadline = System.currentTimeMillis() + 5_000
        while (errors.isEmpty() && System.currentTimeMillis() < deadline) Thread.sleep(20)
        assertEquals(1, errors.size)
        assertTrue(errors.single() is IllegalStateException)
        assertNull(recorder.snapshotsAsked.poll(300, TimeUnit.MILLISECONDS))

        // The backend is back: the queue is sent, and then the recorder is asked for a checkout.
        posts.clear()
        postCode = 200
        assertNotNull(recorder.snapshotsAsked.poll(5, TimeUnit.SECONDS))
        recorder.send(change(2_000))
        recorder.send(meta(2_100), true)
        recorder.send(snapshot(2_101), true)

        val received = LinkedHashMap<Long, Int>()
        val until = System.currentTimeMillis() + 5_000
        while (!received.containsKey(24L) && System.currentTimeMillis() < until) {
            val post = posts.poll(200, TimeUnit.MILLISECONDS) ?: continue
            for (line in post.lines) line.sequenceId()?.let { received[it] = line.getInt("type") }
        }
        val numbers = received.keys.sorted()
        val kept = numbers.takeWhile { it < 22 }
        // What was kept is the start of the recording, without a hole.
        assertEquals((0L until kept.size).toList(), kept)
        assertTrue(kept.size in 2..21)
        // Number 22 is the change before the checkout: dropped. The recording carries on at the meta event.
        assertEquals(listOf(23L, 24L), numbers.drop(kept.size))
        assertEquals(4, received[23L])
        assertNull(recorder.snapshotsAsked.poll(300, TimeUnit.MILLISECONDS))
    }

    @Test
    fun goingToTheBackgroundSendsTheQueueAtOnce() {
        // The queue would not be looked at for ten seconds.
        val uploader = uploader(Timing(postEvery = 10_000, postEveryMax = 20_000, postTimeout = 2_000, reconnectFirst = 50))
        uploader.start(options(), platform)
        recorder.send(meta(1_000))
        recorder.send(snapshot(1_001))
        recorder.send(lifecycle("background", 2_000))

        val lines = posted(4)
        assertEquals(6, lines[3].second.getInt("type"))
    }

    @Test
    fun noSocketIsHeldInTheBackground() {
        acceptSocket = true
        // Long enough for a socket to open before the queue is looked at.
        uploader(Timing(postEvery = 1_000, postEveryMax = 3_000, postTimeout = 2_000, reconnectFirst = 50)).start(options(), platform)
        recorder.send(meta(1_000))
        repeat(2) { message() }

        recorder.send(lifecycle("background", 2_000))
        assertEquals(1L, message().sequenceId())
        assertEquals(1000, closedSockets.poll(5, TimeUnit.SECONDS))

        // An event in the background goes by POST, and opens no socket.
        recorder.send(change(2_500))
        assertEquals(2L, posted(1).single().second.sequenceId())
        assertEquals(1, upgrades.size)

        // The first event after the return opens it again. The wait lets the request above finish:
        // while requests follow each other, a new event goes out with them.
        Thread.sleep(300)
        recorder.send(lifecycle("foreground", 3_000))
        assertEquals(3L, message().sequenceId())
        assertEquals(2, upgrades.size)
    }

    @Test
    fun metadataWithPersonalDetails() {
        val uploader = uploader()
        val url = "http://${server.hostName}:${server.port}/ingest"
        uploader
            .start(
                options(
                    serverUrl = url,
                    includePii = true,
                    meta = mapOf("userId" to "user-123", "language" to "de-DE", "beta" to true, "eventFormat" to "rrweb"),
                ),
                platform,
            )
        recorder.send(meta(1_000))

        val post = posts.poll(5, TimeUnit.SECONDS)!!
        val body = post.body
        val path = post.path
        val line = post.lines.first()
        assertEquals("/ingest", path)
        assertEquals("/ingest?recordingId=${uploader.getRecordingId()}&token=key_1", upgrades.first())
        val payload = line.getJSONObject("data").getJSONObject("payload")
        // org.json does not keep the order of names, so the order is read from the text.
        val names =
            listOf(
                "domain",
                "includePii",
                "recordingId",
                "visitor",
                "timezone",
                "language",
                "screenWidth",
                "screenHeight",
                "devicePixelRatio",
                "userId",
                "beta",
                "recordVersion",
                "eventFormat",
            )
        assertEquals(names.toSet(), payload.keys().asSequence().toSet())
        assertEquals(names, names.sortedBy { body.indexOf("\"$it\":") })
        assertEquals(true, payload.getBoolean("includePii"))
        assertEquals(uploader.getRecordingId(), payload.getString("recordingId"))
        assertEquals("visitor-1", payload.getString("visitor"))
        // The meta option replaces an entry of the same name.
        assertEquals("de-DE", payload.getString("language"))
        assertEquals(true, payload.getBoolean("beta"))
        // The format of the events is the uploader's to say.
        assertEquals("wireframe", payload.getString("eventFormat"))
    }

    @Test
    fun wrongOptionsAreReportedAndNothingStarts() {
        val uploader = uploader()
        uploader.start(options(serverUrl = "recordings/{recordingId}"), platform)
        uploader.start(options(sessionTimeout = -1), platform)
        uploader.start(options(maxQueueBytes = 0), platform)
        uploader.start(options(meta = mapOf("list" to listOf(1))), platform)

        assertEquals(4, errors.size)
        assertTrue(errors.all { it is IllegalArgumentException })
        assertEquals(0, recorder.starts)
    }

    @Test
    fun getRecordingIdMakesTheIdTheNextStartUses() {
        val uploader = uploader()
        val id = uploader.getRecordingId()
        assertTrue(Regex("[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}").matches(id))
        uploader.start(options(), platform)
        recorder.send(meta(1_000))
        assertEquals(id, posted(2).first().first.recordingId())

        uploader.stop(true)
        assertNotEquals(id, uploader.getRecordingId())
    }
}
