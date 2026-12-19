package io.rrmobile.demo.views.catalog.components

import android.view.LayoutInflater
import android.view.ViewGroup
import androidx.recyclerview.widget.RecyclerView
import com.google.android.material.chip.Chip
import com.google.android.material.chip.ChipGroup
import io.rrmobile.demo.databinding.ViewsCatalogDemoRowBinding

/**
 * Makes a ChipGroup a row of chips where one is chosen: the switch most demos use to change a
 * variant. It is the twin of ChoiceChips in the Compose catalog.
 *
 * Write the chips in the layout, each with `style="@style/Widget.Material3.Chip.Filter"` and an
 * ID that starts with the row's, such as `lay_03_start`. [onChoice] gets the position of the
 * chosen chip, and is called once at the start with [selected].
 */
fun ChipGroup.choices(selected: Int = 0, onChoice: (Int) -> Unit) {
    isSingleSelection = true
    isSelectionRequired = true
    val chips = (0 until childCount).map { getChildAt(it) as Chip }
    chips.forEach { it.isCheckable = true }
    check(chips[selected].id)
    setOnCheckedStateChangeListener { _, ids ->
        val index = chips.indexOfFirst { it.id == ids.firstOrNull() }
        if (index >= 0) onChoice(index)
    }
    onChoice(selected)
}

/**
 * A plain list of numbered rows ("Row 1", "Row 2", ...), for demos where the list only has to be
 * there and scroll. It is the twin of DemoList in the Compose catalog.
 */
class DemoRowsAdapter(private val count: Int = 30) : RecyclerView.Adapter<DemoRowsAdapter.Holder>() {

    class Holder(val binding: ViewsCatalogDemoRowBinding) : RecyclerView.ViewHolder(binding.root)

    override fun getItemCount(): Int = count

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder =
        Holder(ViewsCatalogDemoRowBinding.inflate(LayoutInflater.from(parent.context), parent, false))

    override fun onBindViewHolder(holder: Holder, position: Int) {
        holder.binding.demoRowBlock.tone = position
        holder.binding.demoRowText.text = "Row ${position + 1}"
    }
}
