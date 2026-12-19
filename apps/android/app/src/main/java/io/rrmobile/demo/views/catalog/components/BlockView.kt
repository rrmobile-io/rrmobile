package io.rrmobile.demo.views.catalog.components

import android.content.Context
import android.graphics.drawable.GradientDrawable
import android.util.AttributeSet
import android.view.Gravity
import androidx.appcompat.widget.AppCompatTextView
import androidx.core.widget.TextViewCompat
import io.rrmobile.demo.R
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.themeColor
import com.google.android.material.R as MaterialR

/**
 * A colored block with a short label: the thing most layout and scrolling demos arrange. It is
 * the twin of Block in the Compose catalog.
 *
 * `app:tone` picks one of four colors, so neighbors are easy to tell apart. The label is
 * `android:text`.
 */
class BlockView @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : AppCompatTextView(context, attrs) {

    private val shape = GradientDrawable().apply { cornerRadius = context.dp(10f) }

    /** Which of the four colors the block has. Any number: it wraps around. */
    var tone: Int = 0
        set(value) {
            field = value
            val (color, onColor) = when (value.mod(4)) {
                0 -> MaterialR.attr.colorPrimaryContainer to MaterialR.attr.colorOnPrimaryContainer
                1 -> MaterialR.attr.colorTertiaryContainer to MaterialR.attr.colorOnTertiaryContainer
                2 -> MaterialR.attr.colorSecondary to MaterialR.attr.colorOnSecondary
                else -> MaterialR.attr.colorSurfaceInverse to MaterialR.attr.colorOnSurfaceInverse
            }
            shape.setColor(context.themeColor(color))
            setTextColor(context.themeColor(onColor))
        }

    init {
        val labelMedium = android.util.TypedValue()
        context.theme.resolveAttribute(MaterialR.attr.textAppearanceLabelMedium, labelMedium, true)
        TextViewCompat.setTextAppearance(this, labelMedium.resourceId)
        gravity = Gravity.CENTER
        if (paddingLeft == 0 && paddingTop == 0 && paddingRight == 0 && paddingBottom == 0) {
            setPadding(context.dp(8), context.dp(4), context.dp(8), context.dp(4))
        }
        background = shape
        val values = context.obtainStyledAttributes(attrs, R.styleable.BlockView)
        tone = values.getInt(R.styleable.BlockView_tone, 0)
        values.recycle()
    }
}
