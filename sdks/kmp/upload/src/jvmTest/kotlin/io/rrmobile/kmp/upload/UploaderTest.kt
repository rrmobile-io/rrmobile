package io.rrmobile.kmp.upload

import io.ktor.http.Url
import io.rrmobile.kmp.Annotation
import io.rrmobile.kmp.Event
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.internal.RecordingSession
import io.rrmobile.kmp.upload.internal.Addresses
import io.rrmobile.kmp.upload.internal.Answer
import io.rrmobile.kmp.upload.internal.KtorNetwork
import io.rrmobile.kmp.upload.internal.Network
import io.rrmobile.kmp.upload.internal.Platform
import io.rrmobile.kmp.upload.internal.RecorderPort
import io.rrmobile.kmp.upload.internal.Socket
import io.rrmobile.kmp.upload.internal.Timing
import io.rrmobile.kmp.upload.internal.Uploader
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.awaitCancellation
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue

/** The uploader's rules (specs/api/uploader.md), with a made-up recorder, a made-up network and a clock the test moves. */
@OptIn(ExperimentalCoroutinesApi::class)
class UploaderTest {
    private class FakeSocket : Socket {
        val sent = ArrayList<String>()
        val incoming = Channel<String>(Channel.UNLIMITED)
        var closed = false
        var broken = false

        override suspend fun send(text: String) {
            check(!closed && !broken) { "the socket is gone" }
            sent += text
        }

        override suspend fun receive(): String? = incoming.receiveCatching().getOrNull()

        override suspend fun close() {
            closed = true
            incoming.close()
        }

        override fun cancel() {
            closed = true
            incoming.close()
        }
    }

    private class Posted(
        val address: String,
        val key: String,
        val body: String,
    ) {
        val lines: List<String> get() = body.split("\n")
    }

    private class FakeNetwork : Network {
        var opens = true
        var status = 200
        var hangs = false
        val opened = ArrayList<String>()
        val sockets = ArrayList<FakeSocket>()
        val posts = ArrayList<Posted>()

        override suspend fun post(
            address: String,
            publicApiKey: String,
            body: String,
        ): Answer {
            posts += Posted(address, publicApiKey, body)
            if (hangs) awaitCancellation()
            return Answer(status, "said")
        }

        override suspend fun open(address: String): Socket {
            opened += address
            // As an engine words it: with the address, which carries the key.
            check(opens) { "Connect timeout has expired [url=$address, connect_timeout=unknown ms]" }
            return FakeSocket().also { sockets += it }
        }
    }

    private class Recorder : RecorderPort {
        var emit: ((Event, Boolean) -> Unit)? = null
        var starts = 0
        var stops = 0
        var snapshots = 0
        val customs = ArrayList<String>()

        fun record(
            options: RecordOptions,
            emit: (Event, Boolean) -> Unit,
        ): () -> Unit {
            starts++
            this.emit = emit
            return {
                stops++
                this.emit = null
            }
        }

        override fun addCustomEvent(
            tag: String,
            payload: Any?,
        ) {
            customs += tag
        }

        override fun addAnnotation(annotation: Annotation) = Unit

        override fun takeFullSnapshot() {
            snapshots++
        }
    }

