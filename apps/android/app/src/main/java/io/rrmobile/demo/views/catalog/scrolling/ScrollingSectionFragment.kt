package io.rrmobile.demo.views.catalog.scrolling

import android.os.Bundle
import android.os.Parcelable
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.fragment.app.viewModels
import androidx.recyclerview.widget.DefaultItemAnimator
import androidx.recyclerview.widget.DiffUtil
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.ListAdapter
import androidx.recyclerview.widget.RecyclerView
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatScrBinding
import io.rrmobile.demo.databinding.ViewsCatScrChangeRowBinding
import io.rrmobile.demo.databinding.ViewsCatScrShelfBinding
import io.rrmobile.demo.views.catalog.components.SectionFragment
import io.rrmobile.demo.views.ui.dp

/**
 * Catalog section SCR: lists, grids, pagers and everything else that scrolls. Rows SCR-01 to
 * SCR-15 are those of the Compose catalog; SCR-V01 to SCR-V08 are widgets only Views have.
 *
 * The lists inside the page have a fixed height. A drag on one scrolls that list, and a drag
 * anywhere else scrolls the page. Two kinds of scrolling are kept apart on purpose: a view that
 * holds all its content and moves it (ScrollView and its relatives), and a list that makes its
 * rows as they come into view (RecyclerView, ListView and theirs).
 *
 * The grids (SCR-04, SCR-05) are in Grids.kt, the pagers, carousels and snapping lists (SCR-08,
 * SCR-09, SCR-V03, SCR-V06) in PagersAndCarousels.kt, the gesture rows (SCR-10 to SCR-13, SCR-15)
 * in ScrollGestures.kt, the decorations and adapters of lists (SCR-V04, SCR-V05, SCR-V07) in
 * ListDecorations.kt, the older widgets (SCR-V01, SCR-V02, SCR-V08) in AdapterViews.kt, and the
 * two rows that need the whole window (SCR-01, SCR-07) in LongListFragment.kt and
 * CollapsingBarFragment.kt.
 */
class ScrollingSectionFragment : SectionFragment(title = "Lists and scrolling", route = "scrolling", content = R.layout.views_cat_scr) {

    private val state: ScrollingState by viewModels()

    /** The section's views, while they exist: some of their state is read when they go away. */
    private var binding: ViewsCatScrBinding? = null

    override fun onSectionCreated(content: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatScrBinding.bind(content)
        this.binding = binding

        binding.scr01Open.setOnClickListener { navigator.open(LongListFragment()) }
        setUpItemChanges(binding, state)
        setUpShelves(binding, state)
        setUpGrids(binding)
        setUpScrollViews(binding)
        binding.scr07Open.setOnClickListener { navigator.open(CollapsingBarFragment()) }
        setUpPagers(binding, this)
        setUpCarousels(binding, state)
        setUpPullToRefresh(binding, state, viewLifecycleOwner)
        setUpSwipeToDismiss(binding, state)
        setUpScrollbars(binding)
        setUpOverscrollAndFling(binding, state)
        setUpProgrammaticScroll(binding)
        setUpTwoDirections(binding)
        setUpListView(binding, state)
        setUpGridAndExpandableList(binding, state)
        setUpFirstPagers(binding)
        setUpDecorations(binding)
        setUpTagWall(binding)
        setUpSnapping(binding)
        setUpConcatAdapter(binding, state)
        setUpGalleryAndStack(binding)
    }

    override fun onDestroyView() {
        binding?.let {
            saveShelves(it)
            saveCarousels(it, state)
        }
        binding = null
        super.onDestroyView()
    }
}

// SCR-02: rows that are added, removed and shuffled.

private class ChangeRowsAdapter(private val onRemove: (Int) -> Unit) : ListAdapter<Int, ChangeRowsAdapter.Holder>(Numbers) {

    class Holder(val binding: ViewsCatScrChangeRowBinding) : RecyclerView.ViewHolder(binding.root)

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder =
        Holder(ViewsCatScrChangeRowBinding.inflate(LayoutInflater.from(parent.context), parent, false))

    override fun onBindViewHolder(holder: Holder, position: Int) {
        val number = getItem(position)
        holder.binding.scr02ItemBlock.tone = number
        holder.binding.scr02ItemText.text = "Item $number"
        holder.binding.scr02ItemRemove.contentDescription = "Remove item $number"
        holder.binding.scr02ItemRemove.setOnClickListener { onRemove(number) }
    }

    /** A row is its number: that is what lets the list tell a moved row from a new one. */
    private object Numbers : DiffUtil.ItemCallback<Int>() {
        override fun areItemsTheSame(oldItem: Int, newItem: Int): Boolean = oldItem == newItem
        override fun areContentsTheSame(oldItem: Int, newItem: Int): Boolean = true
    }
}

