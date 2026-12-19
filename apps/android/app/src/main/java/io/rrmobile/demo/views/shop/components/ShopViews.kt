package io.rrmobile.demo.views.shop.components

import android.content.res.ColorStateList
import android.graphics.Paint
import android.view.View
import android.widget.TextView
import androidx.appcompat.content.res.AppCompatResources
import androidx.core.widget.TextViewCompat
import com.google.android.material.button.MaterialButton
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsShopPriceBinding
import io.rrmobile.demo.databinding.ViewsShopProductCardBinding
import io.rrmobile.demo.shop.data.Product
import io.rrmobile.demo.shop.data.formatPrice
import io.rrmobile.demo.views.shop.ShopStore
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.loadImage
import io.rrmobile.demo.views.ui.themeColor
import java.util.Locale
import com.google.android.material.R as MaterialR

/** The pieces several shop screens share: the twin of the Compose shop's ShopComponents. */
object ShopViews {

    /**
     * Fills `@layout/views_shop_price`: the price, and the old price struck through when the
     * product is on sale. [large] is for the product page.
     */
    fun bindPrice(binding: ViewsShopPriceBinding, product: Product, large: Boolean = false) {
        val context = binding.root.context
        val price = binding.shopPrice
        if (large) {
            TextViewCompat.setTextAppearance(price, context.themeResource(MaterialR.attr.textAppearanceHeadlineSmall))
        }
        price.text = formatPrice(product.price)
        price.setTextColor(
            context.themeColor(if (product.onSale) MaterialR.attr.colorTertiary else MaterialR.attr.colorOnSurface),
        )
        val old = binding.shopPriceOld
        val oldPrice = product.oldPrice
        old.visibility = if (oldPrice == null) View.GONE else View.VISIBLE
        if (oldPrice != null) {
            old.text = formatPrice(oldPrice)
            old.paintFlags = old.paintFlags or Paint.STRIKE_THRU_TEXT_FLAG
        }
    }

    /** A star and the average rating, such as "4.6 (128)". */
    fun bindRating(view: TextView, rating: Float, count: Int) {
        val context = view.context
        val star = AppCompatResources.getDrawable(context, R.drawable.ic_star)?.mutate()
        star?.setTint(context.themeColor(MaterialR.attr.colorTertiary))
        star?.setBounds(0, 0, context.dp(14), context.dp(14))
        view.setCompoundDrawablesRelative(star, null, null, null)
        view.text = String.format(Locale.US, "%.1f", rating) + " ($count)"
    }

    /**
     * The wishlist heart (BTN-03): an icon button that is checked when the product is saved.
     * A press changes the store. Call it again to show a change made elsewhere.
     */
    fun bindFavorite(button: MaterialButton, productNumber: Int, store: ShopStore) {
        showFavorite(button, store.isFavorite(productNumber))
        button.setOnClickListener {
            store.toggleFavorite(productNumber)
            showFavorite(button, store.isFavorite(productNumber))
        }
    }

    private fun showFavorite(button: MaterialButton, checked: Boolean) {
        val context = button.context
        button.setIconResource(if (checked) R.drawable.ic_favorite else R.drawable.ic_favorite_border)
        button.iconTint = ColorStateList.valueOf(
            context.themeColor(if (checked) MaterialR.attr.colorTertiary else MaterialR.attr.colorOnSurfaceVariant),
        )
        button.contentDescription = if (checked) "Remove from wishlist" else "Add to wishlist"
    }

    /** Fills `@layout/views_shop_product_card` with [product]. */
    fun bindProductCard(
        binding: ViewsShopProductCardBinding,
        product: Product,
        store: ShopStore,
        onClick: () -> Unit,
    ) {
        binding.shopProductPhoto.contentDescription = product.name
        binding.shopProductPhoto.loadImage(product.photos.first())
        binding.shopProductNew.visibility = if (product.isNew) View.VISIBLE else View.GONE
        binding.shopProductSale.visibility = if (product.onSale) View.VISIBLE else View.GONE
        bindFavorite(binding.shopProductFavorite as MaterialButton, product.number, store)
        binding.shopProductBrand.text = product.brand
        bindRating(binding.shopProductRating, product.rating, product.reviewCount)
        binding.shopProductName.text = product.name
        bindPrice(binding.shopProductPrice, product)
        binding.root.setOnClickListener { onClick() }
    }

    private fun android.content.Context.themeResource(attr: Int): Int {
        val value = android.util.TypedValue()
        theme.resolveAttribute(attr, value, true)
        return value.resourceId
    }
}