    private class Bench(
        scope: TestScope,
    ) {
        val network = FakeNetwork()
        val recorder = Recorder()
        val errors = ArrayList<String>()
        val log = ArrayList<String>()
        val ids = ArrayList<String>()
        var personalReads = 0
        private val test = scope
        val uploader =
            Uploader(
                scope.backgroundScope,
                { network },
                recorder,
                Timing(reconnectFirst = 1_000),
                now = { scope.testScheduler.currentTime },
                newId = { "id-${ids.size + 1}".also { ids += it } },
                log = { log += it },
            )
        val platform =
            Platform(
                language = { "en-US" },
                personal = {
                    personalReads++
                    linkedMapOf(
                        "visitor" to "v-1",
                        "timezone" to "Europe/Berlin",
                        "screenWidth" to 1440,
                        "screenHeight" to 900,
                        "devicePixelRatio" to 2.0,
                    )
                },
            )

        fun options(
            serverUrl: String = "https://replay.example.com/recordings/{recordingId}/events/ws",
            includePii: Boolean = false,
            maxQueueBytes: Long = 10_000_000,
            sessionTimeout: Long = 1_800_000,
            emit: ((Event, Boolean, Long?) -> Unit)? = null,
            meta: Map<String, Any> = mapOf("plan" to "pro"),
        ) = UploadOptions(serverUrl = serverUrl, publicApiKey = "public_key_1") {
            this.meta = meta
            this.sessionTimeout = sessionTimeout
            this.maxQueueBytes = maxQueueBytes
            record =
                RecordOptions {
                    this.includePii = includePii
                    errorHandler = { errors += it.message.orEmpty() }
                }
            this.emit = emit
            domain = "com.example.desktop"
        }

        fun start(options: UploadOptions = options()) {
            uploader.start(options, platform, recorder::record)
            test.runCurrent()
        }

        fun emit(
            type: Int,
            data: Map<String, Any?> = emptyMap(),
            isCheckout: Boolean = false,
        ) {
            recorder.emit!!.invoke(Event(type, data, test.testScheduler.currentTime), isCheckout)
            test.runCurrent()
        }

        /** The meta event and the full snapshot a recording starts with. */
        fun begin() {
            emit(META)
            emit(SNAPSHOT)
        }

        fun lifecycle(state: String) = emit(PLUGIN, mapOf("plugin" to "rrmobile/lifecycle@1", "payload" to mapOf("state" to state)))

        val socket: FakeSocket get() = network.sockets.last()
    }

    private fun bench(block: suspend TestScope.(Bench) -> Unit) = runTest { block(Bench(this)) }

    @Test
    fun nothingIsSentBeforeTheRecorderEmits() =
        bench { b ->
            b.start()
            advanceTimeBy(60_000)
            assertEquals(1, b.recorder.starts)
            assertTrue(b.network.opened.isEmpty())
            assertTrue(b.network.posts.isEmpty())
        }

    @Test
    fun theMetadataComesFirstAndTheEventsAreNumbered() =
        bench { b ->
            b.start()
            b.begin()
            assertEquals(listOf("wss://replay.example.com/recordings/id-1/events/ws?token=public_key_1"), b.network.opened)
            val sent = b.socket.sent
            assertEquals(3, sent.size)
            // Without includePii nothing about the user or the machine is read, and the ID is in the address.
            assertEquals(
                """{"type":5,"data":{"tag":"recording-meta","payload":{"domain":"com.example.desktop","includePii":false,"language":"en-US","plan":"pro","recordVersion":"${RecordingSession.SDK_VERSION}","eventFormat":"wireframe"}},"timestamp":0}""",
                sent[0],
            )
            assertEquals(0, b.personalReads)
            assertTrue(sent[1].endsWith(""","sequenceId":0}"""))
            assertTrue(sent[2].endsWith(""","sequenceId":1}"""))
            assertTrue(b.network.posts.isEmpty())
        }

    @Test
    fun includePiiAddsTheVisitorAndTheScreen() =
        bench { b ->
            b.start(b.options(serverUrl = "https://replay.example.com/events", includePii = true))
            b.begin()
            assertEquals(listOf("wss://replay.example.com/events?recordingId=id-1&token=public_key_1"), b.network.opened)
            assertEquals(
                """{"type":5,"data":{"tag":"recording-meta","payload":{""" +
                    """"domain":"com.example.desktop","includePii":true,"recordingId":"id-1",""" +
                    """"visitor":"v-1","timezone":"Europe/Berlin","language":"en-US",""" +
                    """"screenWidth":1440,"screenHeight":900,"devicePixelRatio":2,""" +
                    """"plan":"pro","recordVersion":"${RecordingSession.SDK_VERSION}","eventFormat":"wireframe"}},"timestamp":0}""",
                b.socket.sent[0],
            )
        }

    @Test
    fun theVersionAndTheEventFormatAreTheUploadersToSay() =
        bench { b ->
            // specs/api/uploader.md, "Recording metadata", rule 3: the meta option does not replace them.
            val meta = mapOf("recordVersion" to "9.9.9", "plan" to "pro", "eventFormat" to "rrweb")
            b.start(b.options(meta = meta))
            b.begin()
            assertEquals(
                """{"type":5,"data":{"tag":"recording-meta","payload":{"domain":"com.example.desktop","includePii":false,"language":"en-US","plan":"pro","recordVersion":"${RecordingSession.SDK_VERSION}","eventFormat":"wireframe"}},"timestamp":0}""",
                b.socket.sent[0],
            )
        }

