package io.rrmobile.demo.views.catalog.progress

import android.content.Context
import android.widget.ImageView
import androidx.swiperefreshlayout.widget.CircularProgressDrawable
import com.google.android.material.progressindicator.CircularProgressIndicatorSpec
import com.google.android.material.progressindicator.DeterminateDrawable
import com.google.android.material.progressindicator.IndeterminateDrawable
import io.rrmobile.demo.databinding.ViewsCatPrgBinding
import io.rrmobile.demo.views.ui.themeColor
import com.google.android.material.R as MaterialR

/**
 * The indicators of PRG-V03 and PRG-V04, which are drawables and not views: the arc of pull to
 * refresh in an ImageView, and Material's indicators as the icon of a button, the icon of a chip
 * and the compound drawable of a text. A layout cannot make them, so this class does.
 *
 * A view does not stop a drawable that animates itself, so the section tells this class when the
 * endless samples are switched on and when the screen is in front.
 */
internal class ProgressDrawables(binding: ViewsCatPrgBinding) {

    private val context: Context = binding.root.context
    private val text = binding.prgV04.prgV04Text

    private val heldArcs = listOf(
        arc(binding.prgV03.prgV03Default, CircularProgressDrawable.DEFAULT),
        arc(binding.prgV03.prgV03Large, CircularProgressDrawable.LARGE),
    )
    private val runningArcs = listOf(
        arc(binding.prgV03.prgV03DefaultRunning, CircularProgressDrawable.DEFAULT),
        arc(binding.prgV03.prgV03LargeRunning, CircularProgressDrawable.LARGE),
    )

    private val buttonIcon = IndeterminateDrawable.createCircularDrawable(
        context,
        smallSpec(context.themeColor(MaterialR.attr.colorOnSecondaryContainer)),
    )
    private val chipIcon = IndeterminateDrawable.createCircularDrawable(
        context,
        smallSpec(context.themeColor(androidx.appcompat.R.attr.colorPrimary)),
    )
    private val textDrawable = DeterminateDrawable.createCircularDrawable(
        context,
        smallSpec(context.themeColor(MaterialR.attr.colorTertiary)),
    )

    private var running = false
    private var inFront = false

    init {
        binding.prgV04.prgV04Button.icon = buttonIcon
        binding.prgV04.prgV04Chip.chipIcon = chipIcon
        text.setCompoundDrawablesRelativeWithIntrinsicBounds(textDrawable, null, null, null)
        move()
    }

    /** Holds the arcs and the text's indicator at [value], 0 to 100. */
    fun showValue(value: Int) {
        heldArcs.forEach { arc ->
            // Pull to refresh draws at most four fifths of the circle before it lets go.
            arc.setStartEndTrim(0f, 0.8f * value / 100f)
            arc.arrowEnabled = value > 0
        }
        // A drawable's level goes from 0 to 10000.
        textDrawable.level = value * 100
        text.text = "Uploaded: $value percent"
    }

    fun showRunning(running: Boolean) {
        this.running = running
        move()
    }

    fun resume() {
        inFront = true
        move()
    }

    fun pause() {
        inFront = false
        move()
    }

    /** Starts or stops everything here that moves without end. */
    private fun move() {
        val moving = running && inFront
        runningArcs.forEach { arc -> if (moving) arc.start() else arc.stop() }
        buttonIcon.setVisible(moving, false)
        chipIcon.setVisible(moving, false)
    }

    /** The refresh arc in the app's colors, with its arrow, as the picture of [view]. */
    private fun arc(view: ImageView, style: Int): CircularProgressDrawable =
        CircularProgressDrawable(context).apply {
            setStyle(style)
            setColorSchemeColors(
                context.themeColor(androidx.appcompat.R.attr.colorPrimary),
                context.themeColor(MaterialR.attr.colorTertiary),
            )
            arrowEnabled = true
            view.setImageDrawable(this)
        }

    /** How a small circular indicator in [color] is drawn. */
    private fun smallSpec(color: Int): CircularProgressIndicatorSpec =
        CircularProgressIndicatorSpec(
            context,
            null,
            0,
            MaterialR.style.Widget_Material3_CircularProgressIndicator_ExtraSmall,
        ).apply { indicatorColors = intArrayOf(color) }
}
