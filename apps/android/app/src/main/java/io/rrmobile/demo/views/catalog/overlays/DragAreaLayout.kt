package io.rrmobile.demo.views.catalog.overlays

import android.content.Context
import android.graphics.Rect
import android.util.AttributeSet
import android.view.MotionEvent
import android.view.View
import android.widget.FrameLayout

/**
 * A frame around something that is dragged up and down inside the scrolling page: a sheet, the
 * handle of a drawer. A touch that starts on one of [dragViews] stays with what is inside this
 * frame; without it the page would take the drag and scroll.
 */
class DragAreaLayout @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : FrameLayout(context, attrs) {

    /** The views inside this frame that a drag belongs to. */
    var dragViews: List<View> = emptyList()

    private val bounds = Rect()

    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        if (event.actionMasked == MotionEvent.ACTION_DOWN && dragViews.any { isOn(it, event) }) {
            // Asked of the parent, not from inside: a CoordinatorLayout in this frame would
            // take the same request as a reason to stop its own sheet.
            parent?.requestDisallowInterceptTouchEvent(true)
        }
        return super.dispatchTouchEvent(event)
    }

    private fun isOn(view: View, event: MotionEvent): Boolean {
        if (!view.isShown) return false
        bounds.set(0, 0, view.width, view.height)
        offsetDescendantRectToMyCoords(view, bounds)
        return bounds.contains(event.x.toInt(), event.y.toInt())
    }
}