    @Test
    fun aWrongAddressStartsNothing() =
        bench { b ->
            b.start(b.options(serverUrl = "replay.example.com"))
            assertEquals(0, b.recorder.starts)
            assertEquals(listOf("serverUrl is not an http, https, ws or wss URL: replay.example.com"), b.errors)
        }

    @Test
    fun callsBeforeTheFirstSnapshotAreKeptWithTheirTime() =
        bench { b ->
            val seen = ArrayList<Pair<Int, Long?>>()
            b.uploader.addCustomEvent("early", mapOf("n" to 1))
            advanceTimeBy(100)
            b.start(b.options(emit = { event, _, sequenceId -> seen += event.type to sequenceId }))
            b.uploader.addAnnotation(Annotation.TimelineMarker("Checkout started"))
            b.uploader.addAnnotation(Annotation.TimelineMarker(""))
            b.uploader.addMeta("plan" to "team")
            advanceTimeBy(100)
            b.begin()
            val sent = b.socket.sent
            assertEquals(6, sent.size)
            assertEquals("""{"type":5,"data":{"tag":"early","payload":{"n":1}},"timestamp":0,"sequenceId":2}""", sent[3])
            assertEquals(
                """{"type":8,"data":{"type":"timelineMarker","text":"Checkout started"},"timestamp":100,"sequenceId":3}""",
                sent[4],
            )
            // Metadata the app adds has no number, like the uploader's own.
            assertEquals("""{"type":5,"data":{"tag":"recording-meta","payload":{"plan":"team"}},"timestamp":100}""", sent[5])
            assertEquals(listOf(META to 0L, SNAPSHOT to 1L, CUSTOM to 2L, ANNOTATION to 3L, CUSTOM to null), seen)
            // From here on a call is the recorder's own.
            b.uploader.addCustomEvent("late", null)
            runCurrent()
            assertEquals(listOf("late"), b.recorder.customs)
        }

