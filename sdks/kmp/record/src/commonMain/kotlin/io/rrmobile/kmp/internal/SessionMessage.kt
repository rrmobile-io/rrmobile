@file:OptIn(RRMobileInternalApi::class)

package io.rrmobile.kmp.internal

import io.rrmobile.kmp.Annotation
import io.rrmobile.kmp.RRMobileInternalApi

/** What [RecordingSession] is asked to do, in the order it was asked. */
internal sealed class SessionMessage(
    val timestamp: Long,
) {
    class Read(
        val reading: Reading,
        timestamp: Long,
    ) : SessionMessage(timestamp)

    class ScreenName(
        val name: String,
        timestamp: Long,
    ) : SessionMessage(timestamp)

    class Custom(
        val tag: String,
        val payload: Any?,
        timestamp: Long,
    ) : SessionMessage(timestamp)

    class Note(
        val annotation: Annotation,
        timestamp: Long,
    ) : SessionMessage(timestamp)

    class Plugin(
        val name: String,
        val payload: Any?,
        timestamp: Long,
    ) : SessionMessage(timestamp)

    class Snapshot(
        val isCheckout: Boolean,
        timestamp: Long,
    ) : SessionMessage(timestamp)

    class Lifecycle(
        val background: Boolean,
        timestamp: Long,
    ) : SessionMessage(timestamp)

    class Pointer(
        val sample: PointerSample,
        timestamp: Long,
    ) : SessionMessage(timestamp)

    class Moves(
        timestamp: Long,
    ) : SessionMessage(timestamp)

    class Due(
        timestamp: Long,
    ) : SessionMessage(timestamp)

    class NoRoot(
        timestamp: Long,
    ) : SessionMessage(timestamp)

    class Failed(
        val error: Throwable,
        timestamp: Long,
    ) : SessionMessage(timestamp)
}
