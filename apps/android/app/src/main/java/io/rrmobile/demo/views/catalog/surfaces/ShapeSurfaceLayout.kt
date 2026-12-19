package io.rrmobile.demo.views.catalog.surfaces

import android.content.Context
import android.content.res.ColorStateList
import android.graphics.drawable.Drawable
import android.graphics.drawable.InsetDrawable
import android.graphics.drawable.RippleDrawable
import android.util.AttributeSet
import android.view.accessibility.AccessibilityNodeInfo
import android.widget.Checkable
import android.widget.FrameLayout
import com.google.android.material.elevation.SurfaceColors
import com.google.android.material.shape.MaterialShapeDrawable
import com.google.android.material.shape.ShapeAppearanceModel
import io.rrmobile.demo.R
import io.rrmobile.demo.views.ui.themeColor
import com.google.android.material.R as MaterialR

/**
 * A FrameLayout with a MaterialShapeDrawable as its background: what a View app has in place of
 * Surface in Compose. The drawable gives the fill, the shape and the border, and the outline the
 * view's shadow is cast from, so `android:elevation` is all a shadow needs.
 *
 * - `app:srfColor`: the fill. A color state list makes it follow the selected or checked state.
 * - `app:srfTonalElevation`: a height; the fill is then the surface color SurfaceColors gives
 *   for that height.
 * - `app:shapeAppearance`: the corners, such as `?attr/shapeAppearanceCornerMedium`.
 * - `app:strokeWidth` and `app:strokeColor`: the border.
 *
 * A clickable one gets a ripple in its shape. It is Checkable, so it can also be toggled; one
 * with `android:checkable` says so to accessibility services.
 */
class ShapeSurfaceLayout @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : FrameLayout(context, attrs), Checkable {

    private var checked = false
    private val checkable: Boolean

    init {
        val values = context.obtainStyledAttributes(attrs, R.styleable.ShapeSurfaceLayout)
        val shape = ShapeAppearanceModel
            .builder(context, values.getResourceId(R.styleable.ShapeSurfaceLayout_shapeAppearance, 0), 0)
            .build()
        val surface = MaterialShapeDrawable(shape)
        surface.fillColor = if (values.hasValue(R.styleable.ShapeSurfaceLayout_srfTonalElevation)) {
            val height = values.getDimension(R.styleable.ShapeSurfaceLayout_srfTonalElevation, 0f)
            ColorStateList.valueOf(SurfaceColors.getColorForElevation(context, height))
        } else {
            values.getColorStateList(R.styleable.ShapeSurfaceLayout_srfColor)
                ?: ColorStateList.valueOf(context.themeColor(MaterialR.attr.colorSurface))
        }
        val strokeWidth = values.getDimension(R.styleable.ShapeSurfaceLayout_strokeWidth, 0f)
        var fill: Drawable = surface
        if (strokeWidth > 0f) {
            surface.setStroke(strokeWidth, values.getColorStateList(R.styleable.ShapeSurfaceLayout_strokeColor))
            // The stroke is drawn half inside and half outside the shape, so the shape is moved
            // in by half the stroke to keep all of it inside the view.
            fill = InsetDrawable(surface, (strokeWidth / 2).toInt())
        }
        background = if (isClickable) {
            val ripple = ColorStateList.valueOf(context.themeColor(android.R.attr.colorControlHighlight))
            RippleDrawable(ripple, fill, MaterialShapeDrawable(shape))
        } else {
            fill
        }
        checkable = values.getBoolean(R.styleable.ShapeSurfaceLayout_android_checkable, false)
        checked = values.getBoolean(R.styleable.ShapeSurfaceLayout_android_checked, false)
        values.recycle()
    }

    override fun isChecked(): Boolean = checked

    override fun setChecked(checked: Boolean) {
        if (this.checked != checked) {
            this.checked = checked
            refreshDrawableState()
        }
    }

    override fun toggle() {
        isChecked = !checked
    }

    override fun onCreateDrawableState(extraSpace: Int): IntArray {
        val state = super.onCreateDrawableState(extraSpace + 1)
        if (isChecked) mergeDrawableStates(state, CHECKED_STATE)
        return state
    }

    @Suppress("DEPRECATION") // The setter that takes a boolean works on every Android version.
    override fun onInitializeAccessibilityNodeInfo(info: AccessibilityNodeInfo) {
        super.onInitializeAccessibilityNodeInfo(info)
        info.isCheckable = checkable
        info.isChecked = checkable && checked
    }

    private companion object {
        val CHECKED_STATE = intArrayOf(android.R.attr.state_checked)
    }
}
