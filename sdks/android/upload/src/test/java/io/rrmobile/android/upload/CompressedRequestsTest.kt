package io.rrmobile.android.upload

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.concurrent.TimeUnit

/** The option `compressRequests` (specs/api/uploader.md, "Compressed requests"). */
class CompressedRequestsTest : UploaderHarness() {
    private fun post(): Post = posts.poll(5, TimeUnit.SECONDS) ?: error("No POST arrived")

    @Test
    fun aRequestIsCompressed() {
        uploader().start(options(compressRequests = true), platform)
        recorder.send(meta(1_000))
        recorder.send(snapshot(1_001, filler = "\u20ac and words. ".repeat(300)))

        val post = post()
        assertEquals("gzip", post.encoding)
        assertTrue("${post.sent}", post.sent < 1_000)
        assertEquals(listOf(null, 0L, 1L), post.lines.map { it.sequenceId() })
        assertTrue(post.body.contains("\u20ac and words. \u20ac"))
        assertTrue(post.contentType!!.startsWith("application/x-ndjson"))
        assertEquals("Bearer key_1", post.authorization)
        assertTrue(errors.isEmpty())
    }

    @Test
    fun aShortRequestAndOneWithoutTheOptionAreNot() {
        uploader().start(options(compressRequests = true), platform)
        recorder.send(meta(1_000))
        assertNull(post().encoding)

        val other = uploader()
        other.start(options(), platform)
        recorder.send(meta(2_000))
        recorder.send(snapshot(2_001, filler = "x".repeat(5_000)))
        assertNull(post().encoding)
    }

    @Test
    fun aRequestHoldsAsManyEventsAsWithoutTheOption() {
        uploader().start(options(sendInterval = 200, maxRequestBytes = 3_000, compressRequests = true), platform)
        recorder.send(meta(1_000))
        repeat(6) { recorder.send(change(1_100L + it, filler = "x".repeat(1_200))) }

        val all = ArrayList<Post>()
        while (all.sumOf { it.lines.size } < 8) all += post()
        assertTrue(all.size >= 3)
        for (post in all) assertTrue(post.body.toByteArray().size <= 3_000)
    }

    @Test
    fun aBackendThatDoesNotReadItGetsTheSameEventsAtOnce() {
        for (status in listOf(400, 415)) {
            compressedPostCode = status
            errors.clear()
            // The next try would come after 600 ms.
            val uploader = uploader()
            uploader.start(options(sendInterval = 300, maxRetryInterval = 60_000, compressRequests = true), platform)
            recorder.send(meta(1_000))
            recorder.send(snapshot(1_001, filler = "x".repeat(5_000)))
            val first = post()
            val asked = System.nanoTime()
            val second = post()
            assertTrue(TimeUnit.NANOSECONDS.toMillis(System.nanoTime() - asked) < 250)
            assertEquals(listOf("gzip", null), listOf(first.encoding, second.encoding))
            assertEquals(first.body, second.body)

            recorder.send(change(1_100, filler = "x".repeat(5_000)))
            assertNull(post().encoding)
            assertEquals(1, errors.size)
            assertTrue(errors.single().message!!.contains("$status"))
            assertNull(posts.poll(500, TimeUnit.MILLISECONDS))
            uploader.stop(true)
            assertEquals("close-permanent", post().lines.last().tag())
        }
    }

    @Test
    fun anotherFailureIsTriedAgainCompressed() {
        postCode = 500
        uploader().start(options(compressRequests = true), platform)
        recorder.send(meta(1_000))
        recorder.send(snapshot(1_001, filler = "x".repeat(5_000)))
        assertEquals("gzip", post().encoding)
        assertEquals("gzip", post().encoding)
        assertTrue(errors.isEmpty())
    }

    @Test
    fun theLastRequestAfterAStopFallsBackToo() {
        compressedPostCode = 415
        val uploader = uploader()
        uploader.start(options(sendInterval = 60_000, compressRequests = true), platform)
        recorder.send(meta(1_000))
        recorder.send(snapshot(1_001, filler = "x".repeat(5_000)))
        uploader.stop(true)
        assertEquals("gzip", post().encoding)
        val last = post()
        assertNull(last.encoding)
        assertEquals("close-permanent", last.lines.last().tag())
        assertNull(posts.poll(300, TimeUnit.MILLISECONDS))
    }

    @Test
    fun anOversizedEventIsCompressedAndKeepsItThroughARedirect() {
        acceptSocket = true
        redirectPostsTo = "/moved"
        uploader().start(options(maxSocketMessageBytes = 2_000, compressRequests = true), platform)
        recorder.send(meta(1_000))
        recorder.send(snapshot(1_001, filler = "x".repeat(5_000)))
        val post = post()
        assertEquals("/moved", post.path)
        assertEquals("gzip", post.encoding)
        assertEquals(1L, post.lines.single().sequenceId())
    }

    @Test
    fun itIsTriedAgainAfterTheNextStart() {
        compressedPostCode = 415
        val uploader = uploader()
        repeat(2) {
            uploader.start(options(compressRequests = true), platform)
            recorder.send(meta(1_000))
            recorder.send(snapshot(1_001, filler = "x".repeat(5_000)))
            assertEquals("gzip", post().encoding)
            assertNull(post().encoding)
            uploader.stop(true)
            assertNull(post().encoding)
        }
        assertEquals(2, errors.size)
    }
}
