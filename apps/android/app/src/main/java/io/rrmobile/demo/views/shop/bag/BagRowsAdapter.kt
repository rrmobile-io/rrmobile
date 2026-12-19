package io.rrmobile.demo.views.shop.bag

import android.content.res.ColorStateList
import android.graphics.Canvas
import android.view.Gravity
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.core.view.isInvisible
import androidx.core.widget.ImageViewCompat
import androidx.recyclerview.widget.DiffUtil
import androidx.recyclerview.widget.ItemTouchHelper
import androidx.recyclerview.widget.ListAdapter
import androidx.recyclerview.widget.RecyclerView
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsShopBagRowBinding
import io.rrmobile.demo.shop.BagLine
import io.rrmobile.demo.shop.data.DemoImages
import io.rrmobile.demo.shop.data.formatPrice
import io.rrmobile.demo.views.ui.loadImage
import io.rrmobile.demo.views.ui.themeColor
import androidx.appcompat.R as AppCompatR
import com.google.android.material.R as MaterialR

/** The rows of the bag. A row that changes keeps its view, so the number of its stepper slides. */
internal class BagRowsAdapter(
    private val onOpen: (BagLine) -> Unit,
    private val onQuantityChange: (BagLine, Int) -> Unit,
    private val onRemove: (BagLine) -> Unit,
) : ListAdapter<BagLine, BagRowsAdapter.Holder>(Lines) {

    class Holder(val binding: ViewsShopBagRowBinding) : RecyclerView.ViewHolder(binding.root) {
        var line: BagLine? = null
    }

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder {
        val holder = Holder(ViewsShopBagRowBinding.inflate(LayoutInflater.from(parent.context), parent, false))
        val binding = holder.binding
        binding.shp08RowPhotoBox.setOnClickListener { holder.line?.let(onOpen) }
        binding.shp08RowRemove.setOnClickListener { holder.line?.let(onRemove) }
        binding.shp08RowQuantity.onChange = { quantity -> holder.line?.let { onQuantityChange(it, quantity) } }
        return holder
    }

    override fun onBindViewHolder(holder: Holder, position: Int) {
        val line = getItem(position)
        val product = line.product
        val binding = holder.binding
        holder.line = line
        // A row that was swiped away comes back in place when its view is used again.
        binding.shp08RowFront.translationX = 0f
        binding.shp08RowBehind.isInvisible = true
        binding.shp08RowPhoto.contentDescription = product.name
        binding.shp08RowPhoto.loadImage(DemoImages.product(product.number))
        binding.shp08RowBrand.text = product.brand
        binding.shp08RowName.text = product.name
        binding.shp08RowOptions.text = "${line.color} · ${line.size}"
        binding.shp08RowRemove.contentDescription = "Remove ${product.name}"
        showAmounts(holder, line)
    }

    override fun onBindViewHolder(holder: Holder, position: Int, payloads: List<Any>) {
        if (payloads.isEmpty()) {
            onBindViewHolder(holder, position)
        } else {
            // Only the quantity of a row changes while it is in the bag.
            val line = getItem(position)
            holder.line = line
            showAmounts(holder, line)
        }
    }

    private fun showAmounts(holder: Holder, line: BagLine) {
        holder.binding.shp08RowQuantity.quantity = line.quantity
        holder.binding.shp08RowTotal.text = formatPrice(line.total)
    }

    private object Lines : DiffUtil.ItemCallback<BagLine>() {
        override fun areItemsTheSame(oldItem: BagLine, newItem: BagLine) = oldItem.id == newItem.id
        override fun areContentsTheSame(oldItem: BagLine, newItem: BagLine) = oldItem == newItem

        // A payload makes RecyclerView change the row's own view rather than fade to another one.
        override fun getChangePayload(oldItem: BagLine, newItem: BagLine): Any = Unit
    }
}

/**
 * SCR-11: a row of the bag swipes away in both directions, to the end to save it for later and
 * to the start to remove it. Only the front of the row moves. The part behind it shows a color,
 * an icon and a word that tell which way does what.
 */
internal class BagSwipe(
    private val onSaveForLater: (BagLine) -> Unit,
    private val onRemove: (BagLine) -> Unit,
) : ItemTouchHelper.SimpleCallback(0, ItemTouchHelper.START or ItemTouchHelper.END) {

    // The promo code and the totals are in the same list and stay where they are.
    override fun getSwipeDirs(recyclerView: RecyclerView, viewHolder: RecyclerView.ViewHolder): Int =
        if (viewHolder is BagRowsAdapter.Holder) super.getSwipeDirs(recyclerView, viewHolder) else 0

    override fun onMove(
        recyclerView: RecyclerView,
        viewHolder: RecyclerView.ViewHolder,
        target: RecyclerView.ViewHolder,
    ): Boolean = false

    // A row goes only after 40% of its width, so a small drag does not remove it.
    override fun getSwipeThreshold(viewHolder: RecyclerView.ViewHolder): Float = 0.4f

    override fun onSwiped(viewHolder: RecyclerView.ViewHolder, direction: Int) {
        val line = (viewHolder as BagRowsAdapter.Holder).line ?: return
        if (direction == ItemTouchHelper.END) onSaveForLater(line) else onRemove(line)
    }

    override fun onChildDraw(
        canvas: Canvas,
        recyclerView: RecyclerView,
        viewHolder: RecyclerView.ViewHolder,
        dX: Float,
        dY: Float,
        actionState: Int,
        isCurrentlyActive: Boolean,
    ) {
        val binding = (viewHolder as BagRowsAdapter.Holder).binding
        binding.shp08RowBehind.isInvisible = dX == 0f
        if (dX != 0f) {
            val leftToRight = recyclerView.layoutDirection == View.LAYOUT_DIRECTION_LTR
            showBehind(binding, save = (dX > 0) == leftToRight)
        }
        getDefaultUIUtil().onDraw(canvas, recyclerView, binding.shp08RowFront, dX, dY, actionState, isCurrentlyActive)
    }

    override fun clearView(recyclerView: RecyclerView, viewHolder: RecyclerView.ViewHolder) {
        val binding = (viewHolder as BagRowsAdapter.Holder).binding
        getDefaultUIUtil().clearView(binding.shp08RowFront)
        binding.shp08RowBehind.isInvisible = true
    }

    private fun showBehind(binding: ViewsShopBagRowBinding, save: Boolean) {
        val context = binding.root.context
        val content = context.themeColor(if (save) MaterialR.attr.colorOnTertiaryContainer else MaterialR.attr.colorOnError)
        val behind = binding.shp08RowBehind
        behind.setBackgroundColor(context.themeColor(if (save) MaterialR.attr.colorTertiaryContainer else AppCompatR.attr.colorError))
        // The front moves away from the side the swipe started on, so that side is the one in view.
        behind.gravity = Gravity.CENTER_VERTICAL or (if (save) Gravity.START else Gravity.END)
        binding.shp08RowBehindIcon.setImageResource(if (save) R.drawable.ic_favorite else R.drawable.ic_delete)
        ImageViewCompat.setImageTintList(binding.shp08RowBehindIcon, ColorStateList.valueOf(content))
        binding.shp08RowBehindLabel.text = if (save) "Save for later" else "Remove"
        binding.shp08RowBehindLabel.setTextColor(content)
    }
}
