package io.rrmobile.demo.views.catalog.animation

import android.animation.LayoutTransition
import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import android.widget.TextView
import androidx.core.view.isInvisible
import androidx.core.view.updateLayoutParams
import androidx.transition.AutoTransition
import androidx.transition.ChangeBounds
import androidx.transition.Fade
import androidx.transition.Slide
import androidx.transition.Transition
import androidx.transition.TransitionManager
import androidx.transition.TransitionSeekController
import androidx.transition.TransitionSet
import com.google.android.material.slider.Slider
import io.rrmobile.demo.databinding.ViewsCatAni05Binding
import io.rrmobile.demo.databinding.ViewsCatAni08Binding
import io.rrmobile.demo.views.catalog.components.choices
import io.rrmobile.demo.views.ui.dp

private const val KEY_05_EXPANDED = "ani_05_expanded"
private const val KEY_05_WIDE = "ani_05_wide"
private const val KEY_05_WITH = "ani_05_with"
private const val KEY_08_CARD = "ani_08_card_shown"
private const val KEY_08_DETAIL = "ani_08_detail_shown"

/**
 * ANI-05: a card whose height follows its text, animated by the LayoutTransition that
 * `android:animateLayoutChanges` gives its layouts, and a row of blocks whose places a
 * transition animates when the first block gets wider: ChangeBounds, or the default
 * AutoTransition, which fades as well.
 */
internal class LayoutChangesRow(private val row: ViewsCatAni05Binding, saved: Bundle) : AniRow() {

    private var expanded = saved.getBoolean(KEY_05_EXPANDED, false)
    private var wide = saved.getBoolean(KEY_05_WIDE, false)
    private var with = saved.getInt(KEY_05_WITH, 0)

    init {
        showCard()
        row.ani05Card.setOnClickListener {
            animateSizes()
            expanded = !expanded
            showCard()
        }

        row.ani05With.choices(selected = with) { with = it }
        showBlocks()
        row.ani05Toggle.setOnClickListener {
            wide = !wide
            val transition = if (with == 0) ChangeBounds() else AutoTransition()
            TransitionManager.beginDelayedTransition(row.ani05Blocks, transition.setDuration(SLOW))
            showBlocks()
        }
    }

    override fun save(out: Bundle) {
        out.putBoolean(KEY_05_EXPANDED, expanded)
        out.putBoolean(KEY_05_WIDE, wide)
        out.putInt(KEY_05_WITH, with)
    }

    /**
     * animateLayoutChanges animates children that come and go. A change of size is animated only
     * once CHANGING is turned on, in the layout that changes and in each one around it: the
     * card's layouts, the row, and the section's column, so that what is under the card glides
     * with it instead of jumping while the card still changes. It is turned on at the first tap,
     * not before: layouts that animate their changes while the activity is made again make the
     * section's scroll view lose its saved place.
     */
    private fun animateSizes() {
        val column = row.root.parent as? ViewGroup
        listOfNotNull<ViewGroup>(row.ani05CardContent, row.ani05CardLayout, row.root, column).forEach { layout ->
            val transition = layout.layoutTransition ?: LayoutTransition().also { layout.layoutTransition = it }
            transition.enableTransitionType(LayoutTransition.CHANGING)
            transition.setDuration(SLOW)
        }
    }

    private fun showCard() {
        row.ani05Text.maxLines = if (expanded) Int.MAX_VALUE else 2
        row.ani05CardState.text = if (expanded) "The card is expanded" else "The card is folded"
    }

    private fun showBlocks() {
        val block = row.ani05Block1
        block.updateLayoutParams { width = block.context.dp(if (wide) 232 else 72) }
        row.ani05Toggle.text = if (wide) "Make the first block narrow" else "Make the first block wide"
        row.ani05BlocksState.text = if (wide) "The first block is wide" else "The first block is narrow"
    }
}

/**
 * ANI-08: transitions that know their end state and wait for the hand. Two samples, each driven
 * by a slider that stands in for a back gesture: one pulls a card away, one goes back from a
 * detail screen to the list under it.
 */
internal class SeekRow(private val row: ViewsCatAni08Binding, saved: Bundle) : AniRow() {

