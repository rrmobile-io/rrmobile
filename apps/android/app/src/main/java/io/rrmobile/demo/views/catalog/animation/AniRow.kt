package io.rrmobile.demo.views.catalog.animation

import android.animation.ArgbEvaluator
import android.animation.TypeEvaluator
import android.graphics.Rect
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.util.Property
import android.view.View
import androidx.core.view.ViewCompat
import androidx.core.view.doOnLayout

/** How long most animations of this section take, in milliseconds: the same as the Compose section. */
internal const val SLOW = 600L

/**
 * What one row of the section does once its views are on the screen. A row reads what it showed
 * before from the bundle it is made with, and writes it back in [save]: where things came to
 * rest, counters and choices. An animation in mid-run is not kept.
 */
internal abstract class AniRow {

    /** Writes what the row shows into [out], so a row made again can show it too. */
    open fun save(out: Bundle) = Unit

    /** The views have their own saved state back, such as a switch that is on. */
    open fun restored() = Unit

    /** The section is in front again. */
    open fun resumed() = Unit

    /** The views go away: stop what still runs. */
    open fun destroy() = Unit
}

/** 1 in a left-to-right layout and -1 in a right-to-left one: translations are in pixels and do not follow the direction. */
internal val View.side: Int get() = if (layoutDirection == View.LAYOUT_DIRECTION_RTL) -1 else 1

/**
 * The color of a [GradientDrawable], for an ObjectAnimator. The drawable has no getter for a
 * plain color, so the animators of this section always start from a color they know.
 */
internal val SHAPE_COLOR = object : Property<GradientDrawable, Int>(Int::class.java, "color") {
    private val colors = java.util.WeakHashMap<GradientDrawable, Int>()
    override fun get(shape: GradientDrawable): Int = colors[shape] ?: 0
    override fun set(shape: GradientDrawable, value: Int) {
        colors[shape] = value
        shape.setColor(value)
    }
}

/** An ArgbEvaluator, typed for the color property above. */
internal val ARGB: TypeEvaluator<Int> = object : TypeEvaluator<Int> {
    private val argb = ArgbEvaluator()
    override fun evaluate(fraction: Float, from: Int, to: Int): Int = argb.evaluate(fraction, from, to) as Int
}

/**
 * Keeps a sideways drag on this view from starting the system's back gesture: sliders and cards
 * that are dragged start close to the screen edge.
 */
internal fun View.keepFromBackGesture() {
    doOnLayout { ViewCompat.setSystemGestureExclusionRects(this, listOf(Rect(0, 0, width, height))) }
}
