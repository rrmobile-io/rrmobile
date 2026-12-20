package io.rrmobile.demo.views.catalog.gestures

import android.animation.ValueAnimator
import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Rect
import android.os.Bundle
import android.os.Parcelable
import android.util.AttributeSet
import android.view.MotionEvent
import android.view.ScaleGestureDetector
import android.view.View
import android.view.ViewConfiguration
import android.widget.FrameLayout
import androidx.core.os.BundleCompat
import androidx.core.view.ViewCompat
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.themeColor
import java.util.Locale
import kotlin.math.atan2
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.roundToInt

private const val SUPER_STATE = "super"

/** The state of a view in a Bundle, with the state of its base class under [SUPER_STATE]. */
internal fun Parcelable?.bundled(fill: Bundle.() -> Unit): Bundle = Bundle().apply {
    putParcelable(SUPER_STATE, this@bundled)
    fill()
}

/** The base class's part of a state made by [bundled]. */
internal fun Parcelable?.baseState(): Parcelable? =
    (this as? Bundle)?.let { BundleCompat.getParcelable(it, SUPER_STATE, Parcelable::class.java) }

/** [px] pixels in whole dp. */
internal fun View.inDp(px: Float): Int = (px / resources.displayMetrics.density).roundToInt()

/** A position in pixels, written in dp, as "x, y dp". */
internal fun View.dpText(x: Float, y: Float): String = "${inDp(x)}, ${inDp(y)} dp"

internal fun fingers(count: Int): String = if (count == 1) "1 finger" else "$count fingers"

internal fun twoDecimals(value: Float): String = String.format(Locale.US, "%.2f", value)

/**
 * A frame that reads touches itself, inside the section's scrolling page. Every touch that starts
 * in it stays in it: the page never takes the drag away. With [excludeSystemGestures], as at
 * first, it also takes its area back from the system's back gesture, so a sideways drag that
 * starts at the screen edge reaches it.
 */
open class GestureFrameLayout @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : FrameLayout(context, attrs) {

    /** Whether the frame's area is kept out of the system's gesture areas. */
    var excludeSystemGestures = true
        set(value) {
            field = value
            updateExclusion()
        }

    protected val touchSlop = ViewConfiguration.get(context).scaledTouchSlop

    init {
        clipToOutline = true
    }

    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        if (event.actionMasked == MotionEvent.ACTION_DOWN) parent?.requestDisallowInterceptTouchEvent(true)
        return super.dispatchTouchEvent(event)
    }

    override fun onLayout(changed: Boolean, left: Int, top: Int, right: Int, bottom: Int) {
        super.onLayout(changed, left, top, right, bottom)
        updateExclusion()
    }

    private fun updateExclusion() {
        val area = if (excludeSystemGestures) listOf(Rect(0, 0, width, height)) else emptyList()
        ViewCompat.setSystemGestureExclusionRects(this, area)
    }
}

/**
 * GES-03: a dot where the finger went down. On lifting, the frame says what the touch was, from
 * the raw events alone: a tap, a hold or a drag, how long, with how many fingers.
 */
class TapDotFrame @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : GestureFrameLayout(context, attrs) {

    /** Called with what the frame caught, and once when it is set. */
    var onReport: ((String) -> Unit)? = null
        set(value) {
            field = value
            value?.invoke(report)
        }

    private var report = "Tap, hold or drag anywhere in the frame"
    private var dotX = Float.NaN
    private var dotY = Float.NaN
    private var downAt = 0L
    private var most = 0
    private var moved = false
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = context.themeColor(androidx.appcompat.R.attr.colorPrimary)
    }

    init {
        setWillNotDraw(false)
    }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                dotX = event.x
                dotY = event.y
                downAt = event.eventTime
                most = 1
                moved = false
                show("Finger down at ${dpText(dotX, dotY)}")
                invalidate()
            }
            MotionEvent.ACTION_POINTER_DOWN -> most = max(most, event.pointerCount)
            MotionEvent.ACTION_MOVE -> if (hypot(event.x - dotX, event.y - dotY) > touchSlop) moved = true
            MotionEvent.ACTION_UP -> {
                val held = event.eventTime - downAt
                val kind = when {
                    moved -> "Drag"
                    held >= ViewConfiguration.getLongPressTimeout() -> "Hold"
                    else -> "Tap"
                }
                show("$kind at ${dpText(dotX, dotY)}, ${fingers(most)}, $held ms")
            }
            MotionEvent.ACTION_CANCEL -> show("Touch cancelled")
        }
        return true
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        if (!dotX.isNaN()) canvas.drawCircle(dotX, dotY, context.dp(12f), paint)
    }

    private fun show(text: String) {
        report = text
        onReport?.invoke(text)
    }

    override fun onSaveInstanceState(): Parcelable = super.onSaveInstanceState().bundled {
        putFloat("x", dotX)
        putFloat("y", dotY)
        putString("report", report)
    }

    override fun onRestoreInstanceState(state: Parcelable?) {
        super.onRestoreInstanceState(state.baseState())
        val bundle = state as? Bundle ?: return
        dotX = bundle.getFloat("x", Float.NaN)
        dotY = bundle.getFloat("y", Float.NaN)
        show(bundle.getString("report") ?: report)
        invalidate()
    }
}

