package io.rrmobile.kmp.compose.internal

import kotlin.time.TimeSource

/** The time the reader goes by, in milliseconds from a start of its own. A test sets it. */
internal object ReaderClock {
    private val start = TimeSource.Monotonic.markNow()

    var now: () -> Long = { start.elapsedNow().inWholeMilliseconds }

    fun reset() {
        now = { start.elapsedNow().inWholeMilliseconds }
    }
}
