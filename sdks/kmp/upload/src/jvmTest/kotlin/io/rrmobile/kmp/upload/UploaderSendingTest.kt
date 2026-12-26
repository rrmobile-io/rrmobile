package io.rrmobile.kmp.upload

import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.runCurrent
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

/** The options of the uploader that say how much is sent at a time, and when (specs/api/uploader.md, "Sending"). */
@OptIn(ExperimentalCoroutinesApi::class)
class UploaderSendingTest {
    private val filler = "y".repeat(600)

    private fun sequenceIds(lines: List<String>) =
        lines.map {
            SEQUENCE_ID
                .find(it)
                ?.groupValues
                ?.get(1)
                ?.toInt()
        }

    @Test
    fun theWaitsAreTheOnesOfTheOptions() =
        bench { b ->
            b.network.opens = false
            b.network.status = 500
            b.start(
                b.options {
                    sendInterval = 2_000
                    maxRetryInterval = 5_000
                },
            )
            b.begin()
            val times = ArrayList<Long>()
            repeat(4) { count ->
                while (b.network.posts.size == count) {
                    advanceTimeBy(1)
                    runCurrent()
                }
                times += testScheduler.currentTime
            }
            assertEquals(listOf(2_000L, 6_000L, 11_000L, 16_000L), times)
        }

    @Test
    fun theWaitIsNeverShorterThanTheSendInterval() =
        bench { b ->
            b.network.opens = false
            b.network.status = 500
            b.start(
                b.options {
                    sendInterval = 10_000
                    maxRetryInterval = 1_000
                },
            )
            b.begin()
            advanceTimeBy(19_999)
            assertEquals(1, b.network.posts.size)
            advanceTimeBy(2)
            assertEquals(2, b.network.posts.size)
        }

    @Test
    fun aRequestWithNoAnswerInTimeIsSentAgain() =
        bench { b ->
            b.network.opens = false
            b.network.hangs = true
            b.start(b.options { requestTimeout = 3_000 })
            b.begin()
            advanceTimeBy(5_001)
            assertEquals(1, b.network.posts.size)
            advanceTimeBy(2_998)
            assertTrue(b.log.none { it.contains("no answer") })
            advanceTimeBy(2)
            assertTrue(b.log.last().endsWith("no answer in 3000 ms"))
        }

    @Test
    fun oneRequestCarriesALimitedNumberOfBytes() =
        bench { b ->
            b.network.opens = false
            b.start(b.options { maxRequestBytes = 400 })
            b.begin()
            repeat(8) { b.emit(INCREMENTAL, mapOf("text" to "x".repeat(60))) }
            // Larger than a request may be: it travels alone.
            b.emit(INCREMENTAL, mapOf("text" to filler))
            b.emit(INCREMENTAL)
            advanceTimeBy(5_001)
            val posts = b.network.posts
            assertTrue(posts.size > 3)
            assertEquals(listOf(null) + (0..11).toList(), sequenceIds(posts.flatMap { it.lines }))
            for (post in posts) assertTrue(post.body.length <= 400 || post.lines.size == 1)
            assertEquals(1, posts.single { filler in it.body }.lines.size)
        }

    @Test
    fun anOversizedEventIsCountedInBytes() =
        bench { b ->
            b.start(b.options { maxSocketMessageBytes = 500 })
            b.begin()
            // Fewer than 500 characters, and more than 500 bytes.
            b.emit(INCREMENTAL, mapOf("text" to "\u20ac".repeat(200)))
            assertEquals(3, b.socket.sent.size)
            assertEquals(
                listOf<Int?>(2),
                sequenceIds(
                    b.network.posts
                        .single()
                        .lines,
                ),
            )
        }

    @Test
    fun anOversizedEventThatFailedIsSentAgainAndNeverUsesTheSocket() =
        bench { b ->
            b.start(b.options { maxSocketMessageBytes = 500 })
            b.begin()
            b.network.status = 500
            b.emit(INCREMENTAL, mapOf("text" to filler))
            assertEquals(1, b.network.posts.size)
            // What comes after it waits behind it, so that the backend gets the events in order.
            b.emit(INCREMENTAL)
            assertEquals(3, b.socket.sent.size)
            b.network.status = 200
            advanceTimeBy(5_001)
            assertEquals(2, b.network.posts.size)
            assertTrue(filler in b.network.posts[1].body)
            assertFalse(b.socket.sent.any { filler in it })
            // The socket takes over again.
            b.emit(INCREMENTAL)
            val sent = b.network.posts[1].lines + b.socket.sent.drop(3)
            assertEquals(listOf<Int?>(2, 3, 4), sequenceIds(sent))
            assertEquals(2, b.network.posts.size)
        }

    @Test
    fun aWrongNumberIsReportedAndTheRecordingStarts() =
        bench { b ->
            b.start(b.options { sendInterval = 999 })
            b.begin()
            assertEquals(listOf("sendInterval must be 1000 or more, but is 999; using the default"), b.errors)
            assertEquals(3, b.socket.sent.size)
        }

    private companion object {
        val SEQUENCE_ID = Regex("\"sequenceId\":([0-9]+)[}]$")
    }
}
