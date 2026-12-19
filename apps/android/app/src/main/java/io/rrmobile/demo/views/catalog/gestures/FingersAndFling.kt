package io.rrmobile.demo.views.catalog.gestures

import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.PointF
import android.os.Bundle
import android.os.Parcelable
import android.util.AttributeSet
import android.view.GestureDetector
import android.view.MotionEvent
import android.view.VelocityTracker
import android.view.View
import android.view.ViewConfiguration
import android.widget.OverScroller
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.themeColor
import kotlin.math.hypot
import kotlin.math.roundToInt
import com.google.android.material.R as MaterialR

/**
 * GES-07: each finger on the frame gets a circle of its own color, drawn in onDraw. The frame's
 * first child is a hint that shows while no finger is down.
 */
class FingersFrame @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : GestureFrameLayout(context, attrs) {

    var onChange: ((FingersFrame) -> Unit)? = null
        set(value) {
            field = value
            value?.invoke(this)
        }

    /** Where each finger is, by its pointer ID. */
    private val fingers = LinkedHashMap<Int, PointF>()

    val down: Int get() = fingers.size

    /** The most fingers that were down at once. */
    var most = 0
        private set

    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val colors = listOf(
        androidx.appcompat.R.attr.colorPrimary,
        MaterialR.attr.colorTertiary,
        MaterialR.attr.colorSecondary,
        androidx.appcompat.R.attr.colorError,
        MaterialR.attr.colorOutline,
    ).map(context::themeColor)

    init {
        setWillNotDraw(false)
    }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN, MotionEvent.ACTION_POINTER_DOWN, MotionEvent.ACTION_MOVE -> {
                for (index in 0 until event.pointerCount) {
                    fingers.getOrPut(event.getPointerId(index), ::PointF).set(event.getX(index), event.getY(index))
                }
            }
            MotionEvent.ACTION_POINTER_UP -> fingers.remove(event.getPointerId(event.actionIndex))
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> fingers.clear()
        }
        if (fingers.size > most) most = fingers.size
        getChildAt(0)?.visibility = if (fingers.isEmpty()) VISIBLE else INVISIBLE
        invalidate()
        onChange?.invoke(this)
        return true
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val radius = context.dp(36f)
        fingers.forEach { (id, at) ->
            paint.color = colors[id % colors.size]
            canvas.drawCircle(at.x, at.y, radius, paint)
        }
    }

    override fun onSaveInstanceState(): Parcelable = super.onSaveInstanceState().bundled { putInt("most", most) }

    override fun onRestoreInstanceState(state: Parcelable?) {
        super.onRestoreInstanceState(state.baseState())
        most = (state as? Bundle)?.getInt("most") ?: 0
        onChange?.invoke(this)
    }
}

/**
 * GES-V01: a ball that is flicked. A VelocityTracker reads the speed when the finger lifts, and
 * an OverScroller carries the ball on from there, slowing down, bouncing off the frame's edges.
 * A GestureDetector watches the same touches, and its onFling reports the speed it saw.
 *
 * The scroller has no edges to bounce off, so it runs on an unbounded line, and the ball's place
 * is that line folded back and forth into the frame.
 */
class FlingFrame @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : GestureFrameLayout(context, attrs) {

    var onChange: ((FlingFrame) -> Unit)? = null
        set(value) {
            field = value
            value?.invoke(this)
        }

    /** The ball's place, from 0 to 1 across the room it has, in each direction. */
    private var fractionX = 0.5f
    private var fractionY = 0.5f

    /** The speed of the last flick in pixels a second, as each of the two read it. */
    var trackerSpeed = Float.NaN
        private set
    var detectorSpeed = Float.NaN
        private set

    val rolling: Boolean get() = !scroller.isFinished

    private val scroller = OverScroller(context)
    private var velocity: VelocityTracker? = null
    private var tracking = false
    private var lastX = 0f
    private var lastY = 0f
    private val maxSpeed = ViewConfiguration.get(context).scaledMaximumFlingVelocity.toFloat()
    private val minSpeed = ViewConfiguration.get(context).scaledMinimumFlingVelocity.toFloat()

    private val detector = GestureDetector(
        context,
        object : GestureDetector.SimpleOnGestureListener() {
            override fun onDown(e: MotionEvent): Boolean = true

            override fun onFling(e1: MotionEvent?, e2: MotionEvent, velocityX: Float, velocityY: Float): Boolean {
                detectorSpeed = hypot(velocityX, velocityY)
                onChange?.invoke(this@FlingFrame)
                return true
            }
        },
    )

