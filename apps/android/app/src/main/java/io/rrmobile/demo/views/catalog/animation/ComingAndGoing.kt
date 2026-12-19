package io.rrmobile.demo.views.catalog.animation

import android.graphics.Rect
import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.animation.AlphaAnimation
import android.view.animation.Animation
import android.view.animation.AnimationSet
import android.view.animation.TranslateAnimation
import android.widget.FrameLayout
import android.widget.TextView
import androidx.core.view.isInvisible
import androidx.core.view.isVisible
import androidx.core.view.updateLayoutParams
import androidx.core.widget.TextViewCompat
import androidx.transition.ChangeBounds
import androidx.transition.Explode
import androidx.transition.Fade
import androidx.transition.Slide
import androidx.transition.Transition
import androidx.transition.TransitionManager
import androidx.transition.TransitionSet
import com.google.android.material.transition.MaterialFadeThrough
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatAni01Binding
import io.rrmobile.demo.databinding.ViewsCatAni02Binding
import io.rrmobile.demo.databinding.ViewsCatAni03Binding
import io.rrmobile.demo.views.catalog.components.choices
import io.rrmobile.demo.views.ui.dp
import com.google.android.material.R as MaterialR

private const val KEY_01_VISIBLE = "ani_01_visible"
private const val KEY_02_COUNT = "ani_02_count"
private const val KEY_02_LONG = "ani_02_long"
private const val KEY_03_LAYOUT = "ani_03_layout"

/**
 * ANI-01: four blocks shown and hidden with TransitionManager.beginDelayedTransition, each with
 * another transition. Fade, Slide and Explode take their block out of its frame, so while it
 * leaves it is drawn in the frame's overlay and is no longer one of its children. Grow keeps its
 * block in the frame and changes its height, with ChangeBounds and a Fade together.
 */
internal class VisibilityRow(private val row: ViewsCatAni01Binding, saved: Bundle) : AniRow() {

    private var visible = saved.getBoolean(KEY_01_VISIBLE, true)

    init {
        show(animate = false)
        row.ani01Toggle.setOnClickListener {
            visible = !visible
            show(animate = true)
        }
    }

    override fun save(out: Bundle) = out.putBoolean(KEY_01_VISIBLE, visible)

    private fun show(animate: Boolean) {
        val context = row.root.context
        val leaving = listOf(
            Triple(row.ani01FadeFrame, row.ani01Fade, Fade()),
            Triple(row.ani01SlideFrame, row.ani01Slide, Slide(Gravity.END)),
            Triple(row.ani01ExplodeFrame, row.ani01Explode, explodeFromCorner(row.ani01ExplodeFrame)),
        )
        leaving.forEach { (frame, block, transition) ->
            if (animate) TransitionManager.beginDelayedTransition(frame, transition.setDuration(SLOW))
            if (visible && block.parent == null) frame.addView(block) else if (!visible) frame.removeView(block)
        }

        if (animate) {
            val grow = TransitionSet()
                .setOrdering(TransitionSet.ORDERING_TOGETHER)
                .addTransition(ChangeBounds())
                .addTransition(Fade())
                .setDuration(SLOW)
            TransitionManager.beginDelayedTransition(row.ani01GrowFrame, grow)
        }
        row.ani01Grow.updateLayoutParams<FrameLayout.LayoutParams> { height = if (visible) context.dp(56) else 0 }
        row.ani01Grow.isInvisible = !visible

        row.ani01Toggle.text = if (visible) "Hide the blocks" else "Show the blocks"
        row.ani01State.text = if (visible) "The blocks are shown" else "The blocks are hidden"
    }

    /** An Explode whose blocks fly away from the frame's top start corner, so the way is always the same. */
    private fun explodeFromCorner(frame: View): Transition = Explode().apply {
        epicenterCallback = object : Transition.EpicenterCallback() {
            override fun onGetEpicenter(transition: Transition): Rect {
                val place = IntArray(2)
                frame.getLocationOnScreen(place)
                val x = if (frame.side > 0) place[0] else place[0] + frame.width
                return Rect(x, place[1], x, place[1])
            }
        }
    }
}

/**
 * ANI-02: content that swaps. A counter in a ViewSwitcher, whose new number comes up from below
 * when it is higher and down from above when it is lower, and a card whose short and long
 * versions swap with a MaterialFadeThrough while the card changes its height.
 */
