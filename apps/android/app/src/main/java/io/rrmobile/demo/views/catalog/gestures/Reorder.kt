package io.rrmobile.demo.views.catalog.gestures

import android.view.LayoutInflater
import android.view.MotionEvent
import android.view.ViewGroup
import androidx.recyclerview.widget.ItemTouchHelper
import androidx.recyclerview.widget.RecyclerView
import io.rrmobile.demo.databinding.ViewsCatGesV02RowBinding
import io.rrmobile.demo.databinding.ViewsCatGesV02TileBinding
import io.rrmobile.demo.views.ui.dp

/**
 * GES-V02: the items of a list or a grid that the user puts in another order with an
 * ItemTouchHelper. [items] is the order, changed in place, so the section keeps it.
 *
 * A row of the list is dragged by its handle; a tile of the grid after a long press. The item
 * under the finger is raised and colored while it moves.
 */
internal class ReorderAdapter(
    private val items: MutableList<String>,
    private val grid: Boolean,
    private val onStartDrag: (RecyclerView.ViewHolder) -> Unit,
) : RecyclerView.Adapter<RecyclerView.ViewHolder>() {

    class RowHolder(val binding: ViewsCatGesV02RowBinding) : RecyclerView.ViewHolder(binding.root)

    class TileHolder(val binding: ViewsCatGesV02TileBinding) : RecyclerView.ViewHolder(binding.root)

    override fun getItemCount(): Int = items.size

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): RecyclerView.ViewHolder {
        val inflater = LayoutInflater.from(parent.context)
        if (grid) return TileHolder(ViewsCatGesV02TileBinding.inflate(inflater, parent, false))
        val holder = RowHolder(ViewsCatGesV02RowBinding.inflate(inflater, parent, false))
        holder.binding.gesV02Handle.setOnTouchListener { _, event ->
            if (event.actionMasked == MotionEvent.ACTION_DOWN) onStartDrag(holder)
            false
        }
        return holder
    }

    override fun onBindViewHolder(holder: RecyclerView.ViewHolder, position: Int) {
        val item = items[position]
        when (holder) {
            is RowHolder -> {
                holder.binding.gesV02RowText.text = item
                holder.binding.gesV02Handle.contentDescription = "Drag $item"
            }
            is TileHolder -> {
                holder.binding.gesV02Tile.text = item
                holder.binding.gesV02Tile.tone = item.first().code
            }
        }
    }

    fun move(from: Int, to: Int) {
        items.add(to, items.removeAt(from))
        notifyItemMoved(from, to)
    }
}

/**
 * Attaches an ItemTouchHelper to [list] that reorders [adapter]: by the handles of a list, or
 * by a long press in a grid. [onDropped] is called when an item is let go.
 */
internal fun reorder(list: RecyclerView, adapter: ReorderAdapter, grid: Boolean, onDropped: () -> Unit): ItemTouchHelper {
    val raise = list.context.dp(8f)
    val directions = if (grid) {
        ItemTouchHelper.UP or ItemTouchHelper.DOWN or ItemTouchHelper.START or ItemTouchHelper.END
    } else {
        ItemTouchHelper.UP or ItemTouchHelper.DOWN
    }
    val helper = ItemTouchHelper(
        object : ItemTouchHelper.SimpleCallback(directions, 0) {
            override fun isLongPressDragEnabled(): Boolean = grid

            override fun onMove(
                recyclerView: RecyclerView,
                viewHolder: RecyclerView.ViewHolder,
                target: RecyclerView.ViewHolder,
            ): Boolean {
                adapter.move(viewHolder.bindingAdapterPosition, target.bindingAdapterPosition)
                return true
            }

            override fun onSwiped(viewHolder: RecyclerView.ViewHolder, direction: Int) = Unit

            override fun onSelectedChanged(viewHolder: RecyclerView.ViewHolder?, actionState: Int) {
                super.onSelectedChanged(viewHolder, actionState)
                if (actionState == ItemTouchHelper.ACTION_STATE_DRAG && viewHolder != null) {
                    viewHolder.itemView.isActivated = true
                    viewHolder.itemView.translationZ = raise
                }
            }

            override fun clearView(recyclerView: RecyclerView, viewHolder: RecyclerView.ViewHolder) {
                super.clearView(recyclerView, viewHolder)
                viewHolder.itemView.isActivated = false
                viewHolder.itemView.translationZ = 0f
                onDropped()
            }
        },
    )
    helper.attachToRecyclerView(list)
    return helper
}
