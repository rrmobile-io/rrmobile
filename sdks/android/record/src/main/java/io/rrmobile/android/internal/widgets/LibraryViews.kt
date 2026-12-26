package io.rrmobile.android.internal.widgets

import android.annotation.SuppressLint
import android.graphics.Canvas
import android.graphics.RectF
import android.graphics.drawable.Drawable
import android.view.View
import android.widget.EditText
import androidx.appcompat.widget.SwitchCompat
import androidx.appcompat.widget.Toolbar
import com.google.android.material.appbar.CollapsingToolbarLayout
import com.google.android.material.carousel.MaskableFrameLayout
import com.google.android.material.checkbox.MaterialCheckBox
import com.google.android.material.chip.Chip
import com.google.android.material.chip.ChipDrawable
import com.google.android.material.imageview.ShapeableImageView
import com.google.android.material.internal.CollapsingTextHelper
import com.google.android.material.materialswitch.MaterialSwitch
import com.google.android.material.shape.Shapeable
import com.google.android.material.slider.Slider
import com.google.android.material.textfield.TextInputLayout
import io.rrmobile.android.internal.drawing.Inside
import io.rrmobile.android.internal.views.ViewTraits

// The only classes of the recorder that name a class of AppCompat or of Material Components.
//
// The recorder is built against the two libraries and brings neither into an app (feature spec
// 007, rule 41). A view of theirs is told by its class name ([ViewTraits]), and only then is one
// of the objects below used, so each one loads only in an app that has its library, when such a
// view is on the screen. Each names the classes of one kind of view and nothing else: an app
// with an older release of a library, which lacks a class, still reads the others.
//
// Everything here calls public methods. A release that lacks one throws a LinkageError where it
// is called, so every caller catches Throwable and leaves that detail out. An app that is
// shrunk keeps these calls right by itself: R8 sees them as it sees the app's own.

/** AppCompat's `SwitchCompat`, which Material's two switches extend. */
internal object CompatSwitches {
    fun track(view: View): Drawable? = (view as SwitchCompat).trackDrawable

    fun thumb(view: View): Drawable? = (view as SwitchCompat).thumbDrawable

    /** Whether it writes "on" or "off" on its thumb. */
    fun showsText(view: View): Boolean = (view as SwitchCompat).showText
}

/** AppCompat's `Toolbar`. */
internal object CompatToolbars {
    fun isToolbar(view: View): Boolean = view is Toolbar
}

/** Material's `MaterialSwitch`: what it draws on its track and on its thumb. */
internal object MaterialSwitches {
    fun decoration(view: View): Drawable? = (view as MaterialSwitch).trackDecorationDrawable

    fun icon(view: View): Drawable? = (view as MaterialSwitch).thumbIconDrawable
}

/** Material's `MaterialCheckBox`: its mark, and whether it stands in the middle while it has no text. */
internal object MaterialChecks {
    fun icon(view: View): Drawable? = (view as MaterialCheckBox).buttonIconDrawable

    fun centered(view: View): Boolean = (view as MaterialCheckBox).isCenterIfNoTextEnabled
}

/** Material's `Chip`. */
internal object MaterialChips {
    fun checkable(view: View): Boolean = (view as Chip).isCheckable

