package io.rrmobile.android.internal.views

import android.view.View

/**
 * Puts into [out] where the window of [root] is on the screen, in pixels. A keyboard can push what is
 * in a window up, as `adjustPan` asks for. The window stays where it is, and only
 * [View.getLocationOnScreen] of its root view moves, by as much as [View.getLocationInWindow] says.
 */
internal fun windowOnScreen(
    root: View,
    out: IntArray,
) {
    root.getLocationInWindow(out)
    val pushedX = out[0]
    val pushedY = out[1]
    root.getLocationOnScreen(out)
    out[0] -= pushedX
    out[1] -= pushedY
}
