package io.rrmobile.demo.views.catalog.layout

import android.content.Context
import android.util.AttributeSet
import android.view.View
import android.view.ViewGroup
import io.rrmobile.demo.R
import io.rrmobile.demo.views.ui.dp
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * A ViewGroup of the app (LAY-09): each child starts one step further along than the one above
 * it. Nothing but `onLayout` says where a child goes. `app:staircaseStep` is the step.
 */
class StaircaseLayout @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : ViewGroup(context, attrs) {

    private val step: Int

    init {
        val values = context.obtainStyledAttributes(attrs, R.styleable.StaircaseLayout)
        step = values.getDimensionPixelSize(R.styleable.StaircaseLayout_staircaseStep, 0)
        values.recycle()
    }

    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        var width = 0
        var height = 0
        var index = 0
        forEachShown { child ->
            measureChild(child, widthMeasureSpec, heightMeasureSpec)
            width = max(width, index * step + child.measuredWidth)
            height += child.measuredHeight
            index++
        }
        setMeasuredDimension(
            resolveSize(width + paddingLeft + paddingRight, widthMeasureSpec),
            resolveSize(height + paddingTop + paddingBottom, heightMeasureSpec),
        )
    }

    override fun onLayout(changed: Boolean, left: Int, top: Int, right: Int, bottom: Int) {
        val rightToLeft = layoutDirection == LAYOUT_DIRECTION_RTL
        var y = paddingTop
        var index = 0
        forEachShown { child ->
            val offset = index * step
            // In a right-to-left layout the stairs go down to the left.
            val x = if (rightToLeft) width - paddingRight - offset - child.measuredWidth else paddingLeft + offset
            child.layout(x, y, x + child.measuredWidth, y + child.measuredHeight)
            y += child.measuredHeight
            index++
        }
    }

    private inline fun forEachShown(action: (View) -> Unit) {
        for (index in 0 until childCount) {
            val child = getChildAt(index)
            if (child.visibility != GONE) action(child)
        }
    }
}

/**
 * A ViewGroup of the app (LAY-09) that measures its first child before the others, and then
 * gives every other child exactly the width the first one took. The children are stacked, with
 * a gap of 8 dp. It does what the SubcomposeLayout of the Compose catalog does.
 */
class AsWideAsFirstLayout @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : ViewGroup(context, attrs) {

    /**
     * Told the width, in dp, that the first child took, each time it changes. It is called
     * after the layout pass, so it may change views.
     */
    var onWidthGiven: ((widthDp: Int) -> Unit)? = null

    private val gap = context.dp(8)
    private var givenWidth = -1

    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        var width = 0
        var height = 0
        for (index in 0 until childCount) {
            val child = getChildAt(index)
            if (index == 0) {
                measureChild(child, widthMeasureSpec, heightMeasureSpec)
                width = child.measuredWidth
            } else {
                child.measure(
                    MeasureSpec.makeMeasureSpec(width, MeasureSpec.EXACTLY),
                    getChildMeasureSpec(heightMeasureSpec, 0, child.layoutParams.height),
                )
                height += gap
            }
            height += child.measuredHeight
        }
        setMeasuredDimension(resolveSize(width, widthMeasureSpec), resolveSize(height, heightMeasureSpec))
        if (width != givenWidth) {
            givenWidth = width
            val widthDp = (width / resources.displayMetrics.density).roundToInt()
            post { onWidthGiven?.invoke(widthDp) }
        }
    }

    override fun onLayout(changed: Boolean, left: Int, top: Int, right: Int, bottom: Int) {
        var y = 0
        for (index in 0 until childCount) {
            val child = getChildAt(index)
            val x = if (layoutDirection == LAYOUT_DIRECTION_RTL) width - child.measuredWidth else 0
            child.layout(x, y, x + child.measuredWidth, y + child.measuredHeight)
            y += child.measuredHeight + gap
        }
    }
}
