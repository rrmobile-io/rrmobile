package io.rrmobile.demo.views.shop.search

import android.graphics.Color
import android.os.Bundle
import androidx.annotation.ColorRes
import androidx.annotation.IdRes
import androidx.compose.ui.graphics.toArgb
import io.rrmobile.demo.R
import io.rrmobile.demo.shop.data.Product
import io.rrmobile.demo.shop.data.ProductColor
import io.rrmobile.demo.shop.data.ShopData

/** The price range the filter's slider covers, in whole dollars. */
internal const val PRICE_FLOOR = 0f
internal const val PRICE_CEILING = 300f

/**
 * Colour groups the filter offers. Each product colour falls into one, worked out from its
 * swatch. [viewId] is the ID of the group's swatch in the filter sheet.
 */
internal enum class ColorGroup(val label: String, @ColorRes val swatch: Int, @IdRes val viewId: Int) {
    Black("Black", R.color.views_shop_search_swatch_black, R.id.shp_06_color_black),
    White("White", R.color.views_shop_search_swatch_white, R.id.shp_06_color_white),
    Neutral("Neutral", R.color.views_shop_search_swatch_neutral, R.id.shp_06_color_neutral),
    Red("Red", R.color.views_shop_search_swatch_red, R.id.shp_06_color_red),
    Pink("Pink", R.color.views_shop_search_swatch_pink, R.id.shp_06_color_pink),
    Yellow("Yellow", R.color.views_shop_search_swatch_yellow, R.id.shp_06_color_yellow),
    Green("Green", R.color.views_shop_search_swatch_green, R.id.shp_06_color_green),
    Blue("Blue", R.color.views_shop_search_swatch_blue, R.id.shp_06_color_blue),
    ;

    /** True when the swatch is light, so the check on it has to be dark. */
    val isLight: Boolean get() = this == White || this == Neutral || this == Yellow || this == Pink
}

internal fun ProductColor.group(): ColorGroup {
    val hsv = FloatArray(3)
    Color.colorToHSV(swatch.toArgb(), hsv)
    val (hue, saturation, value) = Triple(hsv[0], hsv[1], hsv[2])
    return when {
        value < 0.25f -> ColorGroup.Black
        saturation < 0.12f && value > 0.85f -> ColorGroup.White
        saturation < 0.30f -> ColorGroup.Neutral
        hue < 15f || hue >= 345f -> ColorGroup.Red
        hue >= 290f -> ColorGroup.Pink
        hue < 70f -> ColorGroup.Yellow
        hue < 170f -> ColorGroup.Green
        else -> ColorGroup.Blue
    }
}

/** What the filter sheet sets. It travels and is saved as a bundle of plain values. */
internal data class SearchFilters(
    val minPrice: Float = PRICE_FLOOR,
    val maxPrice: Float = PRICE_CEILING,
    val sizes: Set<String> = emptySet(),
    val colors: Set<ColorGroup> = emptySet(),
    val onSaleOnly: Boolean = false,
    val newOnly: Boolean = false,
) {
    val hasPriceRange: Boolean get() = minPrice > PRICE_FLOOR || maxPrice < PRICE_CEILING

    val activeCount: Int
        get() = listOf(hasPriceRange, sizes.isNotEmpty(), colors.isNotEmpty(), onSaleOnly, newOnly).count { it }

    fun matches(product: Product): Boolean =
        product.price / 100f in minPrice..maxPrice &&
            (sizes.isEmpty() || product.sizes.any { it in sizes }) &&
            (colors.isEmpty() || product.colors.any { it.group() in colors }) &&
            (!onSaleOnly || product.onSale) &&
            (!newOnly || product.isNew)

    fun toBundle(): Bundle = Bundle().apply {
        putFloat(MIN_PRICE, minPrice)
        putFloat(MAX_PRICE, maxPrice)
        putStringArrayList(SIZES, ArrayList(sizes))
        putStringArrayList(COLORS, ArrayList(colors.map(ColorGroup::name)))
        putBoolean(ON_SALE, onSaleOnly)
        putBoolean(NEW, newOnly)
    }

    companion object {
        private const val MIN_PRICE = "minPrice"
        private const val MAX_PRICE = "maxPrice"
        private const val SIZES = "sizes"
        private const val COLORS = "colors"
        private const val ON_SALE = "onSale"
        private const val NEW = "new"

        fun fromBundle(bundle: Bundle?): SearchFilters {
            if (bundle == null) return SearchFilters()
            return SearchFilters(
                minPrice = bundle.getFloat(MIN_PRICE, PRICE_FLOOR),
                maxPrice = bundle.getFloat(MAX_PRICE, PRICE_CEILING),
                sizes = bundle.getStringArrayList(SIZES).orEmpty().toSet(),
                colors = bundle.getStringArrayList(COLORS).orEmpty().map(ColorGroup::valueOf).toSet(),
                onSaleOnly = bundle.getBoolean(ON_SALE),
                newOnly = bundle.getBoolean(NEW),
            )
        }
    }
}

