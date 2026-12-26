package io.rrmobile.android.upload

import io.rrmobile.android.upload.internal.postClient
import mockwebserver3.MockResponse
import mockwebserver3.MockWebServer
import okhttp3.OkHttpClient
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.concurrent.TimeUnit

/** How the uploader sends: sizes, waits, what is tried again, and redirects. */
class UploaderSendingTest : UploaderHarness() {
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
        uploader().start(options(sendInterval = 200, maxRequestBytes = 400), platform)
        recorder.send(meta(1_000))
        repeat(8) { recorder.send(change(1_100L + it, filler = "x".repeat(60))) }
        // Larger than a request may be: it travels alone.
        recorder.send(snapshot(1_200, filler = "y".repeat(600)))
        recorder.send(change(1_300))

        val bodies = ArrayList<Post>()
        while (bodies.sumOf { it.lines.size } < 12) bodies += posts.poll(5, TimeUnit.SECONDS)!!

        assertTrue(bodies.size > 3)
        assertEquals(listOf(null) + (0L..10L).toList(), bodies.flatMap { it.lines }.map { it.sequenceId() })
        for (post in bodies) assertTrue(post.body.toByteArray().size <= 400 || post.lines.size == 1)
        assertEquals(1, bodies.single { it.body.contains("yyyy") }.lines.size)
    }

    @Test
    fun anOversizedEventNeverUsesTheSocket() {
        acceptSocket = true
        uploader().start(options(maxSocketMessageBytes = 500), platform)
        recorder.send(meta(1_000))
        recorder.send(snapshot(1_001, filler = "y".repeat(600)))
        recorder.send(change(1_100))

        assertEquals(listOf(null, 0L, 2L), List(3) { message().sequenceId() })
        val post = posts.poll(5, TimeUnit.SECONDS)!!
        assertEquals(1L, post.lines.single().sequenceId())
    }

    @Test
    fun anOversizedEventIsCountedInBytes() {
        acceptSocket = true
        uploader().start(options(maxSocketMessageBytes = 500), platform)
        recorder.send(meta(1_000))
        // Fewer than 500 characters, and more than 500 bytes.
        recorder.send(snapshot(1_001, filler = "\u20ac".repeat(200)))

        assertEquals(listOf(null, 0L), List(2) { message().sequenceId() })
        assertEquals(
            1L,
            posts
                .poll(5, TimeUnit.SECONDS)!!
                .lines
                .single()
                .sequenceId(),
        )
    }

    @Test
    fun anOversizedEventThatFailedIsSentAgain() {
        acceptSocket = true
        postCode = 500
        uploader().start(options(maxSocketMessageBytes = 500), platform)
        recorder.send(meta(1_000))
        assertEquals(listOf(null, 0L), List(2) { message().sequenceId() })
        recorder.send(snapshot(1_001, filler = "y".repeat(600)))
        assertEquals(
            1L,
            posts
                .poll(5, TimeUnit.SECONDS)!!
                .lines
                .single()
                .sequenceId(),
        )

        // It is tried again by POST until the backend takes it, and never goes over the open socket.
        assertEquals(
            1L,
            posts
                .poll(5, TimeUnit.SECONDS)!!
                .lines
                .first()
                .sequenceId(),
        )
        postCode = 200
        // What was already on its way when the backend recovered may still have failed.
        Thread.sleep(600)
        posts.clear()
        recorder.send(change(1_100))
        assertEquals(2L, message().sequenceId())
        assertNull(posts.poll(500, TimeUnit.MILLISECONDS))
    }

    @Test
    fun aRequestWithNoAnswerInTimeIsSentAgain() {
        postDelay = 1_000
        uploader().start(options(requestTimeout = 200), platform)
        recorder.send(meta(1_000))
        val first = posts.poll(5, TimeUnit.SECONDS)!!
        assertEquals(first.body, posts.poll(5, TimeUnit.SECONDS)!!.body)
    }

    @Test
    fun theRequestTimeoutIsTheOnlyLimitOnARequest() {
        val client = postClient(OkHttpClient(), AllowedRedirects.ANY, timeout = 60_000)
        assertEquals(60_000, client.callTimeoutMillis)
        // OkHttp's own limits would end the request after 10 seconds without a byte.
        assertEquals(listOf(0, 0, 0), listOf(client.connectTimeoutMillis, client.readTimeoutMillis, client.writeTimeoutMillis))
        assertEquals(Int.MAX_VALUE, postClient(OkHttpClient(), AllowedRedirects.ANY, timeout = Long.MAX_VALUE).callTimeoutMillis)
    }

    @Test
    fun theWaitIsNeverShorterThanTheSendInterval() {
        postCode = 500
        uploader().start(options(sendInterval = 400, maxRetryInterval = 1), platform)
        recorder.send(meta(1_000))
        posts.poll(5, TimeUnit.SECONDS)!!
        assertNull(posts.poll(250, TimeUnit.MILLISECONDS))
        assertNotNull(posts.poll(5, TimeUnit.SECONDS))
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
}
