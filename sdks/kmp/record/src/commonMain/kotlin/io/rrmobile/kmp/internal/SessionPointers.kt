@file:OptIn(RRMobileInternalApi::class)

package io.rrmobile.kmp.internal

import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.Sampling
import io.rrmobile.kmp.TouchInteraction

/** A pointer that is down. */
private class Held(
    val pointerId: Int,
    val device: Int,
    var x: Double,
    var y: Double,
    var id: Int,
)

/** One recorded place of a pointer. */
private class Position(
    val x: Double,
    val y: Double,
    val id: Int,
    val at: Long,
    val pointerId: Int,
    val mouse: Boolean,
)

/**
 * The presses, releases and moves of the pointers of one recording, as the events of the format
 * (feature spec 013, "Pointers on the desktop"). Touched only by the thread that makes the events.
 */
internal class SessionPointers(
    private val sampling: Sampling,
    /** Emits an incremental event with this data, at this time. */
    private val send: (Map<String, Any?>, Long) -> Unit,
    /** Asks for [moves] after so many milliseconds. */
    private val later: (Long) -> Unit,
) {
    private val held = LinkedHashMap<Long, Held>()

    /** The positions that wait to be emitted together, oldest first. */
    private val trail = ArrayList<Position>()

    /** When each pointer's last position was taken, and its newest place since. */
    private val takenAt = HashMap<Long, Long>()
    private val newest = HashMap<Long, Position>()
    private var movesDue = false

    /** A press, a release or a move of a pointer (feature spec 013, "Pointers on the desktop"). */
    fun take(
        sample: PointerSample,
        reading: Reading,
        timestamp: Long,
    ) {
        // The wireframe under a pointer is looked up in the last reading.
        val hit = HitTest.at(reading.root, sample.x, sample.y)
        val x = sample.x
        val y = sample.y
        when (sample.action) {
            PointerAction.Press -> {
                if (sample.key in held) return
                // A press outside everything that is recorded is not the recording's.
                val target = hit ?: return
                // The lowest number that no pointer on the screen has.
                var pointerId = 0
                while (held.values.any { it.pointerId == pointerId }) pointerId++
                held[sample.key] = Held(pointerId, sample.device, x, y, target)
                interaction(TouchInteraction.TouchStart, target, x, y, sample.device, pointerId, timestamp)
            }

            PointerAction.Release, PointerAction.Cancel -> {
                val was = held.remove(sample.key) ?: return
                val kind = if (sample.action == PointerAction.Release) TouchInteraction.TouchEnd else TouchInteraction.TouchCancel
                interaction(kind, hit ?: RecordingSession.ROOT_ID, x, y, was.device, was.pointerId, timestamp)
                // The system gives a finger a new key each time it comes down.
                takenAt.remove(sample.key)
            }

            PointerAction.Move -> {
                val interval = sampling.touchMove ?: return
                val was = held[sample.key]
                val mouse = sample.device == PointerSample.MOUSE
                // A mouse is followed with no button down too, while it is over what is recorded.
                if (was == null && (!mouse || hit == null)) return
                val position = Position(x, y, hit ?: RecordingSession.ROOT_ID, timestamp, was?.pointerId ?: 0, mouse)
                if (was != null) {
                    was.x = x
                    was.y = y
                    was.id = position.id
                }
                val taken = takenAt[sample.key]
                if (taken == null || timestamp - taken >= interval) {
                    takenAt[sample.key] = timestamp
                    newest.remove(sample.key)
                    trail.add(position)
                } else {
                    // Kept, so that where the pointer came to rest is recorded as well.
                    newest[sample.key] = position
                }
                if (!movesDue) {
                    movesDue = true
                    later(sampling.touchMoveCallback.coerceAtLeast(0))
                }
            }
        }
    }

    /** The time [later] was asked for has come. */
    fun moves(timestamp: Long) {
        movesDue = false
        flush(timestamp)
    }

    fun cancel(timestamp: Long) {
        for (was in held.values.toList()) {
            interaction(
                TouchInteraction.TouchCancel,
                was.id,
                was.x,
                was.y,
                was.device,
                was.pointerId,
                timestamp,
            )
        }
        held.clear()
        flush(timestamp)
        takenAt.clear()
    }

    private fun interaction(
        kind: TouchInteraction,
        id: Int,
        x: Double,
        y: Double,
        device: Int,
        pointerId: Int,
        timestamp: Long,
    ) {
        // The way to a press or a release comes before it.
        flush(timestamp)
        if (!sampling.touchInteraction || sampling.touchInteractions[kind] == false) return
        send(
            linkedMapOf(
                "source" to SOURCE_TOUCH_INTERACTION,
                "type" to kind.number,
                "id" to id,
                "x" to Wireframe.point(x),
                "y" to Wireframe.point(y),
                "pointerType" to device,
                "pointerId" to pointerId,
            ),
            timestamp,
        )
    }

    /**
     * Emits the positions collected so far: a mouse's as a mouse move, with a button down or
     * not, as rrweb records them, and a finger's and a pen's as a touch move (specs/format/events.md).
     */
    private fun flush(timestamp: Long) {
        for ((key, position) in newest) {
            takenAt[key] = position.at
            trail.add(position)
        }
        newest.clear()
        if (trail.isEmpty()) return
        trail.sortBy { it.at }
        for (mouse in listOf(true, false)) {
            val positions =
                trail.filter { it.mouse == mouse }.map { position ->
                    val map =
                        linkedMapOf<String, Any?>(
                            "x" to Wireframe.point(position.x),
                            "y" to Wireframe.point(position.y),
                            "id" to position.id,
                            "timeOffset" to minOf(position.at - timestamp, 0L),
                        )
                    if (!mouse && position.pointerId != 0) map["pointerId"] = position.pointerId
                    map
                }
            if (positions.isEmpty()) continue
            send(
                linkedMapOf("source" to if (mouse) SOURCE_MOUSE_MOVE else SOURCE_TOUCH_MOVE, "positions" to positions),
                timestamp,
            )
        }
        trail.clear()
    }
}
