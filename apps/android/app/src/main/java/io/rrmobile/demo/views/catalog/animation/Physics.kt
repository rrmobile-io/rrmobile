package io.rrmobile.demo.views.catalog.animation

import android.annotation.SuppressLint
import android.os.Bundle
import android.view.MotionEvent
import android.view.VelocityTracker
import androidx.core.view.doOnLayout
import androidx.dynamicanimation.animation.DynamicAnimation
import androidx.dynamicanimation.animation.FlingAnimation
import androidx.dynamicanimation.animation.SpringAnimation
import androidx.dynamicanimation.animation.SpringForce
import io.rrmobile.demo.databinding.ViewsCatAni09Binding
import io.rrmobile.demo.views.catalog.components.choices
import io.rrmobile.demo.views.ui.dp
import kotlin.math.roundToInt

private const val KEY_STIFFNESS = "ani_09_stiffness"
private const val KEY_BOUNCE = "ani_09_bounce"
private const val KEY_FLING_DP = "ani_09_fling_dp"

private val STIFFNESS = floatArrayOf(SpringForce.STIFFNESS_LOW, SpringForce.STIFFNESS_MEDIUM, SpringForce.STIFFNESS_HIGH)
private val BOUNCE = floatArrayOf(SpringForce.DAMPING_RATIO_NO_BOUNCY, SpringForce.DAMPING_RATIO_MEDIUM_BOUNCY, SpringForce.DAMPING_RATIO_HIGH_BOUNCY)

/**
 * ANI-09: animations that follow the finger and then finish by themselves, from
 * androidx.dynamicanimation. A card dragged anywhere in its frame springs back to the middle on
 * release, with a SpringAnimation on each axis; a second card keeps moving after a flick and
 * slows down, with a FlingAnimation that stops at the ends of its frame.
 */
@SuppressLint("ClickableViewAccessibility") // The cards are dragged, not pressed.
internal class PhysicsRow(private val row: ViewsCatAni09Binding, saved: Bundle) : AniRow() {

    private var stiffness = saved.getInt(KEY_STIFFNESS, 0)
    private var bounce = saved.getInt(KEY_BOUNCE, 1)
    private var flingDp = saved.getFloat(KEY_FLING_DP, 0f)
    private var held = false

    private val card = row.ani09Tile
    private val springX = SpringAnimation(card, DynamicAnimation.TRANSLATION_X, 0f)
    private val springY = SpringAnimation(card, DynamicAnimation.TRANSLATION_Y, 0f)
    private val fling = FlingAnimation(row.ani09Fling, DynamicAnimation.TRANSLATION_X)

    init {
        row.ani09Stiffness.choices(selected = stiffness) { stiffness = it }
        row.ani09Bounce.choices(selected = bounce) { bounce = it }
        listOf(springX, springY).forEach { spring ->
            spring.addUpdateListener { _, _, _ -> showSpring() }
            spring.addEndListener { _, _, _, _ -> showSpring() }
        }
        card.keepFromBackGesture()
        dragSpringCard()

        val flung = row.ani09Fling
        flung.keepFromBackGesture()
        fling.friction = 1.1f
        fling.addEndListener { _, _, _, _ -> showFling() }
        row.ani09FlingFrame.doOnLayout {
            val (from, to) = flingRange()
            flung.translationX = (flung.context.dp(flingDp) * flung.side).coerceIn(from, to)
            showFling()
        }
        dragFlingCard()
    }

    override fun save(out: Bundle) {
        out.putInt(KEY_STIFFNESS, stiffness)
        out.putInt(KEY_BOUNCE, bounce)
        out.putFloat(KEY_FLING_DP, restingFlingDp())
    }

    override fun destroy() {
        springX.cancel()
        springY.cancel()
        fling.cancel()
    }

    private fun dragSpringCard() {
        var startX = 0f
        var startY = 0f
        card.setOnTouchListener { view, event ->
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    springX.cancel()
                    springY.cancel()
                    view.parent.requestDisallowInterceptTouchEvent(true)
                    startX = event.rawX - view.translationX
                    startY = event.rawY - view.translationY
                    held = true
                    card.cardElevation = view.context.dp(12f)
                    showSpring()
                }
                MotionEvent.ACTION_MOVE -> {
                    val frame = row.ani09Frame
                    val maxX = (frame.width - view.width) / 2f
                    val maxY = (frame.height - view.height) / 2f
                    view.translationX = (event.rawX - startX).coerceIn(-maxX, maxX)
                    view.translationY = (event.rawY - startY).coerceIn(-maxY, maxY)
                    showSpring()
                }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                    held = false
                    card.cardElevation = view.context.dp(2f)
                    listOf(springX, springY).forEach { spring ->
                        spring.spring.stiffness = STIFFNESS[stiffness]
                        spring.spring.dampingRatio = BOUNCE[bounce]
                        spring.start()
                    }
                    showSpring()
                }
            }
            true
        }
    }

    private fun showSpring() {
        val state = when {
            held -> "Held"
            springX.isRunning || springY.isRunning -> "Springing back"
            else -> "At rest"
        }
        row.ani09State.text = "$state. Offset: ${card.translationX.roundToInt()}, ${card.translationY.roundToInt()} pixels"
    }

    private fun dragFlingCard() {
        val flung = row.ani09Fling
        var startX = 0f
        var tracker: VelocityTracker? = null
        flung.setOnTouchListener { view, event ->
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    fling.cancel()
                    view.parent.requestDisallowInterceptTouchEvent(true)
                    startX = event.rawX - view.translationX
                    tracker?.recycle()
                    tracker = VelocityTracker.obtain().also { it.addInScreen(event) }
                    row.ani09FlingState.text = "Held"
                }
                MotionEvent.ACTION_MOVE -> {
                    tracker?.addInScreen(event)
                    val (from, to) = flingRange()
                    view.translationX = (event.rawX - startX).coerceIn(from, to)
                }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                    val velocity = tracker?.let {
                        it.addInScreen(event)
                        it.computeCurrentVelocity(1000)
                        it.xVelocity
                    } ?: 0f
                    tracker?.recycle()
                    tracker = null
                    val (from, to) = flingRange()
                    fling.setStartVelocity(velocity).setMinValue(from).setMaxValue(to).start()
                    row.ani09FlingState.text = "Sliding"
                }
            }
            true
        }
    }

    /** Where the fling card may go: from the start of its frame to the end, in its translation. */
    private fun flingRange(): Pair<Float, Float> {
        val flung = row.ani09Fling
        val room = (row.ani09FlingFrame.width - flung.width - 2 * flung.context.dp(16)).coerceAtLeast(0).toFloat()
        return if (flung.side > 0) 0f to room else -room to 0f
    }

    private fun restingFlingDp(): Float {
        val flung = row.ani09Fling
        return flung.translationX * flung.side / flung.resources.displayMetrics.density
    }

    private fun showFling() {
        val dp = restingFlingDp().roundToInt()
        row.ani09FlingState.text = if (dp == 0) "At rest at the start of the frame" else "At rest, $dp dp from the start of the frame"
    }

    /** Adds [event] in screen coordinates, for a velocity that does not change as the card moves. */
    private fun VelocityTracker.addInScreen(event: MotionEvent) {
        val copy = MotionEvent.obtain(event)
        copy.setLocation(event.rawX, event.rawY)
        addMovement(copy)
        copy.recycle()
    }
}
