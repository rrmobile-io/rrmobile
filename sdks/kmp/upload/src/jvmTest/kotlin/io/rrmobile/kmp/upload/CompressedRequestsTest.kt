package io.rrmobile.kmp.upload

import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.runCurrent
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/** The option `compressRequests` (specs/api/uploader.md, "Compressed requests"). */
class CompressedRequestsTest {
    private val long = mapOf("text" to "x".repeat(2_000))

    private fun Bench.withoutSocket(on: Boolean = true) {
        network.opens = false
        start(options { compressRequests = on })
        begin()
    }

    @Test
    fun aLongRequestIsCompressedAndAShortOneIsNot() =
        bench { b ->
            b.withoutSocket()
            advanceTimeBy(5_001)
            b.emit(INCREMENTAL, long)
            advanceTimeBy(5_001)
            assertEquals(listOf(false, true), b.network.posts.map { it.compressed })
            assertTrue(b.errors.isEmpty())
        }

    @Test
    fun nothingIsCompressedWithoutTheOption() =
        bench { b ->
            b.withoutSocket(on = false)
            b.emit(INCREMENTAL, long)
            advanceTimeBy(5_001)
            assertEquals(listOf(false), b.network.posts.map { it.compressed })
        }

    @Test
    fun aBackendThatDoesNotReadItGetsTheSameEventsAtOnce() {
        for (status in listOf(400, 415)) {
            bench { b ->
                b.network.compressedStatus = status
                b.withoutSocket()
                b.emit(INCREMENTAL, long)
                advanceTimeBy(5_001)
                assertEquals(listOf(true, false), b.network.posts.map { it.compressed })
                assertEquals(b.network.posts[0].body, b.network.posts[1].body)
                b.emit(INCREMENTAL, long)
                advanceTimeBy(5_001)
                assertEquals(listOf(true, false, false), b.network.posts.map { it.compressed })
                assertEquals(1, b.errors.size)
                assertTrue("$status" in b.errors.single())
                // The next start tries it again.
                b.uploader.stop(true)
                b.withoutSocket()
                b.emit(INCREMENTAL, long)
                advanceTimeBy(5_001)
                assertEquals(true, b.network.posts[b.network.posts.size - 2].compressed)
                assertEquals(2, b.errors.size)
            }
        }
    }

    @Test
    fun anotherFailureIsTriedAgainCompressed() =
        bench { b ->
            b.network.compressedStatus = 500
            b.withoutSocket()
            b.emit(INCREMENTAL, long)
            advanceTimeBy(15_002)
            assertEquals(listOf(true, true), b.network.posts.map { it.compressed })
            assertTrue(b.errors.isEmpty())
        }

    @Test
    fun theLastRequestAfterAStopFallsBackToo() =
        bench { b ->
            b.network.compressedStatus = 415
            b.withoutSocket()
            b.emit(INCREMENTAL, long)
            b.uploader.stop(true)
            runCurrent()
            assertEquals(listOf(true, false), b.network.posts.map { it.compressed })
            assertTrue("close-permanent" in b.network.posts[1].body)
        }
}
