package io.rrmobile.android.upload.internal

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
