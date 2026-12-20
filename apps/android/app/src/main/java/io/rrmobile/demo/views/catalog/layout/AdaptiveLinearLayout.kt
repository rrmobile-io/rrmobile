package io.rrmobile.demo.views.catalog.layout

import android.content.Context
import android.util.AttributeSet
import android.widget.LinearLayout
import androidx.core.view.updateLayoutParams
import io.rrmobile.demo.views.ui.dp
import kotlin.math.roundToInt

/**
 * A layout that reads the width it is given and picks how to lay out its two children: side by
 * side when there is room, stacked when not (LAY-02). It does with `onMeasure` what
 * BoxWithConstraints does in the Compose catalog.
 *
 * The first child is a square, as a photo would be. The second takes the rest of the row, or
 * the full width under the first.
 */
class AdaptiveLinearLayout @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : LinearLayout(context, attrs) {

    /**
     * Told each time the layout is given another width: the width in dp, and whether the
     * children are side by side with it. It is called after the layout pass, so it may change
     * views.
     */
    var onWidthRead: ((widthDp: Int, sideBySide: Boolean) -> Unit)? = null

    private var readWidth = -1
    private var sideBySide: Boolean? = null

    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        val unbounded = MeasureSpec.getMode(widthMeasureSpec) == MeasureSpec.UNSPECIFIED
        val available = MeasureSpec.getSize(widthMeasureSpec)
        val roomForTwo = unbounded || available >= context.dp(SIDE_BY_SIDE_FROM)
        if (roomForTwo != sideBySide && childCount == 2) arrange(roomForTwo)
        super.onMeasure(widthMeasureSpec, heightMeasureSpec)
        if (available != readWidth) {
            readWidth = available
            val widthDp = (available / resources.displayMetrics.density).roundToInt()
            post { onWidthRead?.invoke(widthDp, roomForTwo) }
        }
    }

    /** Gives the two children the layout parameters of a row or of a column. */
    private fun arrange(inRow: Boolean) {
        sideBySide = inRow
        orientation = if (inRow) HORIZONTAL else VERTICAL
        val side = context.dp(FIRST_CHILD)
        val gap = context.dp(GAP)
        getChildAt(0).updateLayoutParams<LayoutParams> {
            width = if (inRow) side else LayoutParams.MATCH_PARENT
            height = side
        }
        // Setting the parameters again, as updateLayoutParams does, is what makes the view
        // work out its left and right margins from the start margin once more.
        getChildAt(1).updateLayoutParams<LayoutParams> {
            width = if (inRow) 0 else LayoutParams.MATCH_PARENT
            height = if (inRow) side else LayoutParams.WRAP_CONTENT
            weight = if (inRow) 1f else 0f
            marginStart = if (inRow) gap else 0
            topMargin = if (inRow) 0 else gap
        }
    }

    private companion object {
        /** The width, in dp, from which the children fit side by side. */
        const val SIDE_BY_SIDE_FROM = 180
        const val FIRST_CHILD = 56
        const val GAP = 8
    }
}
