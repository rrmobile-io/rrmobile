package io.rrmobile.demo.views.shop.search

import android.content.Context
import android.graphics.Rect
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.recyclerview.widget.DiffUtil
import androidx.recyclerview.widget.GridLayoutManager
import androidx.recyclerview.widget.ListAdapter
import androidx.recyclerview.widget.RecyclerView
import com.google.android.material.button.MaterialButton
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsShopProductCardBinding
import io.rrmobile.demo.databinding.ViewsShopSearchActiveChipBinding
import io.rrmobile.demo.databinding.ViewsShopSearchEmptyBinding
import io.rrmobile.demo.databinding.ViewsShopSearchHeaderBinding
import io.rrmobile.demo.shop.data.Product
import io.rrmobile.demo.views.shop.ShopStore
import io.rrmobile.demo.views.shop.components.ShopViews
import io.rrmobile.demo.views.ui.dp

/** One item of the results: the header, the "nothing matches" notice, or a product. */
internal sealed interface ResultRow {
    data class Header(val title: String, val filters: List<ActiveFilter>) : ResultRow
    data object Empty : ResultRow

    /** [favorite] is here so a heart pressed on another screen shows on this card. */
    data class Card(val product: Product, val favorite: Boolean) : ResultRow
}

/** The rows for a search: the header first, then the products or the notice that there are none. */
internal fun resultRows(query: String, filters: SearchFilters, favorites: Set<Int>): List<ResultRow> {
    val results = searchResults(query, filters)
    val title = when {
        query.isBlank() && filters.activeCount == 0 -> "Everything in the shop"
        query.isBlank() -> resultCount(results.size)
        else -> resultCount(results.size) + " for “$query”"
    }
    return buildList {
        add(ResultRow.Header(title, activeFilters(query, filters)))
        if (results.isEmpty()) add(ResultRow.Empty)
        results.forEach { add(ResultRow.Card(it, it.number in favorites)) }
    }
}

/**
 * The results grid of the search screen. The header and the notice are as wide as the grid; a
 * product takes one column.
 */
internal class SearchResultsAdapter(
    private val store: ShopStore,
    private val onOpenProduct: (Int) -> Unit,
    private val onRemoveFilter: (ActiveFilter) -> Unit,
    private val onClearAll: () -> Unit,
) : ListAdapter<ResultRow, RecyclerView.ViewHolder>(Diff) {

    private class HeaderHolder(val binding: ViewsShopSearchHeaderBinding) : RecyclerView.ViewHolder(binding.root)
    private class EmptyHolder(val binding: ViewsShopSearchEmptyBinding) : RecyclerView.ViewHolder(binding.root)
    private class CardHolder(val binding: ViewsShopProductCardBinding) : RecyclerView.ViewHolder(binding.root)

    /** True when the item at [position] takes the whole width of the grid. */
    fun isFullWidth(position: Int): Boolean = getItem(position) !is ResultRow.Card

    override fun getItemViewType(position: Int): Int = when (getItem(position)) {
        is ResultRow.Header -> R.layout.views_shop_search_header
        ResultRow.Empty -> R.layout.views_shop_search_empty
        is ResultRow.Card -> R.layout.views_shop_product_card
    }

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): RecyclerView.ViewHolder {
        val inflater = LayoutInflater.from(parent.context)
        return when (viewType) {
            R.layout.views_shop_search_header ->
                HeaderHolder(ViewsShopSearchHeaderBinding.inflate(inflater, parent, false))
            R.layout.views_shop_search_empty ->
                EmptyHolder(ViewsShopSearchEmptyBinding.inflate(inflater, parent, false)).also { holder ->
                    holder.binding.shp06ClearAll.setOnClickListener { onClearAll() }
                }
            else -> CardHolder(ViewsShopProductCardBinding.inflate(inflater, parent, false))
        }
    }

    override fun onBindViewHolder(holder: RecyclerView.ViewHolder, position: Int) {
        when (val row = getItem(position)) {
            is ResultRow.Header -> bindHeader((holder as HeaderHolder).binding, row)
            ResultRow.Empty -> Unit
            is ResultRow.Card -> ShopViews.bindProductCard((holder as CardHolder).binding, row.product, store) {
                onOpenProduct(row.product.number)
            }
        }
    }

    override fun onBindViewHolder(holder: RecyclerView.ViewHolder, position: Int, payloads: MutableList<Any>) {
        val row = getItem(position)
        if (payloads.isNotEmpty() && row is ResultRow.Card) {
            // Only the heart changed: the photo is not loaded again.
            val heart = (holder as CardHolder).binding.shopProductFavorite as MaterialButton
            ShopViews.bindFavorite(heart, row.product.number, store)
        } else {
            onBindViewHolder(holder, position)
        }
    }

    /** The title, and the filters that are on as chips, so each can go without opening the sheet. */
    private fun bindHeader(binding: ViewsShopSearchHeaderBinding, row: ResultRow.Header) {
        binding.shp06ResultCount.text = row.title
        val chips = binding.shp06ActiveFilters
        chips.removeAllViews()
        val inflater = LayoutInflater.from(chips.context)
        row.filters.forEach { filter ->
            val chip = ViewsShopSearchActiveChipBinding.inflate(inflater, chips, false).root
            chip.text = filter.label
            chip.closeIconContentDescription = "Remove"
            chip.setOnClickListener { onRemoveFilter(filter) }
            chip.setOnCloseIconClickListener { onRemoveFilter(filter) }
            chips.addView(chip)
        }
        binding.shp06ActiveScroller.visibility = if (row.filters.isEmpty()) View.GONE else View.VISIBLE
    }

    private object Diff : DiffUtil.ItemCallback<ResultRow>() {
        override fun areItemsTheSame(old: ResultRow, new: ResultRow): Boolean = when {
            old is ResultRow.Card && new is ResultRow.Card -> old.product.number == new.product.number
            else -> old::class == new::class
        }

        override fun areContentsTheSame(old: ResultRow, new: ResultRow): Boolean = old == new

        override fun getChangePayload(old: ResultRow, new: ResultRow): Any? =
            if (old is ResultRow.Card && new is ResultRow.Card && old.product == new.product) FAVORITE else null
    }

    private companion object {
        const val FAVORITE = "favorite"
    }
}

/**
 * A grid with as many columns as fit, each at least [minColumnWidth] wide: what
 * GridCells.Adaptive is in Compose. Items that [isFullWidth] says so take a whole row.
 */
internal class AdaptiveGridLayoutManager(
    context: Context,
    private val minColumnWidth: Int,
    private val isFullWidth: (Int) -> Boolean,
) : GridLayoutManager(context, 2) {

    init {
        spanSizeLookup = object : SpanSizeLookup() {
            override fun getSpanSize(position: Int): Int = if (isFullWidth(position)) spanCount else 1
        }
    }

    override fun onLayoutChildren(recycler: RecyclerView.Recycler, state: RecyclerView.State) {
        val room = width - paddingStart - paddingEnd
        if (room > 0) spanCount = (room / minColumnWidth).coerceAtLeast(1)
        super.onLayoutChildren(recycler, state)
    }
}

/**
 * The space around every item of the results: 12dp between two columns and, with the 8dp a
 * product card and the header have at their bottom, 20dp between two rows.
 */
internal class ResultSpacing : RecyclerView.ItemDecoration() {
    override fun getItemOffsets(outRect: Rect, view: View, parent: RecyclerView, state: RecyclerView.State) {
        val context = parent.context
        outRect.set(context.dp(6), 0, context.dp(6), context.dp(12))
    }
}
