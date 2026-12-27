package io.rrmobile.android.internal

/**
 * Tells whose mark it is when Android says that a guest's view is sensitive (feature spec 012,
 * rule 55): the toolkit's own, for content the guest masks itself, or the app's, which hides
 * all of the view. The two arrive by different ways and in either order, so for a second after
 * one of them changed the other is waited for. It knows nothing about Android, so it is tested on
 * the JVM. Main thread only.
 */
internal class GuestSensitiveMark {
    /** When the view was first seen marked with no word of the guest's, or 0. */
    private var since = 0L

    /** The mark is the toolkit's, for as long as the view has it and the guest says so. */
    private var own = false

    /** When the guest was first seen to say no more, while the view still had the toolkit's mark, or 0. */
    private var ending = 0L

    fun reset() {
        since = 0L
        own = false
        ending = 0L
    }

    /**
     * In each reading of the guest's view. True when the view is [marked] as sensitive and the
     * mark is not the toolkit's: the view must not show. [said] is the guest's word that it
     * shows sensitive content, and [now] the time in milliseconds.
     */
    fun hides(
        marked: Boolean,
        said: Boolean,
        now: Long,
    ): Boolean {
        when {
            !marked -> reset()
            own -> keep(said, now)
            said && (since == 0L || now - since < WAIT_MS) -> own = true
        }
        val hides = marked && !own
        if (hides && since == 0L) since = now
        return hides
    }

    /** The mark was the toolkit's in the reading before. It is for a second after the guest says no more. */
    private fun keep(
        said: Boolean,
        now: Long,
    ) {
        if (said) {
            ending = 0L
        } else if (ending == 0L) {
            ending = now
        }
        own = said || now - ending < WAIT_MS
    }

    private companion object {
        const val WAIT_MS = 1_000L
    }
}
