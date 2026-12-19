package io.rrmobile.demo.views.catalog.animation

import android.animation.Animator
import android.animation.AnimatorListenerAdapter
import android.animation.AnimatorSet
import android.animation.ObjectAnimator
import android.animation.PropertyValuesHolder
import android.animation.ValueAnimator
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.provider.Settings
import android.view.View
import androidx.core.view.isVisible
import androidx.core.view.updateLayoutParams
import io.rrmobile.demo.databinding.ViewsCatAni04Binding
import io.rrmobile.demo.databinding.ViewsCatAni06Binding
import io.rrmobile.demo.databinding.ViewsCatAni10Binding
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.themeColor
import com.google.android.material.R as MaterialR

private const val KEY_04_MOVED = "ani_04_moved"
private const val KEY_06_SELECTED = "ani_06_selected"
private const val KEY_10_MOVED = "ani_10_moved"
private const val KEY_10_TOOK = "ani_10_took"

/**
 * ANI-04: one block whose properties run to new values on every frame, each with another API.
 * Its place, scale and angle run with `view.animate()`, its color with an ObjectAnimator and an
 * ArgbEvaluator, and its width and corners with a ValueAnimator that changes its layout.
 */
internal class AnimatedValuesRow(private val row: ViewsCatAni04Binding, saved: Bundle) : AniRow() {

    private var moved = saved.getBoolean(KEY_04_MOVED, false)
    private val shape = GradientDrawable()
    private var width = 0f
    private var corner = 0f
    private var colorAnimator: Animator? = null
    private var sizeAnimator: Animator? = null

    init {
        row.ani04Block.background = shape
        show(animate = false)
        row.ani04Block.setOnClickListener {
            moved = !moved
            show(animate = true)
        }
    }

    override fun save(out: Bundle) = out.putBoolean(KEY_04_MOVED, moved)

    override fun destroy() {
        row.ani04Block.animate().cancel()
        colorAnimator?.cancel()
        sizeAnimator?.cancel()
    }

    private fun show(animate: Boolean) {
        val block = row.ani04Block
        val context = block.context
        val shift = context.dp(if (moved) 120f else 0f) * block.side
        val scale = if (moved) 1.25f else 1f
        val angle = if (moved) 90f else 0f
        val color = context.themeColor(if (moved) MaterialR.attr.colorTertiary else androidx.appcompat.R.attr.colorPrimary)
        val toWidth = context.dp(if (moved) 104f else 64f)
        val toCorner = context.dp(if (moved) 32f else 8f)
        row.ani04State.text = if (moved) "The block is at its second state" else "The block is at its first state"

        if (!animate) {
            block.translationX = shift
            block.scaleX = scale
            block.scaleY = scale
            block.rotation = angle
            SHAPE_COLOR.set(shape, color)
            setSize(toWidth, toCorner)
            return
        }
        block.animate().translationX(shift).scaleX(scale).scaleY(scale).rotation(angle).setDuration(SLOW)

        colorAnimator?.cancel()
        colorAnimator = ObjectAnimator.ofObject(shape, SHAPE_COLOR, ARGB, SHAPE_COLOR.get(shape), color).apply {
            duration = SLOW
            start()
        }

        sizeAnimator?.cancel()
        val fromWidth = width
        val fromCorner = corner
        sizeAnimator = ValueAnimator.ofFloat(0f, 1f).apply {
            duration = SLOW
            addUpdateListener {
                val f = it.animatedValue as Float
                setSize(fromWidth + (toWidth - fromWidth) * f, fromCorner + (toCorner - fromCorner) * f)
            }
            start()
        }
    }

    private fun setSize(width: Float, corner: Float) {
        this.width = width
        this.corner = corner
        shape.cornerRadius = corner
        row.ani04Block.updateLayoutParams { this.width = width.toInt() }
    }
}

/**
 * ANI-06: an AnimatorSet that runs the width, the color, the corners and the tilt of a block as
 * one, and a dot that pulses for as long as it is shown, with an ObjectAnimator whose repeat
 * count is infinite. The dot is behind a switch that is off at first.
 */
internal class AnimatorSetRow(private val row: ViewsCatAni06Binding, saved: Bundle) : AniRow() {

    private var selected = saved.getBoolean(KEY_06_SELECTED, false)
    private val shape = GradientDrawable()
    private var width = 0
    private var corner = 0f
    private var set: AnimatorSet? = null
    private var pulse: Animator? = null

    init {
        row.ani06Block.background = shape
        show(animate = false)
        row.ani06Block.setOnClickListener {
            selected = !selected
            show(animate = true)
        }
        row.ani06Pulsing.setOnCheckedChangeListener { _, on -> pulse(on) }
    }

    override fun save(out: Bundle) = out.putBoolean(KEY_06_SELECTED, selected)

    override fun restored() = pulse(row.ani06Pulsing.isChecked)

    override fun destroy() {
        set?.cancel()
        pulse?.cancel()
        pulse = null
    }

