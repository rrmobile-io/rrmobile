package io.rrmobile.demo.views.catalog.animation

import android.animation.Animator
import android.animation.AnimatorListenerAdapter
import android.graphics.Color
import android.os.Bundle
import android.view.View
import android.view.ViewAnimationUtils
import androidx.core.view.isInvisible
import androidx.transition.TransitionManager
import androidx.transition.TransitionSet
import com.google.android.material.circularreveal.CircularRevealCompat
import com.google.android.material.circularreveal.CircularRevealWidget
import com.google.android.material.transition.Hold
import com.google.android.material.transition.MaterialArcMotion
import com.google.android.material.transition.MaterialContainerTransform
import com.google.android.material.transition.MaterialElevationScale
import com.google.android.material.transition.MaterialFade
import com.google.android.material.transition.MaterialFadeThrough
import com.google.android.material.transition.MaterialSharedAxis
import io.rrmobile.demo.databinding.ViewsCatAniV04Binding
import io.rrmobile.demo.databinding.ViewsCatAniV06Binding
import io.rrmobile.demo.views.catalog.components.choices
import kotlin.math.hypot

private const val KEY_V04_OPEN = "ani_v04_open"
private const val KEY_V04_BEHIND = "ani_v04_behind"
private const val KEY_V04_AXIS = "ani_v04_axis"
private const val KEY_V04_STEP = "ani_v04_step"
private const val KEY_V04_FADE = "ani_v04_fade"
private const val KEY_V04_BANNER = "ani_v04_banner"
private const val KEY_V06_CARD = "ani_v06_tile"
private const val KEY_V06_FIVE = "ani_v06_five"
private const val KEY_V06_PLAIN = "ani_v06_plain"

/**
 * ANI-V04: Material's motion between views of one screen, each a transition run with
 * TransitionManager.beginDelayedTransition. A floating action button opens into a card with a
 * MaterialContainerTransform while what is behind leaves with a MaterialElevationScale or stays
 * drawn with a Hold; two steps change along a MaterialSharedAxis; two panels swap with a
 * MaterialFadeThrough; a banner comes and goes with a MaterialFade.
 */
internal class MaterialMotionRow(private val row: ViewsCatAniV04Binding, saved: Bundle) : AniRow() {

    private var open = saved.getBoolean(KEY_V04_OPEN, false)
    private var behindWith = saved.getInt(KEY_V04_BEHIND, 0)
    private var axis = saved.getInt(KEY_V04_AXIS, 0)
    private var step = saved.getInt(KEY_V04_STEP, 0)
    private var fadeB = saved.getBoolean(KEY_V04_FADE, false)
    private var banner = saved.getBoolean(KEY_V04_BANNER, false)

    init {
        row.aniV04BehindWith.choices(selected = behindWith) { behindWith = it }
        showCard()
        row.aniV04Fab.setOnClickListener { if (!open) toggleCard() }
        row.aniV04Close.setOnClickListener { if (open) toggleCard() }

        row.aniV04Axis.choices(selected = axis) { axis = it }
        showStep()
        row.aniV04AxisNext.setOnClickListener {
            val forward = step == 0
            step = 1 - step
            val transition = MaterialSharedAxis(axis, forward).apply { duration = SLOW }
            TransitionManager.beginDelayedTransition(row.aniV04AxisFrame, transition)
            showStep()
        }

        showFade()
        row.aniV04FadeSwitch.setOnClickListener {
            fadeB = !fadeB
            TransitionManager.beginDelayedTransition(row.aniV04FadeFrame, MaterialFadeThrough().apply { duration = SLOW })
            showFade()
        }

        showBanner()
        row.aniV04BannerToggle.setOnClickListener {
            banner = !banner
            TransitionManager.beginDelayedTransition(row.aniV04BannerFrame, MaterialFade().apply { duration = SLOW })
            showBanner()
        }
    }

    override fun save(out: Bundle) {
        out.putBoolean(KEY_V04_OPEN, open)
        out.putInt(KEY_V04_BEHIND, behindWith)
        out.putInt(KEY_V04_AXIS, axis)
        out.putInt(KEY_V04_STEP, step)
        out.putBoolean(KEY_V04_FADE, fadeB)
        out.putBoolean(KEY_V04_BANNER, banner)
    }

    private fun toggleCard() {
        open = !open
        val (from, to) = if (open) row.aniV04Fab to row.aniV04Tile else row.aniV04Tile to row.aniV04Fab
        val transform = MaterialContainerTransform().apply {
            startView = from
            endView = to
            addTarget(to)
            setPathMotion(MaterialArcMotion())
            scrimColor = Color.TRANSPARENT
            duration = SLOW
        }
        // What is behind the card shrinks away while the card opens, and grows back while it closes.
        val behind = if (behindWith == 0) MaterialElevationScale(!open) else Hold()
        behind.addTarget(row.aniV04Behind)
        behind.duration = SLOW
        val set = TransitionSet().setOrdering(TransitionSet.ORDERING_TOGETHER).addTransition(transform).addTransition(behind)
        TransitionManager.beginDelayedTransition(row.aniV04ContainerFrame, set)
        showCard()
    }

    private fun showCard() {
        row.aniV04Fab.isInvisible = open
        row.aniV04Tile.isInvisible = !open
        row.aniV04Behind.isInvisible = open
        row.aniV04TileState.text = if (open) "The card is open" else "The button is shown"
    }

