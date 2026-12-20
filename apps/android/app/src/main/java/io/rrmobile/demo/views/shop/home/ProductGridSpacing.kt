package io.rrmobile.demo.views.shop.home

import android.graphics.Rect
import android.view.View
import androidx.recyclerview.widget.GridLayoutManager
import androidx.recyclerview.widget.RecyclerView

/**
 * The gaps of a product grid: [gap] pixels between columns and [below] pixels under every card.
 * An item as wide as the grid, such as a header, gets none.
 */
class ProductGridSpacing(private val gap: Int, private val below: Int) : RecyclerView.ItemDecoration() {

    override fun getItemOffsets(outRect: Rect, view: View, parent: RecyclerView, state: RecyclerView.State) {
        val manager = parent.layoutManager as? GridLayoutManager ?: return
        val params = view.layoutParams as GridLayoutManager.LayoutParams
        val columns = manager.spanCount
        if (columns > 1 && params.spanSize == columns) return
        // Every column gives up the same width, so the cards stay equally wide.
        val column = params.spanIndex
        val before = column * gap / columns
        val after = gap - (column + 1) * gap / columns
        val rightToLeft = parent.layoutDirection == View.LAYOUT_DIRECTION_RTL
        outRect.set(if (rightToLeft) after else before, 0, if (rightToLeft) before else after, below)
    }
}

/** [gap] pixels between the items of a horizontal row. */
class RowSpacing(private val gap: Int) : RecyclerView.ItemDecoration() {

    override fun getItemOffsets(outRect: Rect, view: View, parent: RecyclerView, state: RecyclerView.State) {
        if (parent.getChildAdapterPosition(view) <= 0) return
        if (parent.layoutDirection == View.LAYOUT_DIRECTION_RTL) outRect.right = gap else outRect.left = gap
    }
}
