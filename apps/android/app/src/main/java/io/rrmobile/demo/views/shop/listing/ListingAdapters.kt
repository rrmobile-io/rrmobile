package io.rrmobile.demo.views.shop.listing

import android.view.LayoutInflater
import android.view.ViewGroup
import androidx.recyclerview.widget.ListAdapter
import androidx.recyclerview.widget.RecyclerView
import com.google.android.material.button.MaterialButton
import io.rrmobile.demo.databinding.ViewsShopListingLoadingBinding
import io.rrmobile.demo.databinding.ViewsShopListingRowBinding
import io.rrmobile.demo.shop.data.Product
import io.rrmobile.demo.views.shop.ShopStore
import io.rrmobile.demo.views.shop.components.ShopViews
import io.rrmobile.demo.views.shop.home.ProductDiff
import io.rrmobile.demo.views.ui.loadImage

/** Products as list rows (`@layout/views_shop_listing_row`), for the list layout. */
internal class ProductRowAdapter(
    private val store: ShopStore,
    private val onOpen: (Product) -> Unit,
) : ListAdapter<Product, ProductRowAdapter.Holder>(ProductDiff) {

    class Holder(val binding: ViewsShopListingRowBinding) : RecyclerView.ViewHolder(binding.root)

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder =
        Holder(ViewsShopListingRowBinding.inflate(LayoutInflater.from(parent.context), parent, false))

    override fun onBindViewHolder(holder: Holder, position: Int) {
        val product = getItem(position)
        val binding = holder.binding
        binding.shp05RowPhoto.contentDescription = product.name
        binding.shp05RowPhoto.loadImage(product.photos.first())
        binding.shp05RowBrand.text = product.brand
        binding.shp05RowName.text = product.name
        ShopViews.bindPrice(binding.shp05RowPrice, product)
        ShopViews.bindRating(binding.shp05RowRating, product.rating, product.reviewCount)
        ShopViews.bindFavorite(binding.shp05Favorite as MaterialButton, product.number, store)
        binding.root.setOnClickListener { onOpen(product) }
    }

    override fun onBindViewHolder(holder: Holder, position: Int, payloads: List<Any>) {
        if (FAVORITE in payloads) {
            // Only the heart changed: the photo is not loaded again.
            ShopViews.bindFavorite(holder.binding.shp05Favorite as MaterialButton, getItem(position).number, store)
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

/**
 * PRG-02: the spinner at the end of the products. While it is on the screen and [visible],
 * [onLoad] is called after a short pause, and again after each further pause.
 */
internal class LoadingMoreAdapter(private val onLoad: () -> Unit) : RecyclerView.Adapter<LoadingMoreAdapter.Holder>() {

    /** True while there are products that are not shown yet. */
    var visible = false
        set(value) {
            if (field == value) return
            field = value
            if (value) notifyItemInserted(0) else notifyItemRemoved(0)
        }

    inner class Holder(binding: ViewsShopListingLoadingBinding) : RecyclerView.ViewHolder(binding.root) {
        val load = object : Runnable {
            override fun run() {
                if (!visible) return
                onLoad()
                itemView.postDelayed(this, PAUSE_MS)
            }
        }
    }

    override fun getItemCount(): Int = if (visible) 1 else 0

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder =
        Holder(ViewsShopListingLoadingBinding.inflate(LayoutInflater.from(parent.context), parent, false))

    override fun onBindViewHolder(holder: Holder, position: Int) = Unit

    override fun onViewAttachedToWindow(holder: Holder) {
        holder.itemView.postDelayed(holder.load, PAUSE_MS)
    }

    override fun onViewDetachedFromWindow(holder: Holder) {
        holder.itemView.removeCallbacks(holder.load)
    }

    private companion object {
        const val PAUSE_MS = 900L
    }
}
