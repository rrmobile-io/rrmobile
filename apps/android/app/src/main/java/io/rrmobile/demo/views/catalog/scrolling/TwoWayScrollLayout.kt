package io.rrmobile.demo.views.catalog.scrolling

import android.content.Context
import android.os.Bundle
import android.os.Parcelable
import android.util.AttributeSet
import android.view.GestureDetector
import android.view.MotionEvent
import android.view.View
import android.widget.FrameLayout
import android.widget.OverScroller
import androidx.core.os.BundleCompat

/**
 * A view that scrolls its one child in both directions at once (SCR-15). It moves nothing but its
 * own scroll offset: a GestureDetector turns the finger's moves into `scrollTo`, and an
 * OverScroller carries a fling on.
 *
 * The position is counted from the start edge, so it reads the same in a right-to-left layout.
 */
class TwoWayScrollLayout @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : FrameLayout(context, attrs) {

    /** Called with how far the content has moved from its start edge and from its top, in pixels. */
    var onMoved: ((across: Int, down: Int) -> Unit)? = null

    private val scroller = OverScroller(context)

    /** A position to go to once the view knows its size: the one that was saved, or the start. */
    private var pendingAcross: Int? = 0
    private var pendingDown = 0

    private val maxX: Int get() = ((getChildAt(0)?.width ?: 0) - width).coerceAtLeast(0)
    private val maxY: Int get() = ((getChildAt(0)?.height ?: 0) - height).coerceAtLeast(0)
    private val isRtl: Boolean get() = layoutDirection == View.LAYOUT_DIRECTION_RTL

    private val gestures = GestureDetector(
        context,
        object : GestureDetector.SimpleOnGestureListener() {
            override fun onDown(event: MotionEvent): Boolean {
                scroller.forceFinished(true)
                return true
            }

            override fun onScroll(first: MotionEvent?, current: MotionEvent, distanceX: Float, distanceY: Float): Boolean {
                moveTo(scrollX + distanceX.toInt(), scrollY + distanceY.toInt())
                return true
            }

            override fun onFling(first: MotionEvent?, current: MotionEvent, velocityX: Float, velocityY: Float): Boolean {
                scroller.fling(scrollX, scrollY, -velocityX.toInt(), -velocityY.toInt(), 0, maxX, 0, maxY)
                postInvalidateOnAnimation()
                return true
            }
        },
    )

    /** The child is as large as it wants to be, however small this view is. */
    override fun measureChildWithMargins(child: View, parentWidth: Int, widthUsed: Int, parentHeight: Int, heightUsed: Int) {
        val unspecified = MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED)
        child.measure(unspecified, unspecified)
    }

    override fun onLayout(changed: Boolean, left: Int, top: Int, right: Int, bottom: Int) {
        // The child lies from this view's left edge on, in either layout direction.
        getChildAt(0)?.let { it.layout(0, 0, it.measuredWidth, it.measuredHeight) }
        val across = pendingAcross
        if (across != null) {
            pendingAcross = null
            moveTo(if (isRtl) maxX - across else across, pendingDown)
        } else {
            moveTo(scrollX, scrollY)
        }
    }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        // The page around this view scrolls too: it must not take the drag.
        if (event.actionMasked == MotionEvent.ACTION_DOWN) parent?.requestDisallowInterceptTouchEvent(true)
        return gestures.onTouchEvent(event)
    }

    override fun computeScroll() {
        if (scroller.computeScrollOffset()) {
            moveTo(scroller.currX, scroller.currY)
            postInvalidateOnAnimation()
        }
    }

    private fun moveTo(x: Int, y: Int) {
        val newX = x.coerceIn(0, maxX)
        val newY = y.coerceIn(0, maxY)
        scrollTo(newX, newY)
        onMoved?.invoke(if (isRtl) maxX - newX else newX, newY)
    }

    override fun onSaveInstanceState(): Parcelable = Bundle().apply {
        putParcelable(KEY_SUPER, super.onSaveInstanceState())
        putInt(KEY_ACROSS, pendingAcross ?: if (isRtl) maxX - scrollX else scrollX)
        putInt(KEY_DOWN, if (pendingAcross != null) pendingDown else scrollY)
    }

    override fun onRestoreInstanceState(state: Parcelable?) {
        val bundle = state as? Bundle
        super.onRestoreInstanceState(bundle?.let { BundleCompat.getParcelable(it, KEY_SUPER, Parcelable::class.java) })
        if (bundle != null) {
            pendingAcross = bundle.getInt(KEY_ACROSS)
            pendingDown = bundle.getInt(KEY_DOWN)
            requestLayout()
        }
    }

    private companion object {
        const val KEY_SUPER = "super"
        const val KEY_ACROSS = "across"
        const val KEY_DOWN = "down"
    }
}