/**
 * GES-03: the finger draws a line. A move event carries the points the finger passed since the
 * last event (its history), and the line goes through them too. Twenty lines at most, so the
 * frame never holds an endless drawing.
 */
class DrawLineFrame @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : GestureFrameLayout(context, attrs) {

    /** Called with this frame when its lines change, and once when it is set. */
    var onChange: ((DrawLineFrame) -> Unit)? = null
        set(value) {
            field = value
            value?.invoke(this)
        }

    /** Each line as x, y pairs. */
    private val lines = ArrayList<FloatArray>()
    private var current = ArrayList<Float>()

    val lineCount: Int get() = lines.size

    /** Points of the last line, and how many of them came from the history of an event. */
    var lastPoints = 0
        private set
    var lastBetween = 0
        private set

    private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = context.themeColor(androidx.appcompat.R.attr.colorPrimary)
        style = Paint.Style.STROKE
        strokeWidth = context.dp(4f)
        strokeCap = Paint.Cap.ROUND
        strokeJoin = Paint.Join.ROUND
    }
    private val path = Path()

    init {
        setWillNotDraw(false)
    }

    fun clear() {
        lines.clear()
        current.clear()
        lastPoints = 0
        lastBetween = 0
        invalidate()
        onChange?.invoke(this)
    }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                current = arrayListOf(event.x, event.y)
                lastBetween = 0
            }
            MotionEvent.ACTION_MOVE -> {
                for (step in 0 until event.historySize) {
                    current += event.getHistoricalX(step)
                    current += event.getHistoricalY(step)
                    lastBetween++
                }
                current += event.x
                current += event.y
            }
            MotionEvent.ACTION_UP -> {
                if (lines.size == 20) lines.removeAt(0)
                lines += current.toFloatArray()
                lastPoints = current.size / 2
                current = ArrayList()
                onChange?.invoke(this)
            }
            MotionEvent.ACTION_CANCEL -> current = ArrayList()
        }
        invalidate()
        return true
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        lines.forEach { draw(canvas, it) }
        draw(canvas, current.toFloatArray())
    }

    private fun draw(canvas: Canvas, points: FloatArray) {
        if (points.size < 2) return
        path.rewind()
        path.moveTo(points[0], points[1])
        for (index in 2 until points.size step 2) path.lineTo(points[index], points[index + 1])
        if (points.size == 2) path.lineTo(points[0] + 0.1f, points[1])
        canvas.drawPath(path, paint)
    }

    override fun onSaveInstanceState(): Parcelable = super.onSaveInstanceState().bundled {
        putInt("lines", lines.size)
        lines.forEachIndexed { index, points -> putFloatArray("line$index", points) }
        putInt("points", lastPoints)
        putInt("between", lastBetween)
    }

    override fun onRestoreInstanceState(state: Parcelable?) {
        super.onRestoreInstanceState(state.baseState())
        val bundle = state as? Bundle ?: return
        lines.clear()
        repeat(bundle.getInt("lines")) { index -> bundle.getFloatArray("line$index")?.let(lines::add) }
        lastPoints = bundle.getInt("points")
        lastBetween = bundle.getInt("between")
        invalidate()
        onChange?.invoke(this)
    }
}

/**
 * GES-03 and GES-06: one finger moves the frame's first child, two zoom it (with a
 * ScaleGestureDetector) and turn it (from the angle between the two fingers). The child is
 * changed through its scale, rotation and translation, as a graphics layer is in Compose.
 */
class TransformFrame @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : GestureFrameLayout(context, attrs) {

    /** Called with this frame whenever the child moves, and once when it is set. */
    var onChange: ((TransformFrame) -> Unit)? = null
        set(value) {
            field = value
            value?.invoke(this)
        }

    var zoom = 1f
        private set
    var turn = 0f
        private set
    var moveX = 0f
        private set
    var moveY = 0f
        private set

    /** Fingers on the frame now. */
    var down = 0
        private set

