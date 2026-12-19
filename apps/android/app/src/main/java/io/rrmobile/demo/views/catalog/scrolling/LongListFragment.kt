package io.rrmobile.demo.views.catalog.scrolling

import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Typeface
import android.os.Bundle
import android.text.TextPaint
import android.util.TypedValue
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.fragment.app.Fragment
import androidx.fragment.app.viewModels
import androidx.lifecycle.ViewModel
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.RecyclerView
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatScrLongListBinding
import io.rrmobile.demo.databinding.ViewsCatScrLongListCardBinding
import io.rrmobile.demo.databinding.ViewsCatScrLongListPhotoBinding
import io.rrmobile.demo.databinding.ViewsCatScrLongListPlainBinding
import io.rrmobile.demo.databinding.ViewsCatScrLongListSwitchBinding
import io.rrmobile.demo.databinding.ViewsCatScrLongListTwoLineBinding
import io.rrmobile.demo.sdk.Recording
import io.rrmobile.demo.shop.data.DemoImages
import io.rrmobile.demo.shop.data.ShopData
import io.rrmobile.demo.views.catalog.CatalogNavigator
import io.rrmobile.demo.views.catalog.ViewsCatalogActivity
import io.rrmobile.demo.views.ui.applyWindowInsets
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.loadImage
import io.rrmobile.demo.views.ui.setUpTopBar
import io.rrmobile.demo.views.ui.themeColor
import com.google.android.material.R as MaterialR

private const val RowCount = 1000
private const val GroupSize = 50

/** The five kinds of row in the long list. Each kind is a view type of its own, so views are reused within a kind. */
private enum class RowKind { Plain, TwoLine, Photo, Card, Toggle }

/** What the user did on the long list, kept while the activity is made again. */
class LongListState : ViewModel() {
    var reversed = false

    /** The numbers of the rows whose switch is on. Rows that scroll away lose their views, so this is kept outside them. */
    val turnedOn = mutableSetOf<Int>()
}

/**
 * SCR-01 on a screen of its own: a RecyclerView of 1,000 rows of five kinds, in groups of 50
 * with headers that stay at the edge while their group is on screen, with padding the rows
 * scroll through, and with a chip that reverses the layout.
 *
 * The headers are not rows and not views: an ItemDecoration leaves room for them and draws them.
 */
class LongListFragment : Fragment(R.layout.views_cat_scr_long_list) {

    private val state: LongListState by viewModels()

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatScrLongListBinding.bind(view)
        setUpTopBar(binding.topBar, "RecyclerView", onBack = (requireActivity() as CatalogNavigator)::back)

        val list = binding.scr01List
        val manager = list.layoutManager as LinearLayoutManager
        val headers = GroupHeaderDecoration(view.context, ownBottomPadding = list.paddingBottom)
        list.addItemDecoration(headers)
        list.adapter = LongListAdapter(state.turnedOn)
        // The bottom padding keeps the last row clear of the navigation bar, and the list still
        // draws behind the bar while it scrolls.
        applyWindowInsets(view, top = binding.topBar.root, bottom = list)

        val reverse = { reversed: Boolean ->
            state.reversed = reversed
            manager.reverseLayout = reversed
            headers.reversed = reversed
            list.invalidateItemDecorations()
        }
        binding.scr01Reverse.isChecked = state.reversed
        reverse(state.reversed)
        binding.scr01Reverse.setOnCheckedChangeListener { _, checked ->
            if (checked != state.reversed) {
                // A list that is turned around starts again at its first row. Keep the row that
                // was at the leading edge there instead.
                val first = manager.findFirstVisibleItemPosition()
                reverse(checked)
                if (first > 0) manager.scrollToPositionWithOffset(first, 0)
            }
        }

        val showPosition = {
            binding.scr01Position.text = "First visible index: ${manager.findFirstVisibleItemPosition().coerceAtLeast(0)}"
        }
        list.addOnScrollListener(object : RecyclerView.OnScrollListener() {
            override fun onScrolled(recyclerView: RecyclerView, dx: Int, dy: Int) = showPosition()
        })
        showPosition()
    }

    override fun onResume() {
        super.onResume()
        Recording.screen("views/catalog/scrolling/long-list", ViewsCatalogActivity.OWNER)
    }
}

private class LongListAdapter(private val turnedOn: MutableSet<Int>) : RecyclerView.Adapter<RecyclerView.ViewHolder>() {

    class PlainHolder(val binding: ViewsCatScrLongListPlainBinding) : RecyclerView.ViewHolder(binding.root)
    class TwoLineHolder(val binding: ViewsCatScrLongListTwoLineBinding) : RecyclerView.ViewHolder(binding.root)
    class PhotoHolder(val binding: ViewsCatScrLongListPhotoBinding) : RecyclerView.ViewHolder(binding.root)
    class CardHolder(val binding: ViewsCatScrLongListCardBinding) : RecyclerView.ViewHolder(binding.root)
    class ToggleHolder(val binding: ViewsCatScrLongListSwitchBinding) : RecyclerView.ViewHolder(binding.root)

    override fun getItemCount(): Int = RowCount

    /** Row numbers start at 1. */
    private fun kind(position: Int): RowKind = RowKind.entries[(position + 1) % RowKind.entries.size]