    @Test
    fun onlyTheLastThousandCallsAreKept() =
        bench { b ->
            repeat(1_003) { b.uploader.addCustomEvent("e$it", null) }
            b.start()
            b.begin()
            val sent = b.socket.sent
            assertEquals(3 + 1_000, sent.size)
            assertTrue(sent[3].contains(""""tag":"e3""""))
        }

    @Test
    fun aCallAfterStopIsNotKept() =
        bench { b ->
            b.start()
            b.uploader.stop(false)
            b.uploader.addCustomEvent("while stopped", null)
            b.start()
            b.begin()
            assertEquals(3, b.socket.sent.size)
        }

    @Test
    fun stopClosesTheRecordingAndStartCarriesOn() =
        bench { b ->
            b.start()
            b.begin()
            b.uploader.stop(false)
            runCurrent()
            assertEquals(1, b.recorder.stops)
            val first = b.socket
            assertEquals("""{"type":5,"data":{"tag":"close-temporary","payload":{}},"timestamp":0,"sequenceId":2}""", first.sent.last())
            assertTrue(first.closed)
            assertEquals("id-1", b.uploader.getRecordingId())

            b.start()
            b.begin()
            // The same recording, and the numbering carries on. The metadata is sent again.
            assertEquals("wss://replay.example.com/recordings/id-1/events/ws?token=public_key_1", b.network.opened.last())
            assertTrue(b.socket.sent[0].contains("recording-meta"))
            assertTrue(b.socket.sent[1].endsWith(""","sequenceId":3}"""))

            b.uploader.stop(true)
            runCurrent()
            assertTrue(
                b.socket.sent
                    .last()
                    .contains(""""tag":"close-permanent""""),
            )
            assertTrue(
                b.socket.sent
                    .last()
                    .endsWith(""","sequenceId":5}"""),
            )
            // A new recording, numbered from 0.
            assertEquals("id-2", b.uploader.getRecordingId())
            b.start()
            b.begin()
            assertEquals("wss://replay.example.com/recordings/id-2/events/ws?token=public_key_1", b.network.opened.last())
            assertTrue(b.socket.sent[1].endsWith(""","sequenceId":0}"""))
        }

    @Test
    fun noCloseEventWhenTheRecorderNeverEmitted() =
        bench { b ->
            b.start()
            b.uploader.stop(true)
            advanceTimeBy(60_000)
            assertTrue(b.network.opened.isEmpty())
            assertTrue(b.network.posts.isEmpty())
            // stop(true) without a start still forgets the ID.
            val id = b.uploader.getRecordingId()
            b.uploader.stop(true)
            assertNotEquals(id, b.uploader.getRecordingId())
        }

    @Test
    fun startWhileStartedStopsFirst() =
        bench { b ->
            b.start()
            b.begin()
            val first = b.socket
            b.start()
            assertEquals(2, b.recorder.starts)
            assertEquals(1, b.recorder.stops)
            assertTrue(first.sent.last().contains("close-temporary"))
        }

    @Test
    fun withoutASocketTheQueueGoesByPost() =
        bench { b ->
            b.network.opens = false
            b.start()
            b.begin()
            advanceTimeBy(4_999)
            assertTrue(b.network.posts.isEmpty())
            advanceTimeBy(2)
            val post = b.network.posts.single()
            assertEquals("https://replay.example.com/recordings/id-1/events", post.address)
            assertEquals("public_key_1", post.key)
            assertEquals(3, post.lines.size)
            assertTrue(post.lines[0].contains("recording-meta"))
            assertTrue(post.lines[2].endsWith(""","sequenceId":1}"""))
            // The socket is tried again after a wait that doubles: 1, 2, 4 seconds.
            advanceTimeBy(3_000)
            assertEquals(4, b.network.opened.size)
            // One line for the row of failures, and the key is not in it.
            val line = b.log.single { it.startsWith("Could not open the WebSocket") }
            assertTrue(line.contains("events/ws?token=<key>,"))
            assertFalse(b.log.any { it.contains("public_key_1") })
        }

    @Test
    fun aRequestCarriesAtMost65000Bytes() =
        bench { b ->
            b.network.opens = false
            b.start()
            b.begin()
            repeat(3) { b.emit(INCREMENTAL, mapOf("text" to "x".repeat(30_000))) }
            advanceTimeBy(5_001)
            assertEquals(2, b.network.posts.size)
            assertEquals(
                5,
                b.network.posts[0]
                    .lines.size,
            )
            assertEquals(
                1,
                b.network.posts[1]
                    .lines.size,
            )
            assertTrue(b.network.posts.all { it.body.length <= 65_000 })
        }

    @Test
    fun aRequestThatFailsIsSentAgainAfterAWaitThatDoubles() =
        bench { b ->
            b.network.opens = false
            b.network.status = 503
            b.start()
            b.begin()
            advanceTimeBy(5_001)
            assertEquals(1, b.network.posts.size)
            advanceTimeBy(9_999)
            assertEquals(1, b.network.posts.size)
            advanceTimeBy(2)
            assertEquals(2, b.network.posts.size)
            // The same events, in the same order.
            assertEquals(b.network.posts[0].body, b.network.posts[1].body)
            assertTrue(b.log.any { it.startsWith("Could not POST events; they will be sent again: 503 said") })
            advanceTimeBy(20_001)
            assertEquals(3, b.network.posts.size)
            advanceTimeBy(40_001)
            advanceTimeBy(60_001)
            advanceTimeBy(60_001)
            // 5, 10, 20, 40, 60, 60 seconds: the wait stops growing at a minute.
            assertEquals(6, b.network.posts.size)
            b.network.status = 204
            advanceTimeBy(60_001)
            assertEquals(7, b.network.posts.size)
            // A request that succeeds sets the wait back to 5 seconds.
            b.emit(INCREMENTAL)
            advanceTimeBy(5_001)
            assertEquals(8, b.network.posts.size)
            assertTrue(b.errors.isEmpty())
        }

    @Test
    fun aRequestWithNoAnswerIn30SecondsHasFailed() =
        bench { b ->
            b.network.opens = false
            b.network.hangs = true
            b.start()
            b.begin()
            advanceTimeBy(5_001)
            assertEquals(1, b.network.posts.size)
            advanceTimeBy(30_000)
            assertTrue(b.log.any { it.contains("no answer in 30000 ms") })
            advanceTimeBy(10_001)
            assertEquals(2, b.network.posts.size)
        }

    @Test
    fun aBackendThatRefusesTheSocketGetsPosts() =
        bench { b ->
            b.start()
            b.begin()
            b.socket.incoming.send("""{"type":"upstream-result","ok":true}""")
            b.socket.incoming.send("""{"hello":{"type":"error"}}""")
            b.socket.incoming.send("not json")
            runCurrent()
            b.emit(INCREMENTAL)
            assertEquals(4, b.socket.sent.size)
            b.socket.incoming.send("""{"ok": false, "type": "upstream-result", "detail": "public_key_1 is not known\nnext line"}""")
            runCurrent()
            b.emit(INCREMENTAL)
            assertEquals(4, b.socket.sent.size)
            advanceTimeBy(5_001)
            assertEquals(
                1,
                b.network.posts
                    .single()
                    .lines.size,
            )
            // The log has one line for it, and the key is not in it.
            val line = b.log.single { it.startsWith("The backend refused the WebSocket") }
            assertFalse(line.contains("public_key_1"))
            assertFalse(line.contains("\n"))
        }

    @Test
    fun aSocketThatBreaksIsOpenedAgainAndNothingIsLostFromTheQueue() =
        bench { b ->
            b.start()
            b.begin()
            val first = b.socket
            first.broken = true
            b.emit(INCREMENTAL)
            // The event could not be handed to the socket: it waits, and goes out when the next socket opens.
            advanceTimeBy(1_001)
            assertEquals(2, b.network.sockets.size)
            assertEquals(1, b.socket.sent.size)
            assertTrue(b.socket.sent[0].endsWith(""","sequenceId":2}"""))
            assertTrue(b.network.posts.isEmpty())
        }

    @Test
    fun aFullQueueDropsEventsUntilItHasBeenSent() =
        bench { b ->
            b.network.opens = false
            b.start(b.options(maxQueueBytes = 1_000))
            b.begin()
            // Sized to fill the queue with the metadata and the first two events, and not to go over it.
            b.emit(INCREMENTAL, mapOf("text" to "x".repeat(620)))
            b.emit(INCREMENTAL, mapOf("text" to "dropped"))
            b.emit(INCREMENTAL, mapOf("text" to "dropped too"))
            b.emit(CUSTOM, mapOf("tag" to "recording-meta", "payload" to mapOf("plan" to "team")))
            assertEquals(listOf("The upload queue holds 1000 bytes. Events are dropped until it has been sent."), b.errors)
            assertEquals(0, b.recorder.snapshots)
            advanceTimeBy(5_001)
            val post = b.network.posts.single()
            // Metadata is never dropped; the two events are.
            assertEquals(5, post.lines.size)
            assertTrue(post.lines[4].contains(""""plan":"team""""))
            assertFalse(post.body.contains("dropped"))
            assertEquals(1, b.recorder.snapshots)
            // An event before the checkout cannot be replayed, and is dropped as well.
            b.emit(INCREMENTAL, mapOf("text" to "still dropped"))
            b.emit(META, isCheckout = true)
            b.emit(SNAPSHOT, isCheckout = true)
            advanceTimeBy(5_001)
            val next = b.network.posts.last()
            assertEquals(2, next.lines.size)
            // Dropped events keep their numbers, so the backend can see the gap: 0 to 2 were sent, 3 to 5 dropped.
            assertTrue(next.lines[0].endsWith(""","sequenceId":6}"""))
        }

    @Test
    fun anEventOfOverAMillionCharactersGoesInARequestOfItsOwn() =
        bench { b ->
            b.start()
            b.begin()
            b.emit(INCREMENTAL, mapOf("text" to "x".repeat(1_000_001)))
            assertEquals(3, b.socket.sent.size)
            assertEquals(
                1,
                b.network.posts
                    .single()
                    .lines.size,
            )
        }

    @Test
    fun inTheBackgroundTheQueueIsSentAndTheSocketClosed() =
        bench { b ->
            b.start()
            b.begin()
            val first = b.socket
            b.lifecycle("background")
            assertTrue(first.sent.last().contains("rrmobile/lifecycle@1"))
            assertTrue(first.closed)
            advanceTimeBy(60_000)
            // No socket is held, and none is opened, while the app is in the background.
            assertEquals(1, b.network.sockets.size)
            b.lifecycle("foreground")
            assertEquals(2, b.network.sockets.size)
            assertTrue(
                b.socket.sent
                    .single()
                    .endsWith(""","sequenceId":3}"""),
            )
        }

    @Test
    fun aLongTimeInTheBackgroundStartsANewRecording() =
        bench { b ->
            b.start(b.options(sessionTimeout = 60_000))
            b.begin()
            val first = b.socket
            advanceTimeBy(1_000)
            b.lifecycle("background")
            advanceTimeBy(60_001)
            b.lifecycle("foreground")
            // The old recording is closed with the time the app left, by POST: no socket was held.
            val close = b.network.posts.single()
            assertEquals("https://replay.example.com/recordings/id-1/events", close.address)
            assertEquals("""{"type":5,"data":{"tag":"close-permanent","payload":{}},"timestamp":1000,"sequenceId":3}""", close.body)
            assertEquals(3 + 1, first.sent.size)
            // The new one starts with its metadata, and the return is its first event.
            assertEquals("id-2", b.uploader.getRecordingId())
            assertEquals("wss://replay.example.com/recordings/id-2/events/ws?token=public_key_1", b.network.opened.last())
            assertTrue(b.socket.sent[0].contains("recording-meta"))
            assertTrue(b.socket.sent[1].contains(""""state":"foreground""""))
            assertTrue(b.socket.sent[1].endsWith(""","sequenceId":0}"""))
        }

    @Test
    fun aShortTimeInTheBackgroundKeepsTheRecording() =
        bench { b ->
            b.start(b.options(sessionTimeout = 60_000))
            b.begin()
            b.lifecycle("background")
            advanceTimeBy(60_000)
            b.lifecycle("foreground")
            assertEquals("id-1", b.uploader.getRecordingId())
            assertTrue(b.network.posts.isEmpty())
        }

    @Test
    fun afterStopTheQueueIsSentOnce() =
        bench { b ->
            b.network.opens = false
            b.network.status = 500
            b.start()
            b.begin()
            b.uploader.stop(false)
            runCurrent()
            assertEquals(
                4,
                b.network.posts
                    .single()
                    .lines.size,
            )
            advanceTimeBy(600_000)
            assertEquals(1, b.network.posts.size)
            assertTrue(b.log.any { it.startsWith("Could not send the last events") })
        }

    @Test
    fun whichRedirectsAreFollowed() {
        fun follows(
            to: String,
            redirects: AllowedRedirects,
        ) = KtorNetwork.follows(Url("https://host/in"), Url(to), redirects)
        assertTrue(follows("https://host/other", AllowedRedirects.ANY))
        assertTrue(follows("https://elsewhere/in", AllowedRedirects.ANY))
        assertTrue(follows("https://host/other", AllowedRedirects.SAME_HOST))
        assertFalse(follows("https://elsewhere/in", AllowedRedirects.SAME_HOST))
        assertFalse(follows("https://host:8443/in", AllowedRedirects.SAME_HOST))
        assertFalse(follows("https://host/other", AllowedRedirects.NONE))
        // Another scheme is another origin. With any, it is followed, as on Android.
        assertTrue(follows("http://host/in", AllowedRedirects.ANY))
        assertFalse(follows("http://host/in", AllowedRedirects.SAME_HOST))
        // Never to anything that is not http.
        assertFalse(follows("ftp://host/in", AllowedRedirects.ANY))
    }

    @Test
    fun addresses() {
        fun of(url: String) = Addresses.of(url, "abc", "key")
        assertEquals("wss://host/recordings/abc/events/ws?token=key", of("https://host/recordings/{recordingId}/events/ws")!!.socket)
        assertEquals("https://host/recordings/abc/events", of("https://host/recordings/{recordingId}/events/ws")!!.post)
        assertTrue(of("https://host/recordings/{recordingId}/events/ws")!!.idInAddress)
        assertEquals(
            "ws://localhost:4100/recordings/abc/events/ws?token=key",
            of("ws://localhost:4100/recordings/{recordingId}/events/ws")!!.socket,
        )
        assertEquals("http://localhost:4100/recordings/abc/events", of("http://localhost:4100/recordings/{recordingId}/events/ws")!!.post)
        // No place for the ID: it travels as a parameter. A token in the address is not sent with a POST.
        assertEquals("https://host/in?a=1&recordingId=abc", of("https://host/in/ws?a=1&token=old")!!.post)
        assertEquals("wss://host/in/ws?a=1&token=key&recordingId=abc", of("https://host/in/ws?a=1&token=old")!!.socket)
        assertFalse(of("https://host/in")!!.idInAddress)
        assertNull(of("ftp://host/in"))
        assertNull(of("host/in"))
        assertNull(of("https://"))
        assertNull(Addresses.of("", "abc", "key"))
    }

    private fun Uploader.addMeta(vararg entries: Pair<String, Any>) = addCustomEvent("recording-meta", mapOf(*entries))

    private companion object {
        const val SNAPSHOT = 2
        const val INCREMENTAL = 3
        const val META = 4
        const val CUSTOM = 5
        const val PLUGIN = 6
        const val ANNOTATION = 8
    }
}
