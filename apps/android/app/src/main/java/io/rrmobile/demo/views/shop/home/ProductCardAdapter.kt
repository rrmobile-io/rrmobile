package io.rrmobile.demo.views.shop.home

import android.view.LayoutInflater
import android.view.ViewGroup
import androidx.recyclerview.widget.DiffUtil
import androidx.recyclerview.widget.ListAdapter
import androidx.recyclerview.widget.RecyclerView
import com.google.android.material.button.MaterialButton
import io.rrmobile.demo.databinding.ViewsShopProductCardBinding
import io.rrmobile.demo.shop.data.Product
import io.rrmobile.demo.views.shop.ShopStore
import io.rrmobile.demo.views.shop.components.ShopViews

/**
 * Products as cards (`@layout/views_shop_product_card`), for a grid or a horizontal row.
 * [cardWidth], in pixels, is for a row: a card of a grid is as wide as its cell.
 */
class ProductCardAdapter(
    private val store: ShopStore,
    private val cardWidth: Int? = null,
    private val onOpen: (Product) -> Unit,
) : ListAdapter<Product, ProductCardAdapter.Holder>(ProductDiff) {

    class Holder(val binding: ViewsShopProductCardBinding) : RecyclerView.ViewHolder(binding.root)

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder {
        val binding = ViewsShopProductCardBinding.inflate(LayoutInflater.from(parent.context), parent, false)
        if (cardWidth != null) binding.root.layoutParams.width = cardWidth
        return Holder(binding)
    }

    override fun onBindViewHolder(holder: Holder, position: Int) {
        val product = getItem(position)
        ShopViews.bindProductCard(holder.binding, product, store) { onOpen(product) }
    }

    override fun onBindViewHolder(holder: Holder, position: Int, payloads: List<Any>) {
        if (FAVORITE in payloads) {
            // Only the heart changed: the photo is not loaded again.
            ShopViews.bindFavorite(holder.binding.shopProductFavorite as MaterialButton, getItem(position).number, store)
        } else {
            super.onBindViewHolder(holder, position, payloads)
        }
    }

    /** The wishlist changed, here or on another screen: every heart shows the store again. */
    fun favoritesChanged() = notifyItemRangeChanged(0, itemCount, FAVORITE)

    private companion object {
        const val FAVORITE = "favorite"
    }
}

/** Two products are the same row when they have the same number. */
object ProductDiff : DiffUtil.ItemCallback<Product>() {
    override fun areItemsTheSame(oldItem: Product, newItem: Product) = oldItem.number == newItem.number
    override fun areContentsTheSame(oldItem: Product, newItem: Product) = oldItem == newItem
}
