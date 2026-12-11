package com.example.rrmobile.compose.shop.listing

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.GridItemSpan
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.FilterChip
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SegmentedButton
import androidx.compose.material3.SegmentedButtonDefaults
import androidx.compose.material3.SingleChoiceSegmentedButtonRow
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.rrmobile.compose.R
import com.example.rrmobile.compose.shop.components.FavoriteToggle
import com.example.rrmobile.compose.shop.components.PriceText
import com.example.rrmobile.compose.shop.components.ProductCard
import com.example.rrmobile.compose.shop.components.RatingText
import com.example.rrmobile.compose.shop.components.ShopImage
import com.example.rrmobile.compose.shop.data.Product
import com.example.rrmobile.compose.shop.data.ShopData
import com.example.rrmobile.compose.shop.home.BagIcon
import com.example.rrmobile.compose.shop.LocalShopState
import com.example.rrmobile.compose.shop.sharedPhotoModifier
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/** How many products appear at first, and how many more each time the end is reached. */
private const val PAGE = 8
private const val FROM = "listing"

private enum class Sort(val label: String) {
    Recommended("Recommended"),
    Newest("Newest"),
    PriceLow("Price: low to high"),
    PriceHigh("Price: high to low"),
    Rating("Top rated"),
}

private enum class Filter(val label: String) {
    Sale("On sale"),
    New("New in"),
    Under100("Under \$100"),
}

/**
 * SHP-05: product listing.
 *
 * Filter chips, a sort menu (OVL-04), a grid and list toggle (BTN-10), pull to refresh (SCR-10),
 * a grid (SCR-04) or a list (SCR-01) of products with wishlist toggles (BTN-03), and more
 * products loading when the end is reached (PRG-02).
 */