    private fun show(animate: Boolean) {
        val block = row.ani06Block
        val context = block.context
        val toWidth = context.dp(if (selected) 220 else 120)
        val toCorner = context.dp(if (selected) 28f else 8f)
        val toTilt = if (selected) -4f * block.side else 0f
        val color = context.themeColor(if (selected) MaterialR.attr.colorTertiary else MaterialR.attr.colorSecondary)
        block.text = if (selected) "Selected" else "Not selected"

        set?.cancel()
        if (!animate) {
            setWidth(toWidth)
            setCorner(toCorner)
            block.rotation = toTilt
            SHAPE_COLOR.set(shape, color)
            showRest()
            return
        }
        val widthAnimator = ValueAnimator.ofInt(width, toWidth).apply { addUpdateListener { setWidth(it.animatedValue as Int) } }
        val cornerAnimator = ValueAnimator.ofFloat(corner, toCorner).apply { addUpdateListener { setCorner(it.animatedValue as Float) } }
        val colorAnimator = ObjectAnimator.ofObject(shape, SHAPE_COLOR, ARGB, SHAPE_COLOR.get(shape), color)
        val tiltAnimator = ObjectAnimator.ofFloat(block, View.ROTATION, block.rotation, toTilt)
        set = AnimatorSet().apply {
            playTogether(widthAnimator, cornerAnimator, colorAnimator, tiltAnimator)
            duration = SLOW
            addListener(object : AnimatorListenerAdapter() {
                override fun onAnimationStart(animation: Animator) {
                    row.ani06State.text = "The animator set is running"
                }

                override fun onAnimationEnd(animation: Animator) = showRest()
            })
            start()
        }
    }

    private fun showRest() {
        row.ani06State.text = if (selected) "At rest: selected" else "At rest: not selected"
    }

    private fun setWidth(width: Int) {
        this.width = width
        row.ani06Block.updateLayoutParams { this.width = width }
    }

    private fun setCorner(corner: Float) {
        this.corner = corner
        shape.cornerRadius = corner
    }

    private fun pulse(on: Boolean) {
        row.ani06Live.isVisible = on
        row.ani06SwitchedOff.isVisible = !on
        val dot = row.ani06Dot
        if (!on) {
            pulse?.cancel()
            pulse = null
            dot.scaleX = 1f
            dot.scaleY = 1f
            dot.alpha = 1f
            return
        }
        if (pulse != null) return
        pulse = ObjectAnimator.ofPropertyValuesHolder(
            dot,
            PropertyValuesHolder.ofFloat(View.SCALE_X, 0.6f, 1.3f),
            PropertyValuesHolder.ofFloat(View.SCALE_Y, 0.6f, 1.3f),
            PropertyValuesHolder.ofFloat(View.ALPHA, 1f, 0.35f),
        ).apply {
            duration = 800
            repeatCount = ValueAnimator.INFINITE
            repeatMode = ValueAnimator.REVERSE
            start()
        }
    }
}

/**
 * ANI-10: the system's animator duration scale, and a move that is written to take one second.
 * At a scale of 0 every animator of this section ends in one step, and the move takes no time.
 */
internal class AnimationsOffRow(private val row: ViewsCatAni10Binding, saved: Bundle) : AniRow() {

    private var moved = saved.getBoolean(KEY_10_MOVED, false)
    private var took = saved.getLong(KEY_10_TOOK, -1L)
    private var move: Animator? = null

    init {
        val block = row.ani10Block
        block.translationX = if (moved) block.context.dp(200f) * block.side else 0f
        showTook()
        row.ani10Move.setOnClickListener {
            moved = !moved
            readScale()
            val startedAt = SystemClock.uptimeMillis()
            move?.cancel()
            move = ObjectAnimator.ofFloat(block, View.TRANSLATION_X, if (moved) block.context.dp(200f) * block.side else 0f).apply {
                duration = 1000
                addListener(object : AnimatorListenerAdapter() {
                    private var cancelled = false

                    override fun onAnimationCancel(animation: Animator) {
                        cancelled = true
                    }

                    override fun onAnimationEnd(animation: Animator) {
                        if (cancelled) return
                        took = SystemClock.uptimeMillis() - startedAt
                        showTook()
                    }
                })
                start()
            }
        }
    }

    override fun save(out: Bundle) {
        out.putBoolean(KEY_10_MOVED, moved)
        out.putLong(KEY_10_TOOK, took)
    }

    override fun resumed() = readScale()

    override fun destroy() {
        move?.cancel()
    }

    private fun showTook() {
        row.ani10Took.text = if (took < 0) "The block has not moved yet" else "The last move took $took milliseconds"
    }

    /** Reads the setting again: it can change while the app runs. */
    private fun readScale() {
        val scale = Settings.Global.getFloat(row.root.context.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f)
        val enabled = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) ValueAnimator.areAnimatorsEnabled() else scale != 0f
        row.ani10Scale.text = "Animator duration scale now: $scale. ValueAnimator.areAnimatorsEnabled(): $enabled"
        row.ani10Status.text = when (scale) {
            0f -> "Animations are off"
            1f -> "Animations run at their normal length"
            else -> "Animations run at $scale times their normal length"
        }
    }
}
