package io.rrmobile.demo.views.catalog.scrolling

import android.content.Context
import android.util.AttributeSet
import android.view.MotionEvent
import android.widget.FrameLayout

/**
 * A frame whose content keeps every drag that starts inside it: the page around it never takes
 * the drag for its own scrolling.
 *
 * Most lists share a drag with the page through nested scrolling, and need no such frame. This one
 * is for what cannot share: a list that has to feel the pull past its own end (pull to refresh,
 * the overscroll effect), a scroll bar thumb that is dragged, and old widgets that know nothing
 * of nested scrolling.
 */
class KeepDragLayout @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : FrameLayout(context, attrs) {

    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        if (event.actionMasked == MotionEvent.ACTION_DOWN) {
            parent?.requestDisallowInterceptTouchEvent(true)
        }
        return super.dispatchTouchEvent(event)
    }
}
