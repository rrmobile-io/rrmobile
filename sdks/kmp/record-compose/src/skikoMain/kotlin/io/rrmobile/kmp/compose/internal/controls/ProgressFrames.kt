package io.rrmobile.kmp.compose.internal.controls

import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.unit.IntSize
import io.rrmobile.kmp.compose.internal.ReadState
import io.rrmobile.kmp.compose.internal.ReaderClock
import io.rrmobile.kmp.internal.Wireframe

/** How long after a progress indicator appears, or changes, it is read once more, in milliseconds. */
private const val RENEW_AFTER = 1000L

/**
 * The frame of a progress indicator, whose drawing can change on every frame while its value
 * stays the same (specs/platforms/android.md, "Controls", rule 4). [since] is when its value
 * or size last changed, [renewed] whether it has been read again a second after that, and
 * [still] whether this reading keeps the frame: the indicator is then [result], what the last
 * reading of it made, placed again by [box].
 */
internal class HeldFrame(
    val value: Any?,
    val size: IntSize,
    val since: Long,
) {
    var seen = 0
    var renewed = false
    var still = false
    var result: Wireframe? = null
    var box: LayoutCoordinates? = null
    var moveX = 0f
    var moveY = 0f

    /** The IDs the indicator and what it holds were given, which stay theirs while the frame is kept. */
    var keys: List<Long> = emptyList()
}

/** Keeps the frame of each progress indicator between two readings of it. */
internal class ProgressFrames(
    private val state: ReadState,
) {
    private val scale get() = state.scale
    private val tree get() = state.tree

    /** By the node's own number. A reading drops the ones it did not reach. */
    private val held = HashMap<Int, HeldFrame>()

    /** How many readings this reader has made. */
    private var walks = 0

    fun begin() {
        walks++
    }

    /** A progress indicator that left the screen is read again when it comes back. */
    fun end() {
        held.values.retainAll { it.seen == walks }
    }

    /**
     * Whether a progress indicator keeps its frame. It is read when it appears, once more a second
     * later, and whenever its value or size changes, and keeps its frame in between. The second
     * reading keeps an animation from being held at its first frame, which can be nearly empty.
     */
    fun frameOf(
        info: LayoutInfo,
        control: Control,
    ): HeldFrame {
        val now = ReaderClock.now()
        val value = control.props["value"]
        val size = info.coordinates.size
        val last = held[info.semanticsId]
        if (last == null || last.value != value || last.size != size) {
            return HeldFrame(value, size, now).also {
                it.seen = walks
                held[info.semanticsId] = it
            }
        }
        last.seen = walks
        last.still = last.renewed || now - last.since < RENEW_AFTER
        if (!last.still) last.renewed = true
        return last
    }

    /** The indicator as it was last read, where it is now. `null` when it has to be read again. */
    fun stillFrame(
        frame: HeldFrame,
        parent: LayoutCoordinates?,
    ): Wireframe? {
        val last = frame.result ?: return null
        val box = frame.box?.takeIf { it.isAttached } ?: return null
        // A reading is not changed once it was handed over: the indicator is a new wireframe that holds the same.
        val copy = Wireframe(last.id, last.type)
        val at = if (parent == null) Offset.Zero else tree.offset(box, parent)
        copy.x = ((at.x + frame.moveX) / scale).toDouble()
        copy.y = ((at.y + frame.moveY) / scale).toDouble()
        copy.width = last.width
        copy.height = last.height
        copy.props.putAll(last.props)
        copy.style.putAll(last.style)
        copy.children.addAll(last.children)
        copy.ignored = last.ignored
        state.live.addAll(frame.keys)
        state.capture?.addAll(frame.keys)
        frame.result = copy
        return copy
    }
}