    private fun showStep() {
        row.aniV04Panel1.isInvisible = step != 0
        row.aniV04Panel2.isInvisible = step == 0
        row.aniV04AxisNext.text = if (step == 0) "Next step" else "Previous step"
        row.aniV04AxisState.text = "Step ${step + 1} is shown"
    }

    private fun showFade() {
        row.aniV04FadeA.isInvisible = fadeB
        row.aniV04FadeB.isInvisible = !fadeB
        row.aniV04FadeSwitch.text = if (fadeB) "Show the orders" else "Show the wishlist"
        row.aniV04FadeState.text = if (fadeB) "The wishlist is shown" else "Orders are shown"
    }

    private fun showBanner() {
        row.aniV04Banner.isInvisible = !banner
        row.aniV04BannerToggle.text = if (banner) "Hide the banner" else "Show the banner"
        row.aniV04BannerState.text = if (banner) "The banner is shown" else "The banner is hidden"
    }
}

/**
 * ANI-V06: views revealed in a growing circle. A CircularRevealCardView opens from its button
 * with CircularRevealCompat.createCircularReveal, which sets the circle the card clips its own
 * drawing to; the five other CircularReveal layouts do the same from their middles; a plain view
 * is revealed by the platform's ViewAnimationUtils.createCircularReveal, which clips it in the
 * renderer.
 */
internal class CircularRevealRow(private val row: ViewsCatAniV06Binding, saved: Bundle) : AniRow() {

    private var cardOpen = saved.getBoolean(KEY_V06_CARD, false)
    private var fiveShown = saved.getBoolean(KEY_V06_FIVE, true)
    private var plainShown = saved.getBoolean(KEY_V06_PLAIN, true)
    private val running = mutableListOf<Animator>()

    private val five: List<View> = listOf(row.aniV06FrameLayout, row.aniV06Linear, row.aniV06Relative, row.aniV06Grid, row.aniV06Coordinator)

    init {
        row.aniV06Tile.isInvisible = !cardOpen
        if (cardOpen) row.aniV06Open.hide() else row.aniV06Open.show()
        five.forEach { it.isInvisible = !fiveShown }
        row.aniV06Plain.isInvisible = !plainShown
        show()

        row.aniV06Open.setOnClickListener { if (!cardOpen) revealCard(open = true) }
        row.aniV06Close.setOnClickListener { if (cardOpen) revealCard(open = false) }
        row.aniV06Samples.setOnClickListener {
            fiveShown = !fiveShown
            five.forEach { reveal(it, it.width / 2f, it.height / 2f, fiveShown) }
            show()
        }
        row.aniV06PlainToggle.setOnClickListener {
            plainShown = !plainShown
            val plain = row.aniV06Plain
            val radius = hypot(plain.width / 2f, plain.height / 2f)
            plain.isInvisible = false
            ViewAnimationUtils.createCircularReveal(
                plain, plain.width / 2, plain.height / 2,
                if (plainShown) 0f else radius, if (plainShown) radius else 0f,
            ).run(onEnd = { plain.isInvisible = !plainShown })
            show()
        }
    }

    override fun save(out: Bundle) {
        out.putBoolean(KEY_V06_CARD, cardOpen)
        out.putBoolean(KEY_V06_FIVE, fiveShown)
        out.putBoolean(KEY_V06_PLAIN, plainShown)
    }

    override fun destroy() {
        running.toList().forEach { it.cancel() }
        running.clear()
    }

    /** Opens the card in a circle that grows from the middle of its button, or closes it into it. */
    private fun revealCard(open: Boolean) {
        cardOpen = open
        val card = row.aniV06Tile
        val button = row.aniV06Open
        val x = button.left + button.width / 2f - card.left
        val y = button.top + button.height / 2f - card.top
        reveal(card, x, y, open)
        if (open) button.hide() else button.show()
        show()
    }

    /** Grows or shrinks the circle of a CircularReveal [widget] around ([x], [y]), in its own coordinates. */
    private fun reveal(widget: View, x: Float, y: Float, shown: Boolean) {
        val reveal = widget as CircularRevealWidget
        // The circle that covers the whole view from that point: to its farthest corner.
        val radius = maxOf(
            hypot(x, y),
            hypot(widget.width - x, y),
            hypot(x, widget.height - y),
            hypot(widget.width - x, widget.height - y),
        )
        widget.isInvisible = false
        val animator = CircularRevealCompat.createCircularReveal(reveal, x, y, if (shown) 0f else radius, if (shown) radius else 0f)
        animator.addListener(CircularRevealCompat.createCircularRevealListener(reveal))
        animator.run(onEnd = {
            widget.isInvisible = !shown
            // Shown in full: no circle is left to clip to.
            reveal.revealInfo = null
        })
    }

    private fun Animator.run(onEnd: () -> Unit) {
        duration = SLOW
        addListener(object : AnimatorListenerAdapter() {
            override fun onAnimationEnd(animation: Animator) {
                running.remove(animation)
                onEnd()
            }
        })
        running.add(this)
        start()
    }

    private fun show() {
        row.aniV06Samples.text = if (fiveShown) "Hide the five" else "Reveal the five"
        row.aniV06PlainToggle.text = if (plainShown) "Hide the view" else "Reveal the view"
        row.aniV06State.text = (if (cardOpen) "The card is open. " else "The card is closed. ") +
            (if (fiveShown) "The five are shown. " else "The five are hidden. ") +
            (if (plainShown) "The plain view is shown" else "The plain view is hidden")
    }
}