internal class ContentSwapRow(private val row: ViewsCatAni02Binding, saved: Bundle) : AniRow() {

    private var count = saved.getInt(KEY_02_COUNT, 1)
    private var long = saved.getBoolean(KEY_02_LONG, false)

    init {
        val switcher = row.ani02Counter
        switcher.setFactory {
            TextView(switcher.context).apply {
                id = R.id.ani_02_count
                gravity = Gravity.CENTER
                layoutParams = FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)
                TextViewCompat.setTextAppearance(this, styleOf(MaterialR.attr.textAppearanceDisplaySmall))
            }
        }
        (switcher.currentView as TextView).text = count.toString()
        row.ani02Minus.isEnabled = count > 0
        row.ani02Minus.setOnClickListener { if (count > 0) step(-1) }
        row.ani02Plus.setOnClickListener { step(1) }

        showCard()
        row.ani02Card.setOnClickListener {
            long = !long
            val swap = TransitionSet()
                .setOrdering(TransitionSet.ORDERING_TOGETHER)
                .addTransition(MaterialFadeThrough())
                .addTransition(ChangeBounds())
                .setDuration(SLOW)
            TransitionManager.beginDelayedTransition(row.root, swap)
            showCard()
        }
    }

    override fun save(out: Bundle) {
        out.putInt(KEY_02_COUNT, count)
        out.putBoolean(KEY_02_LONG, long)
    }

    private fun step(by: Int) {
        count += by
        val up = by > 0
        val switcher = row.ani02Counter
        switcher.inAnimation = slide(from = if (up) 1f else -1f, to = 0f, fromAlpha = 0f, toAlpha = 1f)
        switcher.outAnimation = slide(from = 0f, to = if (up) -1f else 1f, fromAlpha = 1f, toAlpha = 0f)
        (switcher.nextView as TextView).text = count.toString()
        switcher.showNext()
        row.ani02Minus.isEnabled = count > 0
    }

    private fun showCard() {
        row.ani02Short.isVisible = !long
        row.ani02Long.isVisible = long
        row.ani02State.text = if (long) "The card shows the long version" else "The card shows the short version"
    }

    private fun styleOf(attr: Int): Int {
        val value = android.util.TypedValue()
        row.root.context.theme.resolveAttribute(attr, value, true)
        return value.resourceId
    }

    /** A vertical slide by a part of the view's own height, with a fade: an old view animation, which is what a ViewSwitcher takes. */
    private fun slide(from: Float, to: Float, fromAlpha: Float, toAlpha: Float): Animation = AnimationSet(true).apply {
        addAnimation(
            TranslateAnimation(
                Animation.RELATIVE_TO_SELF, 0f, Animation.RELATIVE_TO_SELF, 0f,
                Animation.RELATIVE_TO_SELF, from, Animation.RELATIVE_TO_SELF, to,
            ),
        )
        addAnimation(AlphaAnimation(fromAlpha, toAlpha))
        duration = SLOW
    }
}

/**
 * ANI-03: a list and a grid on top of each other. When the chips change, one fades out while the
 * other fades in, with ViewPropertyAnimator on their alpha. At rest the hidden one is invisible.
 */
internal class CrossfadeRow(private val row: ViewsCatAni03Binding, saved: Bundle) : AniRow() {

    private var shown = saved.getInt(KEY_03_LAYOUT, 0)

    init {
        show(animate = false)
        row.ani03Layout.choices(selected = shown) { index ->
            if (index != shown) {
                shown = index
                show(animate = true)
            }
        }
    }

    override fun save(out: Bundle) = out.putInt(KEY_03_LAYOUT, shown)

    override fun destroy() {
        row.ani03List.animate().cancel()
        row.ani03Grid.animate().cancel()
    }

    private fun show(animate: Boolean) {
        val (incoming, outgoing) = if (shown == 0) row.ani03List to row.ani03Grid else row.ani03Grid to row.ani03List
        row.ani03State.text = if (shown == 0) "The list is shown" else "The grid is shown"
        incoming.animate().cancel()
        outgoing.animate().cancel()
        incoming.isVisible = true
        if (!animate) {
            incoming.alpha = 1f
            outgoing.alpha = 0f
            outgoing.isInvisible = true
            return
        }
        incoming.animate().alpha(1f).setDuration(SLOW)
        outgoing.animate().alpha(0f).setDuration(SLOW).withEndAction { outgoing.isInvisible = true }
    }
}
