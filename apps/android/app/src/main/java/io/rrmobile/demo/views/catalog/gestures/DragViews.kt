package io.rrmobile.demo.views.catalog.gestures

import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.os.Bundle
import android.os.Parcelable
import android.util.AttributeSet
import android.view.MotionEvent
import android.view.VelocityTracker
import android.view.View
import androidx.core.graphics.ColorUtils
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.customview.widget.ViewDragHelper
import androidx.dynamicanimation.animation.DynamicAnimation
import androidx.dynamicanimation.animation.SpringAnimation
import androidx.dynamicanimation.animation.SpringForce
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.themeColor
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.roundToInt
import com.google.android.material.R as MaterialR

/**
 * A track whose first child is a knob that moves sideways only, when it is dragged (GES-04 and
 * GES-11). The knob is placed by its translation.
 *
 * The knob starts at the start of the track and its position is measured from there, so in a
 * right-to-left layout it starts on the right. With [physical] it starts on the left whatever the
 * direction, as GES-11 needs: the screen's edges do not swap sides. With [showEdgeAreas] the track
 * tints the parts of the screen where a swipe is the system's back gesture.
 */
class KnobTrack @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : GestureFrameLayout(context, attrs) {

    var physical = false
    var showEdgeAreas = false
        set(value) {
            field = value
            setWillNotDraw(!value)
            invalidate()
        }

    /** Called with this track when the knob moves or a drag starts, and once when it is set. */
    var onChange: ((KnobTrack) -> Unit)? = null
        set(value) {
            field = value
            value?.invoke(this)
        }

    /** How far the knob is along the track, from 0 at the start to 1 at the end. */
    private var fraction = 0f

    /** Drags that started on the knob. */
    var drags = 0
        private set

    private var tracking = false
    private var dragging = false
    private var downX = 0f
    private var downFraction = 0f
    private val edgePaint = Paint().apply {
        color = ColorUtils.setAlphaComponent(context.themeColor(androidx.appcompat.R.attr.colorError), 0x33)
    }
    private val location = IntArray(2)

    private val knob: View? get() = getChildAt(0)
    private val room: Int get() = width - paddingLeft - paddingRight - (knob?.width ?: 0)
    private val mirrored: Boolean get() = !physical && layoutDirection == LAYOUT_DIRECTION_RTL

    /** How far the knob is from the start, in pixels. */
    val offset: Float get() = fraction * room

    override fun onLayout(changed: Boolean, left: Int, top: Int, right: Int, bottom: Int) {
        super.onLayout(changed, left, top, right, bottom)
        // The knob sits at the left; its translation moves it along.
        val knob = knob ?: return
        val y = (bottom - top - knob.measuredHeight) / 2
        knob.layout(paddingLeft, y, paddingLeft + knob.measuredWidth, y + knob.measuredHeight)
        place()
    }

    private fun place() {
        val knob = knob ?: return
        knob.translationX = if (mirrored) (1 - fraction) * room else fraction * room
    }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        val knob = knob ?: return false
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                val left = knob.left + knob.translationX
                tracking = event.x >= left - touchSlop && event.x <= left + knob.width + touchSlop
                dragging = false
                downX = event.x
                downFraction = fraction
                return tracking
            }
            MotionEvent.ACTION_MOVE -> if (tracking) {
                val moved = event.x - downX
                if (!dragging && abs(moved) > touchSlop) {
                    dragging = true
                    drags++
                }
                if (dragging && room > 0) {
                    fraction = (downFraction + (if (mirrored) -moved else moved) / room).coerceIn(0f, 1f)
                    place()
                    onChange?.invoke(this)
                }
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> tracking = false
        }
        return true
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        if (!showEdgeAreas) return
        val insets = ViewCompat.getRootWindowInsets(this)?.getInsets(WindowInsetsCompat.Type.systemGestures()) ?: return
        getLocationInWindow(location)
        val windowWidth = rootView.width
        val leftEnd = (insets.left - location[0]).toFloat()
        val rightStart = (windowWidth - insets.right - location[0]).toFloat()
        if (leftEnd > 0) canvas.drawRect(0f, 0f, leftEnd, height.toFloat(), edgePaint)
        if (insets.right > 0) canvas.drawRect(rightStart, 0f, width.toFloat(), height.toFloat(), edgePaint)
    }

    override fun onSaveInstanceState(): Parcelable = super.onSaveInstanceState().bundled {
        putFloat("fraction", fraction)
        putInt("drags", drags)
    }

    override fun onRestoreInstanceState(state: Parcelable?) {
        super.onRestoreInstanceState(state.baseState())
        val bundle = state as? Bundle ?: return
        fraction = bundle.getFloat("fraction")
        drags = bundle.getInt("drags")
        place()
        onChange?.invoke(this)
    }
}