/**
 * One thing that narrows the results and shows above them as a chip: the search itself, or one
 * choice of the filter sheet.
 */
internal sealed interface ActiveFilter {
    val label: String

    data class Query(val text: String) : ActiveFilter {
        override val label: String get() = "“$text”"
    }

    data class Price(val min: Int, val max: Int) : ActiveFilter {
        override val label: String get() = priceRange(min, max)
    }

    data class Size(val size: String) : ActiveFilter {
        override val label: String get() = "Size $size"
    }

    data class Colour(val group: ColorGroup) : ActiveFilter {
        override val label: String get() = group.label
    }

    data object OnSale : ActiveFilter {
        override val label: String get() = "On sale"
    }

    data object NewIn : ActiveFilter {
        override val label: String get() = "New in"
    }
}

/** The search and the filters that are on, in the order their chips show. */
internal fun activeFilters(query: String, filters: SearchFilters): List<ActiveFilter> = buildList {
    if (query.isNotBlank()) add(ActiveFilter.Query(query))
    if (filters.hasPriceRange) add(ActiveFilter.Price(filters.minPrice.toInt(), filters.maxPrice.toInt()))
    filters.sizes.forEach { add(ActiveFilter.Size(it)) }
    filters.colors.forEach { add(ActiveFilter.Colour(it)) }
    if (filters.onSaleOnly) add(ActiveFilter.OnSale)
    if (filters.newOnly) add(ActiveFilter.NewIn)
}

/** These filters with one choice taken away. Taking away the search leaves them as they are. */
internal fun SearchFilters.without(filter: ActiveFilter): SearchFilters = when (filter) {
    is ActiveFilter.Query -> this
    is ActiveFilter.Price -> copy(minPrice = PRICE_FLOOR, maxPrice = PRICE_CEILING)
    is ActiveFilter.Size -> copy(sizes = sizes - filter.size)
    is ActiveFilter.Colour -> copy(colors = colors - filter.group)
    ActiveFilter.OnSale -> copy(onSaleOnly = false)
    ActiveFilter.NewIn -> copy(newOnly = false)
}

/** A price range in whole dollars, such as "$40 to $120". */
internal fun priceRange(min: Int, max: Int): String = "$$min to $$max"

internal fun resultCount(count: Int): String = if (count == 1) "1 result" else "$count results"

/** Every word of the query must appear in the product's name, brand, category, colours or description. */
internal fun Product.matches(query: String): Boolean {
    if (query.isBlank()) return true
    val text = listOf(name, brand, ShopData.category(categoryId).name, description, colors.joinToString { it.name })
        .joinToString(" ")
        .lowercase()
    return query.lowercase().split(' ').filter { it.isNotBlank() }.all { word -> text.contains(word.trimEnd('s')) }
}

/** The products a search with these filters finds. */
internal fun searchResults(query: String, filters: SearchFilters): List<Product> =
    ShopData.products.filter { it.matches(query) && filters.matches(it) }

/** Up to eight suggestions for what has been typed: categories first, then brands, then products. */
internal fun suggestionsFor(typed: String): List<String> {
    val needle = typed.trim().lowercase()
    if (needle.isEmpty()) return emptyList()
    val candidates = ShopData.categories.map { it.name } +
        ShopData.products.map { it.brand }.distinct() +
        ShopData.products.map { it.name }
    return candidates.filter { it.lowercase().contains(needle) }.distinct().take(8)
}