    private val ball: View? get() = getChildAt(0)
    private val roomX: Int get() = (width - paddingLeft - paddingRight - (ball?.width ?: 0)).coerceAtLeast(0)
    private val roomY: Int get() = (height - paddingTop - paddingBottom - (ball?.height ?: 0)).coerceAtLeast(0)

    private val step = object : Runnable {
        override fun run() {
            if (scroller.computeScrollOffset()) {
                fractionX = fold(scroller.currX, roomX)
                fractionY = fold(scroller.currY, roomY)
                place()
                postOnAnimation(this)
            } else {
                onChange?.invoke(this@FlingFrame)
            }
        }
    }

    override fun onLayout(changed: Boolean, left: Int, top: Int, right: Int, bottom: Int) {
        super.onLayout(changed, left, top, right, bottom)
        val ball = ball ?: return
        ball.layout(paddingLeft, paddingTop, paddingLeft + ball.measuredWidth, paddingTop + ball.measuredHeight)
        place()
    }

    private fun place() {
        val ball = ball ?: return
        ball.translationX = fractionX * roomX
        ball.translationY = fractionY * roomY
    }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        val ball = ball ?: return false
        detector.onTouchEvent(event)
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                val x = event.x - ball.translationX
                val y = event.y - ball.translationY
                val slop = touchSlop
                tracking = x >= ball.left - slop && x <= ball.right + slop && y >= ball.top - slop && y <= ball.bottom + slop
                if (!tracking) return false
                scroller.forceFinished(true)
                lastX = event.x
                lastY = event.y
                velocity?.recycle()
                velocity = VelocityTracker.obtain().also { it.addMovement(event) }
                onChange?.invoke(this)
            }
            MotionEvent.ACTION_MOVE -> if (tracking) {
                velocity?.addMovement(event)
                if (roomX > 0) fractionX = (fractionX + (event.x - lastX) / roomX).coerceIn(0f, 1f)
                if (roomY > 0) fractionY = (fractionY + (event.y - lastY) / roomY).coerceIn(0f, 1f)
                lastX = event.x
                lastY = event.y
                place()
            }
            MotionEvent.ACTION_UP -> if (tracking) {
                tracking = false
                val tracker = velocity ?: return true
                tracker.addMovement(event)
                tracker.computeCurrentVelocity(1000, maxSpeed)
                val vx = tracker.xVelocity
                val vy = tracker.yVelocity
                tracker.recycle()
                velocity = null
                val speed = hypot(vx, vy)
                if (speed >= minSpeed) {
                    trackerSpeed = speed
                    scroller.fling(
                        (fractionX * roomX).roundToInt(), (fractionY * roomY).roundToInt(),
                        vx.roundToInt(), vy.roundToInt(),
                        -FAR, FAR, -FAR, FAR,
                    )
                    postOnAnimation(step)
                }
                onChange?.invoke(this)
            }
            MotionEvent.ACTION_CANCEL -> {
                tracking = false
                velocity?.recycle()
                velocity = null
            }
        }
        return true
    }

    override fun onDetachedFromWindow() {
        scroller.forceFinished(true)
        removeCallbacks(step)
        super.onDetachedFromWindow()
    }

    override fun onSaveInstanceState(): Parcelable = super.onSaveInstanceState().bundled {
        putFloatArray("ball", floatArrayOf(fractionX, fractionY, trackerSpeed, detectorSpeed))
    }

    override fun onRestoreInstanceState(state: Parcelable?) {
        super.onRestoreInstanceState(state.baseState())
        val values = (state as? Bundle)?.getFloatArray("ball") ?: return
        fractionX = values[0]
        fractionY = values[1]
        trackerSpeed = values[2]
        detectorSpeed = values[3]
        place()
        onChange?.invoke(this)
    }

    private companion object {
        /** How far the scroller may run either way: never reached. */
        const val FAR = 10_000_000

        /** [position] on an unbounded line, folded into 0 to [room], as a fraction of [room]. */
        fun fold(position: Int, room: Int): Float {
            if (room == 0) return 0f
            val period = 2 * room
            val inPeriod = ((position % period) + period) % period
            val folded = if (inPeriod > room) period - inPeriod else inPeriod
            return folded / room.toFloat()
        }
    }
}
