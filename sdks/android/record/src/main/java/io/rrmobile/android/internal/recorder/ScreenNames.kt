package io.rrmobile.android.internal.recorder

import android.app.Activity
import java.lang.ref.WeakReference

/** The name of the screen: the one the app gave, or the class of the activity in front. Main thread only. */
internal class ScreenNames(
    /** The name given with setScreenName. It holds until another activity comes to the front. */
    private var given: String?,
) {
    private var givenFor: WeakReference<Activity>? = null

    fun give(name: String) {
        given = name
        givenFor = null
    }

    /**
     * The name of the screen whose window belongs to [activity], with the activity the platform
     * resumed last, [resumed], while it stays resumed.
     *
     * A name set by hand belongs to one activity: the one the platform has resumed, or else
     * the one whose window is in front. The two differ for a moment when an activity closes:
     * the one below is resumed while the closing one still has its window on top. A name
     * set in that moment waits until its activity's window is in front.
     */
    fun of(
        activity: Activity?,
        resumed: Activity?,
    ): String {
        val owner = givenFor?.get()
        if (given != null) {
            if (givenFor == null) {
                givenFor = WeakReference(resumed ?: activity)
            } else if (owner !== activity && owner !== resumed) {
                // Another activity came to the front: the platform reports a new screen.
                given = null
                givenFor = null
            }
        }
        return given?.takeIf { givenFor?.get() === activity } ?: activity?.javaClass?.simpleName.orEmpty()
    }
}
