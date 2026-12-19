package io.rrmobile.demo.views.catalog.scrolling

import android.content.Context
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.AdapterView
import android.widget.ArrayAdapter
import android.widget.BaseAdapter
import android.widget.SimpleExpandableListAdapter
import android.widget.TextView
import androidx.annotation.IdRes
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatScrBinding
import io.rrmobile.demo.databinding.ViewsCatScrListRowBinding
import io.rrmobile.demo.databinding.ViewsCatScrListRowNoteBinding
import io.rrmobile.demo.shop.data.ShopData
import io.rrmobile.demo.views.catalog.components.BlockView
import io.rrmobile.demo.views.ui.dp

// The lists that came before RecyclerView. They take their rows from an Adapter too, and reuse
// the views of rows that have left the screen.

// SCR-V01: ListView.

/** Rows of two kinds: every fifth row has a second line. */
private class ListRowsAdapter(context: Context) : ArrayAdapter<String>(context, 0) {

    override fun getViewTypeCount(): Int = 2

    override fun getItemViewType(position: Int): Int = if (position % 5 == 4) 1 else 0

    override fun getView(position: Int, convertView: View?, parent: ViewGroup): View {
        val inflater = LayoutInflater.from(parent.context)
        return if (getItemViewType(position) == 1) {
            val binding = convertView?.let(ViewsCatScrListRowNoteBinding::bind)
                ?: ViewsCatScrListRowNoteBinding.inflate(inflater, parent, false)
            binding.scrV01RowNoteTitle.text = getItem(position)
            binding.root
        } else {
            val binding = convertView?.let(ViewsCatScrListRowBinding::bind)
                ?: ViewsCatScrListRowBinding.inflate(inflater, parent, false)
            binding.scrV01Row.text = getItem(position)
            binding.root
        }
    }
}

internal fun setUpListView(binding: ViewsCatScrBinding, state: ScrollingState) {
    val list = binding.scrV01List
    val inflater = LayoutInflater.from(list.context)
    val rowNames = List(60) { "Row ${it + 1}" }

    // The header and the footer scroll with the rows, and cannot be chosen.
    val header = inflater.inflate(R.layout.views_cat_scr_list_edge, list, false) as TextView
    header.id = R.id.scr_v01_header
    header.text = "Header view: 60 rows follow"
    list.addHeaderView(header, null, false)
    val footer = inflater.inflate(R.layout.views_cat_scr_list_edge, list, false) as TextView
    footer.id = R.id.scr_v01_footer
    footer.text = "Footer view: the end of the list"
    list.addFooterView(footer, null, false)

    val rows = ListRowsAdapter(list.context)
    list.adapter = rows
    // The list shows this view in its place while its adapter has no rows.
    list.emptyView = binding.scrV01Empty

    val show = {
        if (state.listCleared) {
            rows.clear()
        } else if (rows.isEmpty) {
            rows.addAll(rowNames)
        }
        binding.scrV01Clear.isEnabled = !state.listCleared
        binding.scrV01Fill.isEnabled = state.listCleared
        binding.scrV01Result.text = state.listTapped?.let { "Tapped: $it" } ?: "Tap a row"
    }
    list.onItemClickListener = AdapterView.OnItemClickListener { parent, _, position, _ ->
        state.listTapped = parent.getItemAtPosition(position) as? String
        show()
    }
    binding.scrV01Clear.setOnClickListener {
        state.listCleared = true
        show()
    }
    binding.scrV01Fill.setOnClickListener {
        state.listCleared = false
        show()
    }
    show()
}

// SCR-V02: GridView and ExpandableListView.

/** [count] blocks, for an adapter view that sizes its own children. Each block has the ID [itemId]. */
private class BlockItemsAdapter(
    @param:IdRes private val itemId: Int,
    private val count: Int,
    private val widthDp: Int,
    private val heightDp: Int,
    private val label: (Int) -> String,
) : BaseAdapter() {

    override fun getCount(): Int = count

    override fun getItem(position: Int): Any = label(position)

    override fun getItemId(position: Int): Long = position.toLong()

    override fun getView(position: Int, convertView: View?, parent: ViewGroup): View {
        val block = convertView as? BlockView
            ?: (LayoutInflater.from(parent.context).inflate(R.layout.views_cat_scr_block, parent, false) as BlockView)
        block.id = itemId
        val width = if (widthDp == Fill) Fill else parent.context.dp(widthDp)
        val height = if (heightDp == Fill) Fill else parent.context.dp(heightDp)
        block.layoutParams.width = width
        block.layoutParams.height = height
        // A StackView does not read the size above: it lets each child be as small as it likes.
        block.minimumWidth = width.coerceAtLeast(0)
        block.minimumHeight = height.coerceAtLeast(0)
        block.text = label(position)
        block.tone = position
        return block
    }
}

internal fun setUpGridAndExpandableList(binding: ViewsCatScrBinding, state: ScrollingState) {
    // The grid gives each cell the width of a column; the cell says how tall it is.
    binding.scrV02Grid.adapter =
        BlockItemsAdapter(itemId = R.id.scr_v02_cell, count = 40, widthDp = Fill, heightDp = 48, label = { "${it + 1}" })

    // Three of the shop's categories, each with its products.
    val groups = ShopData.categories.take(3)
    val products = groups.map { category -> ShopData.products.filter { it.categoryId == category.id }.map { it.name } }
    val name = "name"
    val list = binding.scrV02Expandable
    list.setAdapter(
        SimpleExpandableListAdapter(
            list.context,
            groups.map { mapOf(name to it.name) },
            R.layout.views_cat_scr_expandable_group,
            arrayOf(name),
            intArrayOf(R.id.scr_v02_group),
            products.map { names -> names.map { mapOf(name to it) } },
            R.layout.views_cat_scr_expandable_child,
            arrayOf(name),
            intArrayOf(R.id.scr_v02_child),
        ),
    )
    val show = {
        binding.scrV02Result.text = state.expandableTapped?.let { "Tapped: $it" } ?: "Open a group and tap a product"
    }
    list.setOnChildClickListener { _, _, group, child, _ ->
        state.expandableTapped = products[group][child]
        show()
        true
    }
    show()
}

// SCR-V08: Gallery and StackView.

// Gallery has been deprecated since Android 4.1. The row shows it because old apps still have it.
@Suppress("DEPRECATION")
internal fun setUpGalleryAndStack(binding: ViewsCatScrBinding) {
    val gallery = binding.scrV08Gallery
    gallery.adapter =
        BlockItemsAdapter(itemId = R.id.scr_v08_card, count = 6, widthDp = 120, heightDp = 80, label = { "Card ${it + 1}" })
    // The gallery chooses the card nearest its center, also while it is dragged.
    gallery.onItemSelectedListener = object : AdapterView.OnItemSelectedListener {
        override fun onItemSelected(parent: AdapterView<*>?, view: View?, position: Int, id: Long) {
            binding.scrV08GalleryResult.text = "Chosen: Card ${position + 1}"
        }

        override fun onNothingSelected(parent: AdapterView<*>?) = Unit
    }

    binding.scrV08Stack.adapter =
        BlockItemsAdapter(itemId = R.id.scr_v08_stack_card, count = 5, widthDp = 200, heightDp = 120, label = { "Card ${it + 1}" })
}