@Composable
fun ProductListingScreen(
    categoryId: String?,
    onBack: () -> Unit,
    onOpenProduct: (Int, String) -> Unit,
    onOpenSettings: () -> Unit,
) {
    val shopState = LocalShopState.current
    var sort by rememberSaveable { mutableStateOf(Sort.Recommended) }
    var filters by rememberSaveable { mutableStateOf(setOf<Filter>()) }
    var gridMode by rememberSaveable { mutableStateOf(true) }
    var shown by rememberSaveable { mutableIntStateOf(PAGE) }
    var refreshing by rememberSaveable { mutableStateOf(false) }
    val scope = rememberCoroutineScope()

    val all = ShopData.products
        .filter { categoryId == null || it.categoryId == categoryId }
        .filter { product ->
            filters.all { filter ->
                when (filter) {
                    Filter.Sale -> product.onSale
                    Filter.New -> product.isNew
                    Filter.Under100 -> product.price < 100_00
                }
            }
        }
        .let { list ->
            when (sort) {
                Sort.Recommended -> list
                Sort.Newest -> list.sortedByDescending { it.isNew }
                Sort.PriceLow -> list.sortedBy { it.price }
                Sort.PriceHigh -> list.sortedByDescending { it.price }
                Sort.Rating -> list.sortedByDescending { it.rating }
            }
        }
    val visible = all.take(shown)
    val hasMore = shown < all.size
    val loadMore: () -> Unit = { shown += PAGE }
    val openProduct: (Product) -> Unit = { onOpenProduct(it.number, FROM) }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text(text = categoryId?.let { ShopData.category(it).name } ?: "All products") },
                navigationIcon = {
                    IconButton(onClick = onBack) {
                        Icon(painter = painterResource(R.drawable.ic_arrow_back), contentDescription = "Back")
                    }
                },
                actions = {
                    IconButton(onClick = {}) { BagIcon(count = shopState.bagCount) }
                    IconButton(onClick = onOpenSettings) {
                        Icon(painter = painterResource(R.drawable.ic_tune), contentDescription = "Settings and SDK panel")
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(
                    containerColor = MaterialTheme.colorScheme.background,
                    scrolledContainerColor = MaterialTheme.colorScheme.background,
                ),
            )
        },
        containerColor = MaterialTheme.colorScheme.background,
    ) { padding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(top = padding.calculateTopPadding())
                .testTag("SHP-05"),
        ) {
            FilterRow(
                filters = filters,
                onToggle = { filter ->
                    filters = if (filter in filters) filters - filter else filters + filter
                    shown = PAGE
                },
            )
            Toolbar(
                count = all.size,
                sort = sort,
                onSort = {
                    sort = it
                    shown = PAGE
                },
                onReset = {
                    filters = emptySet()
                    sort = Sort.Recommended
                    shown = PAGE
                },
                gridMode = gridMode,
                onGridMode = { gridMode = it },
            )

            PullToRefreshBox(
                isRefreshing = refreshing,
                onRefresh = {
                    refreshing = true
                    scope.launch {
                        delay(1200)
                        shown = PAGE
                        refreshing = false
                    }
                },
                modifier = Modifier
                    .fillMaxSize()
                    .testTag("SHP-05-refresh"),
            ) {
                val contentPadding = PaddingValues(
                    start = 16.dp,
                    end = 16.dp,
                    top = 4.dp,
                    bottom = padding.calculateBottomPadding() + 16.dp,
                )
                when {
                    all.isEmpty() -> EmptyState(onReset = { filters = emptySet() })
                    gridMode -> LazyVerticalGrid(
                        columns = GridCells.Adaptive(minSize = 156.dp),
                        contentPadding = contentPadding,
                        horizontalArrangement = Arrangement.spacedBy(12.dp),
                        verticalArrangement = Arrangement.spacedBy(4.dp),
                        modifier = Modifier
                            .fillMaxSize()
                            .testTag("SHP-05-grid"),
                    ) {
                        items(items = visible, key = { it.number }) { product ->
                            ProductCard(
                                product = product,
                                from = FROM,
                                onClick = { openProduct(product) },
                                tagPrefix = "SHP-05",
                            )
                        }
                        if (hasMore) {
                            item(span = { GridItemSpan(maxLineSpan) }, key = "loading-$shown") {
                                LoadingMore(onLoad = loadMore)
                            }
                        }
                    }
                    else -> LazyColumn(
                        contentPadding = contentPadding,
                        modifier = Modifier
                            .fillMaxSize()
                            .testTag("SHP-05-list"),
                    ) {
                        items(items = visible, key = { it.number }) { product ->
                            ProductListRow(product = product, onClick = { openProduct(product) })
                            HorizontalDivider()
                        }
                        if (hasMore) {
                            item(key = "loading-$shown") { LoadingMore(onLoad = loadMore) }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun FilterRow(filters: Set<Filter>, onToggle: (Filter) -> Unit) {
    LazyRow(
        horizontalArrangement = Arrangement.spacedBy(8.dp),
        contentPadding = PaddingValues(horizontal = 16.dp),
        modifier = Modifier.testTag("SHP-05-filters"),
    ) {
        items(items = Filter.entries, key = { it.name }) { filter ->
            val selected = filter in filters
            FilterChip(
                selected = selected,
                onClick = { onToggle(filter) },
                label = { Text(text = filter.label) },
                leadingIcon = if (selected) {
                    { Icon(painter = painterResource(R.drawable.ic_check), contentDescription = null, modifier = Modifier.size(18.dp)) }
                } else {
                    null
                },
                modifier = Modifier.testTag("SHP-05-filter-${filter.name.lowercase()}"),
            )
        }
    }
}

@Composable
private fun Toolbar(
    count: Int,
    sort: Sort,
    onSort: (Sort) -> Unit,
    onReset: () -> Unit,
    gridMode: Boolean,
    onGridMode: (Boolean) -> Unit,
) {
    var menuOpen by rememberSaveable { mutableStateOf(false) }
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(start = 16.dp, end = 16.dp, top = 4.dp, bottom = 4.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text(
            text = "$count items",
            style = MaterialTheme.typography.labelLarge,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
        Spacer(Modifier.weight(1f))
        Box {
            TextButton(onClick = { menuOpen = true }, modifier = Modifier.testTag("SHP-05-sort")) {
                Icon(painter = painterResource(R.drawable.ic_sort), contentDescription = null, modifier = Modifier.size(18.dp))
                Spacer(Modifier.width(6.dp))
                Text(text = sort.label, maxLines = 1)
            }
            // OVL-04: a dropdown menu with a check on the chosen item and a divider before "Reset".
            DropdownMenu(
                expanded = menuOpen,
                onDismissRequest = { menuOpen = false },
                modifier = Modifier.testTag("SHP-05-sort-menu"),
            ) {
                Sort.entries.forEach { option ->
                    DropdownMenuItem(
                        text = { Text(text = option.label) },
                        onClick = {
                            onSort(option)
                            menuOpen = false
                        },
                        trailingIcon = if (option == sort) {
                            { Icon(painter = painterResource(R.drawable.ic_check), contentDescription = "Selected") }
                        } else {
                            null
                        },
                        modifier = Modifier.testTag("SHP-05-sort-${option.name.lowercase()}"),
                    )
                }
                HorizontalDivider()
                DropdownMenuItem(
                    text = { Text(text = "Reset filters and sort") },
                    onClick = {
                        onReset()
                        menuOpen = false
                    },
                    leadingIcon = { Icon(painter = painterResource(R.drawable.ic_close), contentDescription = null) },
                )
            }
        }
        Spacer(Modifier.width(4.dp))
        // BTN-10: icon-only segmented buttons.
        SingleChoiceSegmentedButtonRow(modifier = Modifier.testTag("SHP-05-layout")) {
            SegmentedButton(
                selected = gridMode,
                onClick = { onGridMode(true) },
                shape = SegmentedButtonDefaults.itemShape(index = 0, count = 2),
                icon = {},
                modifier = Modifier.testTag("SHP-05-layout-grid"),
            ) {
                Icon(painter = painterResource(R.drawable.ic_grid_view), contentDescription = "Grid", modifier = Modifier.size(18.dp))
            }
            SegmentedButton(
                selected = !gridMode,
                onClick = { onGridMode(false) },
                shape = SegmentedButtonDefaults.itemShape(index = 1, count = 2),
                icon = {},
                modifier = Modifier.testTag("SHP-05-layout-list"),
            ) {
                Icon(painter = painterResource(R.drawable.ic_view_list), contentDescription = "List", modifier = Modifier.size(18.dp))
            }
        }
    }
}

/** A product as a list row, for the list layout. */
@Composable
private fun ProductListRow(product: Product, onClick: () -> Unit) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clickable(onClick = onClick)
            .padding(vertical = 12.dp)
            .testTag("SHP-05-row-${product.number}"),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        ShopImage(
            url = product.photos.first(),
            contentDescription = product.name,
            modifier = Modifier
                .size(width = 96.dp, height = 116.dp)
                .clip(MaterialTheme.shapes.small),
            imagePadding = 6.dp,
            imageModifier = sharedPhotoModifier(product.number, FROM),
        )
        Spacer(Modifier.width(16.dp))
        Column(modifier = Modifier.weight(1f)) {
            Text(
                text = product.brand.uppercase(),
                style = MaterialTheme.typography.labelSmall.copy(letterSpacing = 1.sp),
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
            Text(
                text = product.name,
                style = MaterialTheme.typography.titleMedium,
                maxLines = 2,
                overflow = TextOverflow.Ellipsis,
            )
            Spacer(Modifier.height(4.dp))
            PriceText(product = product)
            Spacer(Modifier.height(4.dp))
            RatingText(rating = product.rating, count = product.reviewCount)
        }
        FavoriteToggle(productNumber = product.number, tag = "SHP-05-favorite-${product.number}")
    }
}

/** PRG-02: shown at the end of the list; loads the next page after a short pause. */
@Composable
private fun LoadingMore(onLoad: () -> Unit) {
    LaunchedEffect(Unit) {
        delay(900)
        onLoad()
    }
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 24.dp)
            .testTag("SHP-05-loading-more"),
        contentAlignment = Alignment.Center,
    ) {
        CircularProgressIndicator(modifier = Modifier.size(32.dp), strokeWidth = 3.dp)
    }
}

@Composable
private fun EmptyState(onReset: () -> Unit) {
    // A lazy column, so pull to refresh still works on an empty result.
    LazyColumn(modifier = Modifier.fillMaxSize()) {
        item {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(top = 80.dp, start = 32.dp, end = 32.dp)
                    .testTag("SHP-05-empty"),
                horizontalAlignment = Alignment.CenterHorizontally,
            ) {
                Text(text = "Nothing matches.", style = MaterialTheme.typography.headlineSmall)
                Spacer(Modifier.height(8.dp))
                Text(
                    text = "Try fewer filters.",
                    style = MaterialTheme.typography.bodyLarge,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
                Spacer(Modifier.height(16.dp))
                OutlinedButton(onClick = onReset) { Text(text = "Clear filters") }
            }
        }
    }
}