/**
 * GES-04: a frame whose first child, a block in its middle, moves in any direction inside it. The
 * block moves only once the finger has gone further than the touch slop of ViewConfiguration, so
 * a tap does not shift it.
 */
class FreeDragFrame @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : GestureFrameLayout(context, attrs) {

    var onChange: ((FreeDragFrame) -> Unit)? = null
        set(value) {
            field = value
            value?.invoke(this)
        }

    private var tracking = false
    private var dragging = false
    private var downX = 0f
    private var downY = 0f
    private var startX = 0f
    private var startY = 0f

    private val block: View? get() = getChildAt(0)

    val moveX: Float get() = block?.translationX ?: 0f
    val moveY: Float get() = block?.translationY ?: 0f

    override fun onTouchEvent(event: MotionEvent): Boolean {
        val block = block ?: return false
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                val x = event.x - block.translationX
                val y = event.y - block.translationY
                tracking = x >= block.left && x <= block.right && y >= block.top && y <= block.bottom
                dragging = false
                downX = event.x
                downY = event.y
                startX = block.translationX
                startY = block.translationY
                return tracking
            }
            MotionEvent.ACTION_MOVE -> if (tracking) {
                if (!dragging && hypot(event.x - downX, event.y - downY) > touchSlop) dragging = true
                if (dragging) move(startX + event.x - downX, startY + event.y - downY)
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> tracking = false
        }
        return true
    }

    private fun move(x: Float, y: Float) {
        val block = block ?: return
        val limitX = ((width - block.width) / 2f).coerceAtLeast(0f)
        val limitY = ((height - block.height) / 2f).coerceAtLeast(0f)
        block.translationX = x.coerceIn(-limitX, limitX)
        block.translationY = y.coerceIn(-limitY, limitY)
        onChange?.invoke(this)
    }

    override fun onSaveInstanceState(): Parcelable = super.onSaveInstanceState().bundled {
        putFloat("x", moveX)
        putFloat("y", moveY)
    }

    override fun onRestoreInstanceState(state: Parcelable?) {
        super.onRestoreInstanceState(state.baseState())
        val bundle = state as? Bundle ?: return
        block?.translationX = bundle.getFloat("x")
        block?.translationY = bundle.getFloat("y")
        onChange?.invoke(this)
    }
}

/**
 * GES-04: a frame whose first child, a card, is caught and moved by a ViewDragHelper. The helper
 * moves the card by offsetting it, which the next layout would undo, so the frame lays the card
 * out where the helper left it.
 */
class DragHelperFrame @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : GestureFrameLayout(context, attrs) {

    var onChange: ((DragHelperFrame) -> Unit)? = null
        set(value) {
            field = value
            value?.invoke(this)
        }

    /** Where the card is, from 0 to 1 across the room it has, in each direction. */
    private var fractionX = 0.5f
    private var fractionY = 0.5f

    /** The helper's state: idle, dragging or settling. */
    var state = ViewDragHelper.STATE_IDLE
        private set