    /**
     * The icons a `ChipDrawable` draws inside itself (feature spec 007, rule 10): its icon, the
     * check mark of a checked chip, and the close icon, each where `ChipDrawable.draw` puts it.
     * The drawable gives each icon the size it draws it at when it draws.
     */
    fun icons(
        drawable: Drawable,
        out: MutableList<Inside>,
    ) {
        val chip = drawable as? ChipDrawable ?: return
        val bounds = chip.bounds
        val rtl = chip.layoutDirection == View.LAYOUT_DIRECTION_RTL
        val middle = bounds.exactCenterY()
        // The icon and the check mark share one place at the start, after the chip's padding.
        val start = chip.chipStartPadding + chip.iconStartPadding
        val checked = chip.isCheckable && chip.state.contains(android.R.attr.state_checked)

        fun atStart(icon: Drawable) {
            val size = icon.bounds
            val left = if (rtl) bounds.right - start - size.width() else bounds.left + start
            out.add(Inside(icon, left, middle - size.height() / 2f))
        }
        if (chip.isChipIconVisible) chip.chipIcon?.let(::atStart)
        if (checked && chip.isCheckedIconVisible) chip.checkedIcon?.let(::atStart)
        // The close icon is a square at the end, before the chip's padding.
        if (chip.isCloseIconVisible) {
            val icon = chip.closeIcon ?: return
            val end = chip.chipEndPadding + chip.closeIconEndPadding
            val size = chip.closeIconSize
            val left = if (rtl) bounds.left + end else bounds.right - end - size
            out.add(Inside(icon, left, middle - size / 2f))
        }
    }
}

/** Material's views that cut what they show to a shape: `ShapeableImageView` and the carousel's `MaskableFrameLayout`. */
internal object MaterialShapes {
    /** The radius of each corner of [view]'s shape over [box], in pixels: top left, top right, bottom right, bottom left. */
    fun corners(
        view: View,
        box: RectF,
    ): FloatArray {
        val model = (view as Shapeable).shapeAppearanceModel
        return floatArrayOf(
            model.topLeftCornerSize.getCornerSize(box),
            model.topRightCornerSize.getCornerSize(box),
            model.bottomRightCornerSize.getCornerSize(box),
            model.bottomLeftCornerSize.getCornerSize(box),
        )
    }

    /** Puts the mask a carousel's item cuts its children to into [out], in the item's own box. False for any other view. */
    fun mask(
        view: View,
        out: RectF,
    ): Boolean {
        if (view !is MaskableFrameLayout) return false
        out.set(view.maskRectF)
        return true
    }

    /** The width in pixels of the outline a `ShapeableImageView` draws along its shape, or 0. */
    fun strokeWidth(view: View): Float = (view as? ShapeableImageView)?.strokeWidth ?: 0f

    /** The color of that outline in the view's state, or 0 for none. */
    fun strokeColor(view: View): Int {
        val colors = (view as? ShapeableImageView)?.strokeColor ?: return 0
        return colors.getColorForState(view.drawableState, colors.defaultColor)
    }
}

/** Material's `Slider`, the one with one thumb. */
internal object MaterialSliders {
    /** Writes the value and the two ends of its range into [out]. */
    fun read(
        view: View,
        out: FloatArray,
    ) {
        val slider = view as Slider
        out[0] = slider.value
        out[1] = slider.valueFrom
        out[2] = slider.valueTo
    }
}

/** Material's `TextInputLayout`. */
internal object MaterialTextFields {
    /** The label it draws, or null when it draws none. */
    fun label(view: View): CharSequence? {
        val field = view as TextInputLayout
        return if (field.isHintEnabled) field.hint else null
    }

    fun editor(view: View): EditText? = (view as TextInputLayout).editText
}

/** Material's `CollapsingToolbarLayout`. */
internal object MaterialCollapsing {
    fun titleEnabled(view: View): Boolean = (view as CollapsingToolbarLayout).isTitleEnabled

    fun title(view: View): CharSequence? = (view as CollapsingToolbarLayout).title

    fun scrim(view: View): Drawable? = (view as CollapsingToolbarLayout).contentScrim
}

/**
 * The helper Material draws a text with that changes its size and place: the label of a text
 * field and the title of a collapsing toolbar. The class is public and is not meant for apps,
 * and its `draw` is the one call the two layouts make themselves on every frame.
 */
internal object MaterialTexts {
    @SuppressLint("RestrictedApi")
    fun draw(
        helper: Any,
        canvas: Canvas,
    ) = (helper as CollapsingTextHelper).draw(canvas)

    @SuppressLint("RestrictedApi")
    fun isHelper(helper: Any?): Boolean = helper is CollapsingTextHelper
}
