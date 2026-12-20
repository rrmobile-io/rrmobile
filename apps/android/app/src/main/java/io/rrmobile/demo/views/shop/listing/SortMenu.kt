package io.rrmobile.demo.views.shop.listing

import android.content.Context
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.BaseAdapter
import androidx.appcompat.widget.ListPopupWindow
import androidx.core.view.isVisible
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsShopListingSortItemBinding
import io.rrmobile.demo.views.ui.dp

/**
 * OVL-04: the sort menu, a list popup under the sort button. It lists the ways to sort, with a
 * check on the chosen one, then a line and "Reset filters and sort".
 *
 * It is a list popup with rows of its own and not a PopupMenu, so that every row has a view ID.
 */
internal class SortMenu(
    context: Context,
    anchor: View,
    chosen: Sort,
    onSort: (Sort) -> Unit,
    onReset: () -> Unit,
    onDismiss: () -> Unit,
) {
    private val popup = ListPopupWindow(context)

    init {
        val rows = Rows(context, chosen)
        popup.anchorView = anchor
        popup.setAdapter(rows)
        popup.isModal = true
        popup.setContentWidth(rows.width())
        popup.setOnItemClickListener { _, _, position, _ ->
            val sort = Sort.entries.getOrNull(position)
            if (sort != null) onSort(sort) else onReset()
            popup.dismiss()
        }
        popup.setOnDismissListener(onDismiss)
    }

    fun show() {
        popup.show()
        popup.listView?.id = R.id.shp_05_sort_menu
    }

    /** Closes the menu without telling [onDismiss]: for when the screen's view goes away. */
    fun close() {
        popup.setOnDismissListener(null)
        popup.dismiss()
    }

    /** The rows: one per way to sort, then the reset row. */
    private class Rows(private val context: Context, private val chosen: Sort) : BaseAdapter() {

        override fun getCount(): Int = Sort.entries.size + 1

        override fun getItem(position: Int): Sort? = Sort.entries.getOrNull(position)

        override fun getItemId(position: Int): Long = position.toLong()

        override fun getView(position: Int, convertView: View?, parent: ViewGroup?): View {
            val binding = if (convertView != null) {
                ViewsShopListingSortItemBinding.bind(convertView)
            } else {
                ViewsShopListingSortItemBinding.inflate(LayoutInflater.from(context), parent, false)
            }
            val sort = getItem(position)
            binding.root.id = sort?.id ?: R.id.shp_05_sort_reset
            binding.shp05SortItemLabel.text = sort?.label ?: "Reset filters and sort"
            binding.shp05SortItemDivider.isVisible = sort == null
            binding.shp05SortItemIcon.isVisible = sort == null
            // Every way to sort keeps room for the check, so the menu is as wide whichever is chosen.
            binding.shp05SortItemCheck.visibility = when (sort) {
                null -> View.GONE
                chosen -> View.VISIBLE
                else -> View.INVISIBLE
            }
            return binding.root
        }

        /** As wide as the widest row, and never wider than the screen leaves room for. */
        fun width(): Int {
            val unbounded = View.MeasureSpec.makeMeasureSpec(0, View.MeasureSpec.UNSPECIFIED)
            var row: View? = null
            var widest = 0
            for (position in 0 until count) {
                row = getView(position, row, null)
                row.measure(unbounded, unbounded)
                widest = maxOf(widest, row.measuredWidth)
            }
            val room = context.resources.displayMetrics.widthPixels - context.dp(32)
            return widest.coerceIn(context.dp(112), room)
        }
    }
}
