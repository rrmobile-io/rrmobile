package io.rrmobile.android.upload.internal

import okhttp3.WebSocket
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