    private val card: View? get() = getChildAt(0)
    private val roomX: Int get() = width - paddingLeft - paddingRight - (card?.width ?: 0)
    private val roomY: Int get() = height - paddingTop - paddingBottom - (card?.height ?: 0)

    /** How far the card is from the middle, in pixels. */
    val moveX: Float get() = (fractionX - 0.5f) * roomX
    val moveY: Float get() = (fractionY - 0.5f) * roomY

    private val helper = ViewDragHelper.create(
        this,
        object : ViewDragHelper.Callback() {
            override fun tryCaptureView(child: View, pointerId: Int): Boolean = child === card

            override fun clampViewPositionHorizontal(child: View, left: Int, dx: Int): Int =
                left.coerceIn(paddingLeft, paddingLeft + roomX.coerceAtLeast(0))

            override fun clampViewPositionVertical(child: View, top: Int, dy: Int): Int =
                top.coerceIn(paddingTop, paddingTop + roomY.coerceAtLeast(0))

            override fun getViewHorizontalDragRange(child: View): Int = roomX

            override fun getViewVerticalDragRange(child: View): Int = roomY

            override fun onViewPositionChanged(changedView: View, left: Int, top: Int, dx: Int, dy: Int) {
                if (roomX > 0) fractionX = (left - paddingLeft) / roomX.toFloat()
                if (roomY > 0) fractionY = (top - paddingTop) / roomY.toFloat()
                onChange?.invoke(this@DragHelperFrame)
            }

            override fun onViewDragStateChanged(state: Int) {
                this@DragHelperFrame.state = state
                onChange?.invoke(this@DragHelperFrame)
            }
        },
    )

    override fun onInterceptTouchEvent(event: MotionEvent): Boolean = helper.shouldInterceptTouchEvent(event)

    override fun onTouchEvent(event: MotionEvent): Boolean {
        helper.processTouchEvent(event)
        return true
    }

    override fun onLayout(changed: Boolean, left: Int, top: Int, right: Int, bottom: Int) {
        super.onLayout(changed, left, top, right, bottom)
        val card = card ?: return
        val x = paddingLeft + (fractionX * roomX.coerceAtLeast(0)).roundToInt()
        val y = paddingTop + (fractionY * roomY.coerceAtLeast(0)).roundToInt()
        card.layout(x, y, x + card.measuredWidth, y + card.measuredHeight)
    }

    override fun onSaveInstanceState(): Parcelable = super.onSaveInstanceState().bundled {
        putFloat("x", fractionX)
        putFloat("y", fractionY)
    }

    override fun onRestoreInstanceState(state: Parcelable?) {
        super.onRestoreInstanceState(state.baseState())
        val bundle = state as? Bundle ?: return
        fractionX = bundle.getFloat("x", 0.5f)
        fractionY = bundle.getFloat("y", 0.5f)
        requestLayout()
        onChange?.invoke(this)
    }
}

/**
 * GES-05: a track with three resting places for its first child, a knob. Let go between two and
 * the knob slides to the nearer one; after a quick flick it goes on to the next one in the flick's
 * direction. A VelocityTracker reads the flick and a SpringAnimation carries the knob.
 */
class SnapKnobTrack @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : GestureFrameLayout(context, attrs) {

    var onChange: ((SnapKnobTrack) -> Unit)? = null
        set(value) {
            field = value
            value?.invoke(this)
        }

    /** The stop the knob rests at, and the one it is heading for: 0, 1 or 2 from the start. */
    var settled = 0
        private set
    var heading = 0
        private set

