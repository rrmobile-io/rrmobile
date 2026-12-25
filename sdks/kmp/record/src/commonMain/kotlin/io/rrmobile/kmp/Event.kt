package io.rrmobile.kmp

import io.rrmobile.kmp.internal.Json

/**
 * One event of a recording, in rrweb's envelope (specs/format/events.md).
 *
 * [data] holds only strings, numbers, booleans, lists and maps.
 */
public class Event(
    public val type: Int,
    public val data: Map<String, Any?>,
    public val timestamp: Long,
) {
    /** The event as one JSON object. */
    public fun toJson(): String =
        Json.write(
            linkedMapOf("type" to type, "data" to data, "timestamp" to timestamp),
        )

    override fun toString(): String = toJson()
}

/** What `recordAsFlow` delivers: an event, and whether it belongs to a checkout. */
public data class RecordedEvent(
    val event: Event,
    val isCheckout: Boolean,
)

/** An annotation a developer adds to a recording (specs/api/recorder.md). */
public sealed class Annotation {
    public class Caption(
        public val text: String? = null,
    ) : Annotation()

    public class TimelineMarker(
        public val text: String,
    ) : Annotation()
}

/** Stops the recording that returned it. */
public fun interface StopHandle {
    public operator fun invoke()
}

/**
 * Marks a declaration that only the SDK's own artifacts use, such as the way the Compose reader
 * in `record-compose` reaches a recording that `record` started. It can change in any release.
 */
@RequiresOptIn(level = RequiresOptIn.Level.ERROR, message = "Internal to the rrmobile Kotlin Multiplatform SDK.")
@Retention(AnnotationRetention.BINARY)
@Target(
    AnnotationTarget.CLASS,
    AnnotationTarget.FUNCTION,
    AnnotationTarget.PROPERTY,
    AnnotationTarget.TYPEALIAS,
    AnnotationTarget.CONSTRUCTOR,
)
public annotation class RRMobileInternalApi
