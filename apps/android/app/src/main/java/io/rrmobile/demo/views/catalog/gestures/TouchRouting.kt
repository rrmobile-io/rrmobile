package io.rrmobile.demo.views.catalog.gestures

import android.content.Context
import android.util.AttributeSet
import android.view.MotionEvent
import android.view.ViewConfiguration
import com.google.android.material.card.MaterialCardView
import kotlin.math.abs
import kotlin.math.hypot

/**
 * GES-V03: a card that drags sideways inside the section's vertical scroll, and says who ended up
 * with each drag.
 *
 * The page takes a drag for itself as soon as the finger has gone up or down further than the
 * touch slop, and the card then gets a cancel. With [keepDrag], the card asks its parents not to
 * take the drag (requestDisallowInterceptTouchEvent) once it has started moving sideways, and
 * keeps it to the end. Let go, the card slides back.
 */
class SideDragCard @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : MaterialCardView(context, attrs) {

    var keepDrag = false

    /** Called with what happened to a drag. */
    var onReport: ((String) -> Unit)? = null

    private val touchSlop = ViewConfiguration.get(context).scaledTouchSlop
    private var downX = 0f
    private var dragging = false

    override fun onTouchEvent(event: MotionEvent): Boolean {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                animate().cancel()
                // Raw coordinates: the card moves under the finger, so its own would shift.
                downX = event.rawX
                dragging = false
            }
            MotionEvent.ACTION_MOVE -> {
                val moved = event.rawX - downX
                if (!dragging && abs(moved) > touchSlop) {
                    dragging = true
                    if (keepDrag) parent?.requestDisallowInterceptTouchEvent(true)
                    onReport?.invoke("dragging sideways")
                }
                if (dragging) translationX = moved
            }
            MotionEvent.ACTION_UP -> {
                if (dragging) onReport?.invoke("kept the drag to the end, ${inDp(abs(translationX))} dp sideways")
                animate().translationX(0f)
            }
            MotionEvent.ACTION_CANCEL -> {
                onReport?.invoke("lost the drag to the page, which scrolls now")
                animate().translationX(0f)
            }
        }
        return true
    }
}

/**
 * GES-V03: a frame that lets its child, a button, have a touch until the finger has gone further
 * than the touch slop, then takes the drag from it in onInterceptTouchEvent. The button gets a
 * cancel and is not clicked; the frame moves it with the finger, and lets it slide back.
 */
class StealingFrame @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : GestureFrameLayout(context, attrs) {

    /** Called with what the frame did. */
    var onReport: ((String) -> Unit)? = null

    private var downX = 0f
    private var downY = 0f

    override fun onInterceptTouchEvent(event: MotionEvent): Boolean {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                downX = event.x
                downY = event.y
                getChildAt(0)?.animate()?.cancel()
            }
            MotionEvent.ACTION_MOVE -> {
                val moved = hypot(event.x - downX, event.y - downY)
                if (moved > touchSlop) {
                    onReport?.invoke("the frame took the drag from the button after ${inDp(moved)} dp")
                    return true
                }
            }
        }
        return false
    }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        val child = getChildAt(0) ?: return false
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                // A touch beside the button: the frame has it from the start.
                downX = event.x
                downY = event.y
                onReport?.invoke("the frame got the touch, beside the button")
            }
            MotionEvent.ACTION_MOVE -> {
                child.translationX = event.x - downX
                child.translationY = event.y - downY
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                val moved = hypot(child.translationX, child.translationY)
                if (moved > 0f) onReport?.invoke("the frame moved the button ${inDp(moved)} dp, then let go")
                child.animate().translationX(0f).translationY(0f)
            }
        }
        return true
    }
}