private fun setUpItemChanges(binding: ViewsCatScrBinding, state: ScrollingState) {
    val list = binding.scr02List
    lateinit var adapter: ChangeRowsAdapter
    adapter = ChangeRowsAdapter(onRemove = { number ->
        state.changeItems -= number
        adapter.submitList(state.changeItems)
    })
    list.adapter = adapter
    // The animator a RecyclerView has from the start; named here because the row is about it.
    list.itemAnimator = DefaultItemAnimator()
    adapter.submitList(state.changeItems)

    binding.scr02Add.setOnClickListener {
        state.changeItems = listOf(state.nextChangeItem) + state.changeItems
        state.nextChangeItem += 1
        // A list keeps the row it was showing in place, so the new first row would come in out
        // of sight above it. Ask for the top instead.
        adapter.submitList(state.changeItems) { list.scrollToPosition(0) }
    }
    binding.scr02Shuffle.setOnClickListener {
        state.changeItems = state.changeItems.shuffled()
        adapter.submitList(state.changeItems)
    }
    binding.scr02Reset.setOnClickListener {
        state.changeItems = listOf(1, 2, 3, 4)
        state.nextChangeItem = 5
        adapter.submitList(state.changeItems)
    }
}

// SCR-03: shelves that scroll sideways, in a list that scrolls up and down.

private val Shelves = listOf("New in", "Dresses", "Shirts", "Shoes", "Bags", "Jewellery")

private class ShelvesAdapter(private val places: MutableMap<String, Parcelable?>) : RecyclerView.Adapter<ShelvesAdapter.Holder>() {

    class Holder(val binding: ViewsCatScrShelfBinding) : RecyclerView.ViewHolder(binding.root) {
        var shelf: String? = null
    }

    /** All shelves take their blocks from one pool, so a shelf that comes into view reuses them. */
    private val blocks = RecyclerView.RecycledViewPool()

    override fun getItemCount(): Int = Shelves.size

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder {
        val binding = ViewsCatScrShelfBinding.inflate(LayoutInflater.from(parent.context), parent, false)
        binding.scr03Row.setRecycledViewPool(blocks)
        return Holder(binding)
    }

    override fun onBindViewHolder(holder: Holder, position: Int) {
        val shelf = Shelves[position]
        holder.shelf = shelf
        holder.binding.scr03ShelfTitle.text = shelf
        val row = holder.binding.scr03Row
        row.adapter = BlocksAdapter(
            itemId = R.id.scr_03_block,
            count = 12,
            width = { 112 },
            height = { 72 },
            label = { "$shelf ${it + 1}" },
        )
        // A shelf's views are reused for another shelf, so each shelf's place is kept by its name.
        val manager = row.layoutManager as LinearLayoutManager
        val place = places[shelf]
        if (place != null) manager.onRestoreInstanceState(place) else manager.scrollToPositionWithOffset(0, 0)
    }

    override fun onViewRecycled(holder: Holder) = keepPlace(holder)

    fun keepPlace(holder: Holder) {
        val shelf = holder.shelf ?: return
        places[shelf] = holder.binding.scr03Row.layoutManager?.onSaveInstanceState()
    }
}

private fun setUpShelves(binding: ViewsCatScrBinding, state: ScrollingState) {
    binding.scr03List.adapter = ShelvesAdapter(state.shelfPlaces)
}

/** Keeps where the shelves on screen are scrolled to, before their views go away. */
private fun saveShelves(binding: ViewsCatScrBinding) {
    val list = binding.scr03List
    val adapter = list.adapter as? ShelvesAdapter ?: return
    for (index in 0 until list.childCount) {
        adapter.keepPlace(list.getChildViewHolder(list.getChildAt(index)) as ShelvesAdapter.Holder)
    }
}

// SCR-06: views that hold all their content and scroll it.

private fun setUpScrollViews(binding: ViewsCatScrBinding) {
    addBlocks(binding.scr06HorizontalRow, itemId = R.id.scr_06_block, count = 20, widthDp = 72, heightDp = 48)
    addLines(binding.scr06VerticalColumn, count = 30)
    addLines(binding.scr06NestedColumn, count = 30)
}

// SCR-14: a list that buttons scroll.

private fun setUpProgrammaticScroll(binding: ViewsCatScrBinding) {
    val list = binding.scr14List
    val manager = list.layoutManager as LinearLayoutManager
    list.adapter = LabelRowsAdapter(count = 1000) { "Item ${it + 1}" }

    binding.scr14Jump.setOnClickListener { manager.scrollToPositionWithOffset(499, 0) }
    binding.scr14By.setOnClickListener { list.smoothScrollBy(0, list.context.dp(300)) }
    binding.scr14Top.setOnClickListener { list.smoothScrollToPosition(0) }

    val showPosition = {
        val first = manager.findFirstVisibleItemPosition().coerceAtLeast(0)
        binding.scr14Position.text = "First visible: item ${first + 1}"
    }
    // Also called when the list is laid out, so the line is right after the list got its place back.
    list.addOnScrollListener(object : RecyclerView.OnScrollListener() {
        override fun onScrolled(recyclerView: RecyclerView, dx: Int, dy: Int) = showPosition()
    })
    showPosition()
}
