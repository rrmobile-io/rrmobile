package io.rrmobile.android

import io.rrmobile.android.internal.Json

/**
 * One recorded event, in rrweb's envelope: [type], [data] and [timestamp].
 *
 * What [data] holds for each [type] is defined in specs/format/events.md.
 * Its values are strings, numbers, booleans, lists and maps with string keys.
 */
public class Event(
    /** One of rrweb's `EventType` numbers. */
    public val type: Int,
    public val data: Map<String, Any?>,
    /** Milliseconds since the Unix epoch, taken when the event happened. */
    public val timestamp: Long,
) {
    /** The event as one JSON object. */
    public fun toJson(): String =
        Json.write(
            linkedMapOf("type" to type, "data" to data, "timestamp" to timestamp),
        )

    override fun toString(): String = toJson()
}