    override fun getItemViewType(position: Int): Int = kind(position).ordinal

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): RecyclerView.ViewHolder {
        val inflater = LayoutInflater.from(parent.context)
        return when (RowKind.entries[viewType]) {
            RowKind.Plain -> PlainHolder(ViewsCatScrLongListPlainBinding.inflate(inflater, parent, false))
            RowKind.TwoLine -> TwoLineHolder(ViewsCatScrLongListTwoLineBinding.inflate(inflater, parent, false))
            RowKind.Photo -> PhotoHolder(ViewsCatScrLongListPhotoBinding.inflate(inflater, parent, false))
            RowKind.Card -> CardHolder(ViewsCatScrLongListCardBinding.inflate(inflater, parent, false))
            RowKind.Toggle -> ToggleHolder(ViewsCatScrLongListSwitchBinding.inflate(inflater, parent, false))
        }
    }

    override fun onBindViewHolder(holder: RecyclerView.ViewHolder, position: Int) {
        val number = position + 1
        when (holder) {
            is PlainHolder -> holder.binding.scr01Row.text = "Row $number"

            is TwoLineHolder -> {
                holder.binding.scr01RowBlock.text = "${number % 100}"
                holder.binding.scr01RowBlock.tone = number
                holder.binding.scr01RowTitle.text = "Row $number"
            }

            is PhotoHolder -> {
                val product = ShopData.products[number % ShopData.products.size]
                holder.binding.scr01RowPhoto.loadImage(DemoImages.product(product.number))
                holder.binding.scr01RowTitle.text = "Row $number: ${product.name}"
                holder.binding.scr01RowBrand.text = product.brand
            }

            is CardHolder -> holder.binding.scr01RowTitle.text = "Row $number: a card"

            is ToggleHolder -> {
                holder.binding.scr01RowTitle.text = "Row $number: a switch"
                val switch = holder.binding.scr01RowSwitch
                // The view was another row's a moment ago: its listener must not hear this row's state being set.
                switch.setOnCheckedChangeListener(null)
                switch.isChecked = number in turnedOn
                switch.setOnCheckedChangeListener { _, checked ->
                    if (checked) turnedOn += number else turnedOn -= number
                }
            }
        }
    }
}

/**
 * Leaves room for a header before the first row of each group of 50, and draws the headers. The
 * header of the group at the leading edge stays at that edge until the next header pushes it out.
 * It also puts the small gap between rows.
 *
 * In a reversed list the first row is at the bottom, so a group's header is below its rows and
 * stays at the bottom edge.
 *
 * @param ownBottomPadding the list's bottom padding before the navigation bar's height is added,
 *   so a header that stays at the bottom stays above the bar
 */
private class GroupHeaderDecoration(context: Context, private val ownBottomPadding: Int) : RecyclerView.ItemDecoration() {

    var reversed = false

    private val height = context.dp(36)
    private val gap = context.dp(4)
    private val corner = context.dp(10f)
    private val textInset = context.dp(12f)
    private val bounds = RectF()
    private val background = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = context.themeColor(MaterialR.attr.colorSurfaceContainerHigh)
    }
    private val text = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
        color = context.themeColor(MaterialR.attr.colorOnSurface)
        textSize = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP, 14f, context.resources.displayMetrics)
        typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
    }

    override fun getItemOffsets(outRect: Rect, view: View, parent: RecyclerView, state: RecyclerView.State) {
        val position = parent.getChildAdapterPosition(view)
        if (position == RecyclerView.NO_POSITION) return
        val header = if (position % GroupSize == 0) height + gap else 0
        if (reversed) outRect.set(0, gap, 0, header) else outRect.set(0, header, 0, gap)
    }

    /** Drawn after the rows, so the rows pass under a header that stays at the edge. */
    override fun onDrawOver(canvas: Canvas, parent: RecyclerView, state: RecyclerView.State) {
        // Where the header of each group that starts on screen lies when nothing holds it.
        var edgeRow = RecyclerView.NO_POSITION
        val natural = HashMap<Int, Float>()
        for (index in 0 until parent.childCount) {
            val row = parent.getChildAt(index)
            val position = parent.getChildAdapterPosition(row)
            if (position == RecyclerView.NO_POSITION) continue
            if (edgeRow == RecyclerView.NO_POSITION || position < edgeRow) edgeRow = position
            if (position % GroupSize == 0) {
                natural[position / GroupSize] = if (reversed) row.bottom + gap + row.translationY else row.top - gap - height + row.translationY
            }
        }
        if (edgeRow == RecyclerView.NO_POSITION) return

        // The group of the row at the leading edge: its header stays at that edge.
        val held = edgeRow / GroupSize
        val next = natural[held + 1]
        val heldAt = if (reversed) {
            val edge = (parent.height - (parent.paddingBottom - ownBottomPadding) - height).toFloat()
            maxOf(minOf(natural[held] ?: edge, edge), next?.plus(height + gap) ?: Float.NEGATIVE_INFINITY)
        } else {
            minOf(maxOf(natural[held] ?: 0f, 0f), next?.minus(height + gap) ?: Float.POSITIVE_INFINITY)
        }
        for ((group, top) in natural) if (group != held) drawHeader(canvas, parent, group, top)
        drawHeader(canvas, parent, held, heldAt)
    }

    private fun drawHeader(canvas: Canvas, parent: RecyclerView, group: Int, top: Float) {
        val first = group * GroupSize + 1
        val title = "Rows $first to ${first + GroupSize - 1}"
        bounds.set(parent.paddingLeft.toFloat(), top, (parent.width - parent.paddingRight).toFloat(), top + height)
        canvas.drawRoundRect(bounds, corner, corner, background)
        val rightToLeft = parent.layoutDirection == View.LAYOUT_DIRECTION_RTL
        val x = if (rightToLeft) bounds.right - textInset - text.measureText(title) else bounds.left + textInset
        val baseline = bounds.centerY() - (text.descent() + text.ascent()) / 2
        canvas.drawText(title, x, baseline, text)
    }
}