    private var lastFocusX = 0f
    private var lastFocusY = 0f
    private var lastAngle = Float.NaN
    private var animator: ValueAnimator? = null

    private val scaler = ScaleGestureDetector(
        context,
        object : ScaleGestureDetector.SimpleOnScaleGestureListener() {
            override fun onScale(detector: ScaleGestureDetector): Boolean {
                zoom = (zoom * detector.scaleFactor).coerceIn(MIN_ZOOM, MAX_ZOOM)
                apply()
                return true
            }
        },
    )

    /** A description of where the child is, for the result line. */
    val description: String
        get() = "Zoom ${twoDecimals(zoom)}x, turned ${turn.roundToInt()} degrees, moved ${dpText(moveX, moveY)}, " +
            "${fingers(down)} down"

    override fun onTouchEvent(event: MotionEvent): Boolean {
        animator?.cancel()
        scaler.onTouchEvent(event)
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN, MotionEvent.ACTION_POINTER_DOWN -> startFrom(event, skip = -1)
            MotionEvent.ACTION_POINTER_UP -> startFrom(event, skip = event.actionIndex)
            MotionEvent.ACTION_MOVE -> {
                val (x, y) = focus(event, skip = -1)
                moveX += x - lastFocusX
                moveY += y - lastFocusY
                lastFocusX = x
                lastFocusY = y
                if (event.pointerCount >= 2) {
                    val angle = angle(event)
                    if (!lastAngle.isNaN()) {
                        var delta = angle - lastAngle
                        if (delta > 180f) delta -= 360f
                        if (delta < -180f) delta += 360f
                        turn += delta
                    }
                    lastAngle = angle
                }
                apply()
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                down = 0
                apply()
            }
        }
        return true
    }

    private fun startFrom(event: MotionEvent, skip: Int) {
        val (x, y) = focus(event, skip)
        lastFocusX = x
        lastFocusY = y
        lastAngle = Float.NaN
        down = event.pointerCount - if (skip >= 0) 1 else 0
        onChange?.invoke(this)
    }

    /** The middle of the fingers, leaving out the one at [skip], which is lifting. */
    private fun focus(event: MotionEvent, skip: Int): Pair<Float, Float> {
        var x = 0f
        var y = 0f
        var count = 0
        for (index in 0 until event.pointerCount) {
            if (index == skip) continue
            x += event.getX(index)
            y += event.getY(index)
            count++
        }
        return if (count == 0) 0f to 0f else x / count to y / count
    }

    private fun angle(event: MotionEvent): Float = Math.toDegrees(
        atan2((event.getY(1) - event.getY(0)).toDouble(), (event.getX(1) - event.getX(0)).toDouble()),
    ).toFloat()

    /** Zooms by [factor] in a short animation, as the buttons do. */
    fun animateZoomBy(factor: Float) {
        val from = zoom
        val to = (zoom * factor).coerceIn(MIN_ZOOM, MAX_ZOOM)
        animate { fraction -> zoom = from + (to - from) * fraction }
    }

    /** Turns by [degrees] in a short animation. */
    fun animateTurnBy(degrees: Float) {
        val from = turn
        animate { fraction -> turn = from + degrees * fraction }
    }

    fun reset() {
        animator?.cancel()
        zoom = 1f
        turn = 0f
        moveX = 0f
        moveY = 0f
        apply()
    }

    private fun animate(step: (Float) -> Unit) {
        animator?.cancel()
        animator = ValueAnimator.ofFloat(0f, 1f).apply {
            duration = 300
            addUpdateListener {
                step(it.animatedValue as Float)
                apply()
            }
            start()
        }
    }

    private fun apply() {
        val target = getChildAt(0) ?: return
        target.scaleX = zoom
        target.scaleY = zoom
        target.rotation = turn
        target.translationX = moveX
        target.translationY = moveY
        onChange?.invoke(this)
    }

    override fun onDetachedFromWindow() {
        animator?.cancel()
        super.onDetachedFromWindow()
    }

    override fun onSaveInstanceState(): Parcelable = super.onSaveInstanceState().bundled {
        putFloatArray("transform", floatArrayOf(zoom, turn, moveX, moveY))
    }

    override fun onRestoreInstanceState(state: Parcelable?) {
        super.onRestoreInstanceState(state.baseState())
        val values = (state as? Bundle)?.getFloatArray("transform") ?: return
        zoom = values[0]
        turn = values[1]
        moveX = values[2]
        moveY = values[3]
        apply()
    }

    private companion object {
        const val MIN_ZOOM = 0.5f
        const val MAX_ZOOM = 3f
    }
}
