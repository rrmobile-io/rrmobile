package io.rrmobile.demo.views.catalog.scrolling

import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Rect
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.annotation.LayoutRes
import androidx.appcompat.content.res.AppCompatResources
import androidx.recyclerview.widget.ConcatAdapter
import androidx.recyclerview.widget.DividerItemDecoration
import androidx.recyclerview.widget.RecyclerView
import com.google.android.flexbox.FlexboxItemDecoration
import com.google.android.flexbox.FlexboxLayoutManager
import com.google.android.material.divider.MaterialDividerItemDecoration
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatScrBinding
import io.rrmobile.demo.databinding.ViewsCatScrConcatHeaderBinding
import io.rrmobile.demo.databinding.ViewsCatScrTagBinding
import io.rrmobile.demo.shop.data.ShopData
import io.rrmobile.demo.views.catalog.components.DemoRowsAdapter
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.themeColor
import com.google.android.material.R as MaterialR

// SCR-V04: what a list draws between and behind its rows.

private const val BandGroup = 3

/**
 * A decoration of the app's own. It draws a colored band behind every second group of three
 * rows, and asks for space above the first row of each group.
 */
private class BandsDecoration(context: Context) : RecyclerView.ItemDecoration() {

    private val gap = context.dp(12)
    private val paint = Paint().apply { color = context.themeColor(MaterialR.attr.colorTertiaryContainer) }

    override fun getItemOffsets(outRect: Rect, view: View, parent: RecyclerView, state: RecyclerView.State) {
        val position = parent.getChildAdapterPosition(view)
        if (position != RecyclerView.NO_POSITION && position % BandGroup == 0) outRect.top = gap
    }

    /** Drawn before the rows, so the rows are on top of the band. */
    override fun onDraw(canvas: Canvas, parent: RecyclerView, state: RecyclerView.State) {
        for (index in 0 until parent.childCount) {
            val row = parent.getChildAt(index)
            val position = parent.getChildAdapterPosition(row)
            if (position == RecyclerView.NO_POSITION || position / BandGroup % 2 == 0) continue
            canvas.drawRect(0f, row.top + row.translationY, parent.width.toFloat(), row.bottom + row.translationY, paint)
        }
    }
}

/** Tags of different widths. With [grow], each tag takes its share of the room left on its line. */
private class TagsAdapter(private val tags: List<String>, private val grow: Boolean) : RecyclerView.Adapter<TagsAdapter.Holder>() {

    class Holder(val binding: ViewsCatScrTagBinding) : RecyclerView.ViewHolder(binding.root)

    override fun getItemCount(): Int = tags.size

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder {
        val binding = ViewsCatScrTagBinding.inflate(LayoutInflater.from(parent.context), parent, false)
        // The layout manager does not read flex attributes from the item's layout, so this is set here.
        (binding.root.layoutParams as? FlexboxLayoutManager.LayoutParams)?.flexGrow = if (grow) 1f else 0f
        return Holder(binding)
    }

    override fun onBindViewHolder(holder: Holder, position: Int) {
        holder.binding.scrTag.text = tags[position]
    }
}

/** Words of the shop: the names of its categories, brands, products and colors, each once. */
private val ShopTags: List<String> by lazy {
    val products = ShopData.products
    (ShopData.categories.map { it.name } + products.map { it.brand } + products.map { it.name } + products.flatMap { product -> product.colors.map { it.name } })
        .distinct()
}

internal fun setUpDecorations(binding: ViewsCatScrBinding) {
    val context = binding.root.context

    binding.scrV04Divider.adapter = DemoRowsAdapter(count = 12)
    binding.scrV04Divider.addItemDecoration(DividerItemDecoration(context, DividerItemDecoration.VERTICAL))

    binding.scrV04Material.adapter = DemoRowsAdapter(count = 12)
    binding.scrV04Material.addItemDecoration(
        MaterialDividerItemDecoration(context, MaterialDividerItemDecoration.VERTICAL).apply {
            // The line starts where the row's text does.
            dividerInsetStart = context.dp(60)
            isLastItemDecorated = false
        },
    )

    // The squares are dark in every group, so they show on the band too.
    binding.scrV04Bands.adapter = LabelRowsAdapter(count = 18, tone = { 2 + it / BandGroup % 2 }) {
        "Group ${it / BandGroup + 1}, row ${it % BandGroup + 1}"
    }
    binding.scrV04Bands.addItemDecoration(BandsDecoration(context))

    binding.scrV04Flexbox.adapter = TagsAdapter(ShopTags.take(16), grow = false)
    binding.scrV04Flexbox.addItemDecoration(
        FlexboxItemDecoration(context).apply {
            setDrawable(AppCompatResources.getDrawable(context, R.drawable.views_cat_scr_flex_line))
            setOrientation(FlexboxItemDecoration.BOTH)
        },
    )
}

// SCR-V05: a list that wraps.

internal fun setUpTagWall(binding: ViewsCatScrBinding) {
    binding.scrV05Wall.adapter = TagsAdapter(ShopTags, grow = true)
}

// SCR-V07: one list from four adapters.

/** An adapter of one row that does not change: a header or a footer. It can leave the list and come back. */
private class OneRowAdapter(
    @param:LayoutRes private val layout: Int,
    private val bind: (View) -> Unit = {},
) : RecyclerView.Adapter<OneRowAdapter.Holder>() {

    class Holder(view: View) : RecyclerView.ViewHolder(view)

    var isShown = true
        set(value) {
            if (field == value) return
            field = value
            if (value) notifyItemInserted(0) else notifyItemRemoved(0)
        }

    override fun getItemCount(): Int = if (isShown) 1 else 0

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder =
        Holder(LayoutInflater.from(parent.context).inflate(layout, parent, false))

    override fun onBindViewHolder(holder: Holder, position: Int) = bind(holder.itemView)
}

internal fun setUpConcatAdapter(binding: ViewsCatScrBinding, state: ScrollingState) {
    val more = 10
    val header = OneRowAdapter(R.layout.views_cat_scr_concat_header) { view ->
        ViewsCatScrConcatHeaderBinding.bind(view).scrV07Header.text = "A header, from the first adapter"
    }
    val first = LabelRowsAdapter(count = 5, tone = { 0 }) { "First group, row ${it + 1}" }
    val second = LabelRowsAdapter(count = if (state.moreLoaded) 5 + more else 5, tone = { 1 }) { "Second group, row ${it + 1}" }
    val footer = OneRowAdapter(R.layout.views_cat_scr_concat_footer)
    footer.isShown = !state.moreLoaded
    binding.scrV07List.adapter = ConcatAdapter(header, first, second, footer)

    val showButtons = {
        binding.scrV07Load.isEnabled = !state.moreLoaded
        binding.scrV07Reset.isEnabled = state.moreLoaded
    }
    binding.scrV07Load.setOnClickListener {
        state.moreLoaded = true
        second.count += more
        second.notifyItemRangeInserted(5, more)
        footer.isShown = false
        showButtons()
    }
    binding.scrV07Reset.setOnClickListener {
        state.moreLoaded = false
        second.count -= more
        second.notifyItemRangeRemoved(5, more)
        footer.isShown = true
        showButtons()
    }
    showButtons()
}
