package io.rrmobile.demo.views.catalog.surfaces

import android.content.Context
import android.content.res.ColorStateList
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ColorFilter
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PixelFormat
import android.graphics.drawable.Drawable
import android.os.Bundle
import android.view.View
import androidx.core.view.doOnLayout
import com.google.android.material.badge.BadgeDrawable
import com.google.android.material.badge.BadgeUtils
import com.google.android.material.badge.ExperimentalBadgeUtils
import io.rrmobile.demo.databinding.ViewsCatSrf01Binding
import io.rrmobile.demo.databinding.ViewsCatSrf02Binding
import io.rrmobile.demo.databinding.ViewsCatSrf07Binding
import io.rrmobile.demo.databinding.ViewsCatSrf08Binding
import io.rrmobile.demo.databinding.ViewsCatSrf09Binding
import io.rrmobile.demo.views.ui.themeColor
import com.google.android.material.R as MaterialR

/*
 * Rows SRF-01, SRF-02 and SRF-07 to SRF-09: surfaces, cards, badges, icons and slider labels.
 */

/** Adds one to the counter [key] and returns the new count. */
internal fun Bundle.addOne(key: String): Int = (getInt(key) + 1).also { putInt(key, it) }

/** SRF-01: the last three surfaces can be pressed: one counts, one is selected, one is checked. */
internal fun setUpSurfaces(row: ViewsCatSrf01Binding, state: Bundle) {
    fun show() {
        val selected = state.getBoolean(KEY_SURFACE_SELECTED)
        val checked = state.getBoolean(KEY_SURFACE_CHECKED, true)
        row.srf01ClickableText.text = "Taps: ${state.getInt(KEY_SURFACE_TAPS)}"
        row.srf01Selectable.isSelected = selected
        row.srf01SelectableText.text = if (selected) "Selected" else "Not selected"
        row.srf01Toggleable.isChecked = checked
        row.srf01ToggleableText.text = if (checked) "On" else "Off"
    }
    row.srf01Clickable.setOnClickListener {
        state.addOne(KEY_SURFACE_TAPS)
        show()
    }
    row.srf01Selectable.setOnClickListener {
        state.putBoolean(KEY_SURFACE_SELECTED, !state.getBoolean(KEY_SURFACE_SELECTED))
        show()
    }
    row.srf01Toggleable.setOnClickListener {
        state.putBoolean(KEY_SURFACE_CHECKED, !state.getBoolean(KEY_SURFACE_CHECKED, true))
        show()
    }
    show()
}

/** SRF-02: the three clickable cards share one counter; the last card is checked by a tap. */
internal fun setUpCards(row: ViewsCatSrf02Binding, state: Bundle) {
    fun show() {
        val taps = "Taps on any card: ${state.getInt(KEY_CARD_TAPS)}"
        row.srf02CardTaps.text = taps
        row.srf02ElevatedTaps.text = taps
        row.srf02OutlinedTaps.text = taps
        val checked = state.getBoolean(KEY_CARD_CHECKED)
        row.srf02Checkable.isChecked = checked
        row.srf02CheckableState.text = if (checked) "Checked. Tap to uncheck." else "Not checked. Tap to check."
    }
    listOf(row.srf02Card, row.srf02Elevated, row.srf02Outlined).forEach { card ->
        card.setOnClickListener {
            state.addOne(KEY_CARD_TAPS)
            show()
        }
    }
    row.srf02Checkable.setOnClickListener {
        state.putBoolean(KEY_CARD_CHECKED, !state.getBoolean(KEY_CARD_CHECKED))
        show()
    }
    show()
}

/**
 * SRF-07: attaches a badge to each anchor. A badge is a drawable in the overlay of its anchor,
 * and it needs the anchor's place to find its own, so it is attached once the anchor is laid out.
 */
@Suppress("DEPRECATION") // The two bottom corners are deprecated; they are shown on purpose.
@androidx.annotation.OptIn(markerClass = [ExperimentalBadgeUtils::class])
internal fun setUpBadges(row: ViewsCatSrf07Binding) {
    fun View.badge(setUp: BadgeDrawable.() -> Unit) {
        val badge = BadgeDrawable.create(context).apply(setUp)
        doOnLayout { BadgeUtils.attachBadgeDrawable(badge, this) }
    }
    row.srf07Dot.badge { }
    row.srf07Number.badge { number = 3 }
    row.srf07Max.badge {
        number = 1200
        maxCharacterCount = 4
    }
    row.srf07Text.badge { text = "NEW" }
    row.srf07TopEnd.badge {
        number = 1
        badgeGravity = BadgeDrawable.TOP_END
    }
    row.srf07TopStart.badge {
        number = 2
        badgeGravity = BadgeDrawable.TOP_START
    }
    row.srf07BottomEnd.badge {
        number = 3
        badgeGravity = BadgeDrawable.BOTTOM_END
    }
    row.srf07BottomStart.badge {
        number = 4
        badgeGravity = BadgeDrawable.BOTTOM_START
    }
    row.srf07Button.badge {
        number = 12
        backgroundColor = row.root.context.themeColor(MaterialR.attr.colorTertiary)
        badgeTextColor = row.root.context.themeColor(MaterialR.attr.colorOnTertiary)
    }
}

/** A diamond drawn on a canvas: an icon that is neither a vector nor a picture file. */
private class DiamondDrawable(context: Context) : Drawable() {

    private val size = (24 * context.resources.displayMetrics.density).toInt()
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val path = Path()

    override fun getIntrinsicWidth(): Int = size

    override fun getIntrinsicHeight(): Int = size

    override fun draw(canvas: Canvas) {
        val box = bounds
        val inset = box.width() / 8f
        path.rewind()
        path.moveTo(box.exactCenterX(), box.top + inset)
        path.lineTo(box.right - inset, box.exactCenterY())
        path.lineTo(box.exactCenterX(), box.bottom - inset)
        path.lineTo(box.left + inset, box.exactCenterY())
        path.close()
        canvas.drawPath(path, paint)
    }

    override fun setAlpha(alpha: Int) {
        paint.alpha = alpha
    }

    override fun setColorFilter(colorFilter: ColorFilter?) {
        paint.colorFilter = colorFilter
    }

    // An ImageView hands its tint to the drawable: a drawable that ignores it is not tinted.
    override fun setTintList(tint: ColorStateList?) {
        paint.color = tint?.defaultColor ?: Color.BLACK
        invalidateSelf()
    }

    @Deprecated("Deprecated in Java")
    override fun getOpacity(): Int = PixelFormat.TRANSLUCENT
}

/** SRF-08: the third icon is a drawable made here. Its tint comes from the layout, as for the others. */
internal fun setUpIcons(row: ViewsCatSrf08Binding) {
    row.srf08Code.setImageDrawable(DiamondDrawable(row.root.context))
}

/** SRF-09: two of the sliders say their value with a unit. */
internal fun setUpSliderLabels(row: ViewsCatSrf09Binding) {
    row.srf09Persistent.setLabelFormatter { value -> "${value.toInt()}% off" }
    row.srf09Formatted.setLabelFormatter { value -> "$${value.toInt()}" }
}

private const val KEY_SURFACE_TAPS = "srf01Taps"
private const val KEY_SURFACE_SELECTED = "srf01Selected"
private const val KEY_SURFACE_CHECKED = "srf01Checked"
private const val KEY_CARD_TAPS = "srf02Taps"
private const val KEY_CARD_CHECKED = "srf02Checked"