    private var tracking = false
    private var dragging = false
    private var downX = 0f
    private var downTranslation = 0f
    private var velocity: VelocityTracker? = null
    private var snap: SpringAnimation? = null
    private val flingSpeed = context.dp(400f)
    private val dotPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = context.themeColor(MaterialR.attr.colorOutline) }

    private val knob: View? get() = getChildAt(0)
    private val room: Int get() = width - paddingLeft - paddingRight - (knob?.width ?: 0)
    private val mirrored: Boolean get() = layoutDirection == LAYOUT_DIRECTION_RTL

    init {
        setWillNotDraw(false)
    }

    /** The translation of the knob at [stop]. */
    private fun xOf(stop: Int): Float {
        val along = stop * room / 2f
        return if (mirrored) room - along else along
    }

    /** The stop nearest to the knob's translation [x]. */
    private fun nearest(x: Float): Int = (0..2).minBy { abs(xOf(it) - x) }

    override fun onLayout(changed: Boolean, left: Int, top: Int, right: Int, bottom: Int) {
        super.onLayout(changed, left, top, right, bottom)
        val knob = knob ?: return
        val y = (bottom - top - knob.measuredHeight) / 2
        knob.layout(paddingLeft, y, paddingLeft + knob.measuredWidth, y + knob.measuredHeight)
        if (!dragging && snap?.isRunning != true) knob.translationX = xOf(settled)
    }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        val knob = knob ?: return false
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                val left = knob.left + knob.translationX
                tracking = event.x >= left - touchSlop && event.x <= left + knob.width + touchSlop
                if (!tracking) return false
                snap?.cancel()
                dragging = false
                downX = event.x
                downTranslation = knob.translationX
                velocity?.recycle()
                velocity = VelocityTracker.obtain().also { it.addMovement(event) }
            }
            MotionEvent.ACTION_MOVE -> if (tracking) {
                velocity?.addMovement(event)
                val moved = event.x - downX
                if (!dragging && abs(moved) > touchSlop) dragging = true
                if (dragging) {
                    knob.translationX = (downTranslation + moved).coerceIn(0f, room.toFloat().coerceAtLeast(0f))
                    heading = nearest(knob.translationX)
                    onChange?.invoke(this)
                }
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> if (tracking) {
                tracking = false
                velocity?.addMovement(event)
                velocity?.computeCurrentVelocity(1000)
                val speed = velocity?.xVelocity ?: 0f
                velocity?.recycle()
                velocity = null
                dragging = false
                release(knob, speed)
            }
        }
        return true
    }

    /** Picks the stop for a knob let go at [speed] pixels a second, and springs it there. */
    private fun release(knob: View, speed: Float) {
        val x = knob.translationX
        val target = when {
            speed > flingSpeed -> (0..2).map(::xOf).filter { it > x + 1 }.minOrNull()?.let(::nearest) ?: nearest(x)
            speed < -flingSpeed -> (0..2).map(::xOf).filter { it < x - 1 }.maxOrNull()?.let(::nearest) ?: nearest(x)
            else -> nearest(x)
        }
        heading = target
        onChange?.invoke(this)
        snap?.cancel()
        val force = SpringForce(xOf(target))
            .setStiffness(SpringForce.STIFFNESS_MEDIUM)
            .setDampingRatio(SpringForce.DAMPING_RATIO_NO_BOUNCY)
        snap = SpringAnimation(knob, DynamicAnimation.TRANSLATION_X).setSpring(force).apply {
            setStartVelocity(speed)
            addEndListener { _, canceled, _, _ ->
                if (!canceled) {
                    settled = target
                    onChange?.invoke(this@SnapKnobTrack)
                }
            }
            start()
        }
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val knob = knob ?: return
        val radius = context.dp(4f)
        for (stop in 0..2) {
            canvas.drawCircle(paddingLeft + xOf(stop) + knob.width / 2f, height / 2f, radius, dotPaint)
        }
    }

    override fun onDetachedFromWindow() {
        snap?.cancel()
        super.onDetachedFromWindow()
    }

    override fun onSaveInstanceState(): Parcelable = super.onSaveInstanceState().bundled {
        putInt("stop", heading)
    }

    override fun onRestoreInstanceState(state: Parcelable?) {
        super.onRestoreInstanceState(state.baseState())
        val bundle = state as? Bundle ?: return
        settled = bundle.getInt("stop")
        heading = settled
        requestLayout()
        onChange?.invoke(this)
    }
}
