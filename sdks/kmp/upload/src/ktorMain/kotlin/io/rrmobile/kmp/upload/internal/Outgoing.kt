package io.rrmobile.kmp.upload.internal

import kotlin.random.Random

/** The numbers of specs/api/uploader.md, "Sending". They are rrweb's; tests use shorter times. */
internal class Timing(
    /** How long an event waits in the queue before the queue is looked at. */
    val postEvery: Long = 5_000,
    /** The longest wait after requests that failed. */
    val postEveryMax: Long = 60_000,
    /** A request that has no answer after this long has failed. */
    val postTimeout: Long = 30_000,
    /** The first wait before the WebSocket is opened again. */
    val reconnectFirst: Long = 500 + Random.nextLong(1001),
    /** The wait doubles this many times at most. */
    val reconnectDoublings: Int = 6,
    /** The most one request carries, unless a single event is larger. */
    val batchBytes: Int = 65_000,
    /** An event with more characters than this never goes over the WebSocket. */
    val socketLimit: Int = 1_000_000,
)

/** One event on its way to the backend. */
internal class Outgoing(
    val json: String,
    /** A `recording-meta` event. It is never dropped. */
    val isRecordingMeta: Boolean = false,
    /** A meta event. A checkout starts with one, so sending can carry on from it after a gap. */
    val isMeta: Boolean = false,
) {
    val bytes: Int = utf8Length(json)

    private companion object {
        fun utf8Length(text: String): Int {
            var count = 0
            var i = 0
            while (i < text.length) {
                val c = text[i]
                when {
                    c.code < 0x80 -> {
                        count += 1
                    }

                    c.code < 0x800 -> {
                        count += 2
                    }

                    c.isHighSurrogate() && i + 1 < text.length -> {
                        count += 4
                        i++
                    }

                    else -> {
                        count += 3
                    }
                }
                i++
            }
            return count
        }
    }
}
