package io.rrmobile.demo.views.catalog.scrolling

import android.view.LayoutInflater
import android.view.ViewGroup
import android.widget.TextView
import androidx.annotation.IdRes
import androidx.recyclerview.widget.RecyclerView
import androidx.recyclerview.widget.StaggeredGridLayoutManager
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatalogDemoRowBinding
import io.rrmobile.demo.views.catalog.components.BlockView
import io.rrmobile.demo.views.ui.dp

/** A size that fills what the list gives the block, for [BlocksAdapter]. */
internal const val Fill = ViewGroup.LayoutParams.MATCH_PARENT

/**
 * A list of colored blocks: what most of the section's grids and rows show. Every block has the
 * ID [itemId]. The sizes are in dp, or [Fill].
 */
internal class BlocksAdapter(
    @param:IdRes private val itemId: Int,
    private val count: Int,
    private val width: (Int) -> Int = { Fill },
    private val height: (Int) -> Int = { Fill },
    private val fullSpan: (Int) -> Boolean = { false },
    private val tone: (Int) -> Int = { it },
    private val label: (Int) -> String = { "${it + 1}" },
) : RecyclerView.Adapter<BlocksAdapter.Holder>() {

    class Holder(val block: BlockView) : RecyclerView.ViewHolder(block)

    override fun getItemCount(): Int = count

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder {
        val block = LayoutInflater.from(parent.context).inflate(R.layout.views_cat_scr_block, parent, false) as BlockView
        block.id = itemId
        return Holder(block)
    }

    override fun onBindViewHolder(holder: Holder, position: Int) {
        val block = holder.block
        val params = block.layoutParams
        params.width = width(position).let { if (it == Fill) Fill else block.context.dp(it) }
        params.height = height(position).let { if (it == Fill) Fill else block.context.dp(it) }
        (params as? StaggeredGridLayoutManager.LayoutParams)?.isFullSpan = fullSpan(position)
        block.layoutParams = params
        block.text = label(position)
        block.tone = tone(position)
    }
}

/**
 * A list of rows with a colored square and one line of text, as DemoRowsAdapter, with any text.
 * Who changes [count] tells the list which rows came or went.
 */
internal class LabelRowsAdapter(
    var count: Int,
    private val tone: (Int) -> Int = { it },
    private val label: (Int) -> String,
) : RecyclerView.Adapter<LabelRowsAdapter.Holder>() {

    class Holder(val binding: ViewsCatalogDemoRowBinding) : RecyclerView.ViewHolder(binding.root)

    override fun getItemCount(): Int = count

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder =
        Holder(ViewsCatalogDemoRowBinding.inflate(LayoutInflater.from(parent.context), parent, false))

    override fun onBindViewHolder(holder: Holder, position: Int) {
        holder.binding.demoRowBlock.tone = tone(position)
        holder.binding.demoRowText.text = label(position)
    }
}

/**
 * Fills [parent] with [count] blocks of one size, for a scroll view that holds all its children
 * at once. Each block has the ID [itemId].
 */
internal fun addBlocks(
    parent: ViewGroup,
    @IdRes itemId: Int,
    count: Int,
    widthDp: Int,
    heightDp: Int,
    tone: (Int) -> Int = { it },
    label: (Int) -> String = { "${it + 1}" },
) {
    val inflater = LayoutInflater.from(parent.context)
    repeat(count) { index ->
        val block = inflater.inflate(R.layout.views_cat_scr_block, parent, false) as BlockView
        block.id = itemId
        block.layoutParams.width = parent.context.dp(widthDp)
        block.layoutParams.height = parent.context.dp(heightDp)
        block.text = label(index)
        block.tone = tone(index)
        parent.addView(block)
    }
}

/** Fills [parent] with [count] lines of text ("Line 1 of 30"), for a scroll view. */
internal fun addLines(parent: ViewGroup, count: Int) {
    val inflater = LayoutInflater.from(parent.context)
    repeat(count) { index ->
        val line = inflater.inflate(R.layout.views_cat_scr_line, parent, false) as TextView
        line.text = "Line ${index + 1} of $count"
        parent.addView(line)
    }
}