    private val card = PulledAway(
        frame = row.ani08VisibilityFrame,
        target = row.ani08VisibilityCard,
        gesture = row.ani08VisibilityGesture,
        again = row.ani08VisibilityShow,
        state = row.ani08VisibilityState,
        transition = { TransitionSet().addTransition(Slide(Gravity.END)).addTransition(Fade()) },
        shown = saved.getBoolean(KEY_08_CARD, true),
        lines = Lines(
            pulling = "Seeking: the end state is hidden, the card follows the slider",
            shown = "The card is shown",
            hidden = "The card is hidden",
        ),
    )

    private val detail = PulledAway(
        frame = row.ani08ContentFrame,
        target = row.ani08ContentDetail,
        gesture = row.ani08ContentGesture,
        again = row.ani08ContentOpen,
        state = row.ani08ContentState,
        transition = { Slide(Gravity.END) },
        shown = saved.getBoolean(KEY_08_DETAIL, true),
        lines = Lines(
            pulling = "Seeking: the end state is the list, the detail screen follows the slider",
            shown = "The detail screen is shown",
            hidden = "The list screen is shown",
        ),
    )

    override fun save(out: Bundle) {
        out.putBoolean(KEY_08_CARD, card.shown)
        out.putBoolean(KEY_08_DETAIL, detail.shown)
    }

    override fun destroy() {
        card.destroy()
        detail.destroy()
    }

    class Lines(val pulling: String, val shown: String, val hidden: String)

    /**
     * One sample: [target] is hidden by a transition in [frame] that [gesture] seeks. Holding the
     * slider is the gesture in progress, how far it is dragged is its progress, and letting go
     * ends it: past the middle the transition runs to its end, before the middle back to its
     * start. [again] brings the target back with an ordinary transition.
     */
    private class PulledAway(
        private val frame: ViewGroup,
        private val target: View,
        private val gesture: Slider,
        private val again: Button,
        private val state: TextView,
        private val transition: () -> Transition,
        var shown: Boolean,
        private val lines: Lines,
    ) {
        private var controller: TransitionSeekController? = null

        init {
            gesture.keepFromBackGesture()
            show()
            gesture.addOnSliderTouchListener(object : Slider.OnSliderTouchListener {
                override fun onStartTrackingTouch(slider: Slider) = start()
                override fun onStopTrackingTouch(slider: Slider) = release(slider.value)
            })
            gesture.addOnChangeListener { _, value, fromUser ->
                val seeking = controller
                if (fromUser && seeking != null && seeking.isReady) seeking.currentFraction = value
            }
            again.setOnClickListener {
                shown = true
                TransitionManager.beginDelayedTransition(frame, transition().setDuration(SLOW))
                show()
            }
        }

        fun destroy() {
            controller = null
        }

        /** The gesture starts: the end state is set at once, and the transition waits for the hand. */
        private fun start() {
            if (!shown || controller != null) return
            val seeking = TransitionManager.controlDelayedTransition(frame, transition().setDuration(SLOW))
            target.isInvisible = true
            if (seeking == null) {
                // A transition already runs in the frame, so this one cannot be sought: the
                // target is hidden at once and the gesture decides nothing.
                shown = false
                show()
                return
            }
            controller = seeking
            seeking.addOnReadyListener { it.currentFraction = gesture.value }
            state.text = lines.pulling
        }

        /** The gesture ends at [value]: the transition runs on to the end or back to the start. */
        private fun release(value: Float) {
            val seeking = controller ?: return
            controller = null
            val finish = {
                if (value >= 0.5f) {
                    seeking.animateToEnd()
                } else {
                    seeking.animateToStart { target.isInvisible = false }
                }
            }
            if (seeking.isReady) finish() else seeking.addOnReadyListener { finish() }
            shown = value < 0.5f
            gesture.value = 0f
            show(keepTarget = true)
        }

        /** Shows the state. The target's own visibility is set too, unless a transition owns it now. */
        private fun show(keepTarget: Boolean = false) {
            if (!keepTarget) target.isInvisible = !shown
            gesture.isEnabled = shown
            again.isEnabled = !shown
            state.text = if (shown) lines.shown else lines.hidden
        }
    }
}
