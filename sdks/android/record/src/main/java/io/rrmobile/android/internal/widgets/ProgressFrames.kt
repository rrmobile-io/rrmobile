package io.rrmobile.android.internal.widgets

import android.os.SystemClock
import android.view.View
import io.rrmobile.android.internal.Wireframe
import io.rrmobile.android.internal.views.ViewReading

/** Keeps the still frames of the progress indicators on the screen (feature spec 007, rule 26). */
internal class ProgressFrames {
    /**
     * The frame of a progress indicator, whose drawing can change on every frame while its value
     * stays the same (decision 0018). [since] is when its value or size last changed, [renewed]
     * whether it has been read again a second after that, and [still] whether this reading keeps
     * the frame: then the indicator holds [children], what it held when it was last read.
     */
    class Frame(
        val value: Float?,
        val width: Int,
        val height: Int,
        val since: Long,
        var seen: Int,
    ) {
        var renewed = false
        var still = false
        var children: MutableList<Wireframe>? = null

        fun fits(view: View): Boolean = width == view.width && height == view.height
    }

    /**
     * The frame of every progress indicator of the last reading. A frame holds wireframes, which
     * know their view, so the frames of views that are gone are dropped after every reading
     * ([forget]): nothing here keeps a view alive.
     */
    private val frames = HashMap<View, Frame>()

    /** Drops what is kept of the indicators that the reading numbered [walk] did not meet. */
    fun forget(walk: Int) {
        if (frames.isEmpty()) return
        val each = frames.values.iterator()
        while (each.hasNext()) if (each.next().seen != walk) each.remove()
    }

    /**
     * Whether a progress indicator keeps its frame. It is read when it appears, once more a second
     * later, and whenever its value or size changes, and keeps its frame in between. The second
     * reading keeps an animation from being held at its first frame, which can be nearly empty.
     * One that was not on the screen at the last reading is read anew: its frame is gone.
     */
    fun of(
        view: View,
        value: Float?,
        reading: ViewReading,
    ): Frame {
        val now = SystemClock.uptimeMillis()
        val last = frames[view]
        if (last == null || last.value != value || !last.fits(view)) {
            return Frame(value, view.width, view.height, now, reading.walk).also { frames[view] = it }
        }
        last.seen = reading.walk
        last.still = last.renewed || now - last.since < RENEW_AFTER
        if (!last.still) last.renewed = true
        return last
    }

    private companion object {
        /** How long after a progress indicator appears, or changes, it is read once more, in milliseconds. */
        const val RENEW_AFTER = 1000L
    }
}
