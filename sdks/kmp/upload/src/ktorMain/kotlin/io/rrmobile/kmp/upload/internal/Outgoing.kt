package io.rrmobile.kmp.upload.internal

import kotlin.random.Random

/** The waits of specs/api/uploader.md, "Sending", that are not options. They are rrweb's; tests use shorter times. */
internal class Timing(
    /** The least a wait or a time limit among the options may be, in milliseconds. */
    val leastWait: Long = 1_000,
    /** The first wait before the WebSocket is opened again. */
    val reconnectFirst: Long = 500 + Random.nextLong(1001),
    /** The wait doubles this many times at most. */
    val reconnectDoublings: Int = 6,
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
