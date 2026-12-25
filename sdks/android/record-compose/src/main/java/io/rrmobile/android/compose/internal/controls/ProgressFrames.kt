package io.rrmobile.android.compose.internal.controls

import android.os.SystemClock
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.unit.IntSize
import io.rrmobile.android.internal.Control
import io.rrmobile.android.internal.Wireframe

/**
 * The frame of a progress indicator, whose drawing can change on every frame while its value
 * stays the same (decision 0018). [since] is when its value or size last changed, [renewed]
 * whether it has been read again a second after that, and [still] whether this reading keeps
 * the frame: then the indicator holds [children], what it held when it was last read.
 */
internal class HeldFrame(
    val value: Float?,
    val size: IntSize,
    val since: Long,
    var seen: Int,
) {
    var renewed = false
    var still = false
    var children: MutableList<Wireframe>? = null
}

/** Keeps the frame of each progress indicator between two readings of it. */
internal class ProgressFrames {
    /** Emptied of the views a reading did not reach, in [end]. */
    private val held = HashMap<Any, HeldFrame>()

    /** How many readings this one has seen. */
    private var walks = 0

    fun begin() {
        walks++
    }

    fun end() {
        held.values.removeAll { it.seen != walks }
    }

    /**
     * Whether a progress indicator keeps its frame. It is read when it appears, once more a second
     * later, and whenever its value or size changes, and keeps its frame in between. The second
     * reading keeps an animation from being held at its first frame, which can be nearly empty.
     */
    fun frameOf(
        node: LayoutInfo,
        control: Control,
    ): HeldFrame {
        val now = SystemClock.uptimeMillis()
        val size = node.coordinates.size
        val last = held[node]
        if (last == null || last.value != control.value ||
            last.size != size
        ) {
            return HeldFrame(control.value, size, now, walks).also { held[node] = it }
        }
        last.seen = walks
        last.still = last.renewed || now - last.since < RENEW_AFTER
        if (!last.still) last.renewed = true
        return last
    }

    private companion object {
        /** How long after a progress indicator appears, or changes, it is read once more, in milliseconds. */
        const val RENEW_AFTER = 1000L
    }
}
