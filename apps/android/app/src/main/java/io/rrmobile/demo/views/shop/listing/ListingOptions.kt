package io.rrmobile.demo.views.shop.listing

import androidx.annotation.IdRes
import io.rrmobile.demo.R
import io.rrmobile.demo.shop.data.Product

/** The ways to sort the listing. [id] is the view ID of the option's row in the sort menu. */
internal enum class Sort(val label: String, @IdRes val id: Int) {
    Recommended("Recommended", R.id.shp_05_sort_recommended),
    Newest("Newest", R.id.shp_05_sort_newest),
    PriceLow("Price: low to high", R.id.shp_05_sort_pricelow),
    PriceHigh("Price: high to low", R.id.shp_05_sort_pricehigh),
    Rating("Top rated", R.id.shp_05_sort_rating);

    fun apply(products: List<Product>): List<Product> = when (this) {
        Recommended -> products
        Newest -> products.sortedByDescending { it.isNew }
        PriceLow -> products.sortedBy { it.price }
        PriceHigh -> products.sortedByDescending { it.price }
        Rating -> products.sortedByDescending { it.rating }
    }
}

/** What the filter chips narrow the listing to. */
internal enum class Filter {
    Sale,
    New,
    Under100;

    fun allows(product: Product): Boolean = when (this) {
        Sale -> product.onSale
        New -> product.isNew
        Under100 -> product.price < 100_00
    }
}
