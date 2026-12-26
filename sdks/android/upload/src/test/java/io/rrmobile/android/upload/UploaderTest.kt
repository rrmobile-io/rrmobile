package io.rrmobile.android.upload

import io.rrmobile.android.Annotation
import io.rrmobile.android.upload.internal.Uploader
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.concurrent.TimeUnit

/** One start of the uploader after another: what is sent, in which order, and what is kept. */
class UploaderTest : UploaderHarness() {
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
    fun goingToTheBackgroundSendsTheQueueAtOnce() {
        // The queue would not be looked at for ten seconds.
        uploader().start(options(sendInterval = 10_000, maxRetryInterval = 20_000), platform)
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
        uploader().start(options(sendInterval = 1_000, maxRetryInterval = 3_000), platform)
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
        uploader.start(options(meta = mapOf("list" to listOf(1))), platform)

        assertEquals(2, errors.size)
        assertTrue(errors.all { it is IllegalArgumentException })
        assertEquals(0, recorder.starts)
    }

    @Test
    fun aWrongNumberDoesNotStopTheRecording() {
        uploader(leastWait = 1_000).start(options(maxQueueBytes = 0, sendInterval = 1_000, maxRetryInterval = 1_000), platform)
        assertEquals(1, errors.size)
        assertEquals(1, recorder.starts)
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
