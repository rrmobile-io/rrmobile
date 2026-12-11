package com.example.rrmobile.compose.shop.home

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.GridItemSpan
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.Badge
import androidx.compose.material3.BadgedBox
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FilterChipDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.material3.carousel.HorizontalMultiBrowseCarousel
import androidx.compose.material3.carousel.rememberCarouselState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.unit.dp
import coil3.compose.AsyncImage
import com.example.rrmobile.compose.R
import com.example.rrmobile.compose.shop.LocalShopState
import com.example.rrmobile.compose.shop.components.ProductCard
import com.example.rrmobile.compose.shop.components.ShopImage
import com.example.rrmobile.compose.shop.components.ShopWordmark
import com.example.rrmobile.compose.shop.data.DemoImages
import com.example.rrmobile.compose.shop.data.ShopData
import kotlinx.coroutines.launch

private data class Hero(val slot: String, val kicker: String, val title: String, val categoryId: String)

private val heroes = listOf(
    Hero(slot = "hero-01", kicker = "New season", title = "The evening edit", categoryId = "dresses"),
    Hero(slot = "hero-02", kicker = "Carry it all", title = "Bags that work", categoryId = "bags"),
    Hero(slot = "hero-03", kicker = "Summer shade", title = "Sunglasses", categoryId = "sunglasses"),
)

/**
 * SHP-04: shop home.
 *
 * Top app bar with search and a bag badge (NAV-01, SRF-07), a hero carousel (SCR-09), category
 * filter chips (SEL-08), a "New in" row inside the vertical grid (SCR-03 in SCR-04), a promo
 * banner, a product grid of network images (GFX-03) and a bottom navigation bar (NAV-06).
 */
@Composable
fun ShopHomeScreen(
    onBack: () -> Unit,
    onOpenProduct: (Int, String) -> Unit,
    onOpenListing: (String?) -> Unit,
    onOpenSettings: () -> Unit,
) {
    val shopState = LocalShopState.current
    var selectedCategory by rememberSaveable { mutableStateOf<String?>(null) }
    val snackbarHostState = remember { SnackbarHostState() }
    val scope = rememberCoroutineScope()
    val notYet: (String) -> Unit = { what ->
        scope.launch {
            snackbarHostState.currentSnackbarData?.dismiss()
            snackbarHostState.showSnackbar("$what arrives in batch 2.")
        }
    }

    val gridProducts = ShopData.featured.filter { selectedCategory == null || it.categoryId == selectedCategory }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { ShopWordmark() },
                navigationIcon = {
                    IconButton(onClick = onBack) {
                        Icon(painter = painterResource(R.drawable.ic_arrow_back), contentDescription = "Leave the shop")
                    }
                },
                actions = {
                    IconButton(onClick = { notYet("Search") }, modifier = Modifier.testTag("SHP-04-search")) {
                        Icon(painter = painterResource(R.drawable.ic_search), contentDescription = "Search")
                    }
                    IconButton(onClick = { notYet("The bag") }, modifier = Modifier.testTag("SHP-04-bag")) {
                        BagIcon(count = shopState.bagCount)
                    }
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
        bottomBar = {
            ShopBottomBar(
                bagCount = shopState.bagCount,
                wishlistCount = shopState.favorites.size,
                onNotYet = notYet,
            )
        },
        snackbarHost = { SnackbarHost(hostState = snackbarHostState) },
        containerColor = MaterialTheme.colorScheme.background,
    ) { padding ->
        LazyVerticalGrid(
            columns = GridCells.Fixed(2),
            contentPadding = PaddingValues(
                start = 16.dp,
                end = 16.dp,
                top = padding.calculateTopPadding(),
                bottom = padding.calculateBottomPadding() + 16.dp,
            ),
            horizontalArrangement = Arrangement.spacedBy(12.dp),
            verticalArrangement = Arrangement.spacedBy(4.dp),
            modifier = Modifier
                .fillMaxSize()
                .testTag("SHP-04"),
        ) {
            item(span = { GridItemSpan(maxLineSpan) }) {
                Text(
                    text = "Hello, guest.",
                    style = MaterialTheme.typography.headlineMedium,
                    modifier = Modifier.padding(top = 8.dp, bottom = 12.dp),
                )
            }
            item(span = { GridItemSpan(maxLineSpan) }, key = "hero") {
                HeroCarousel(onOpenListing = onOpenListing)
            }
            item(span = { GridItemSpan(maxLineSpan) }, key = "categories") {
                CategoryChips(selected = selectedCategory, onSelect = { selectedCategory = it })
            }
            item(span = { GridItemSpan(maxLineSpan) }, key = "new-in") {
                NewInRow(onOpenProduct = onOpenProduct, onSeeAll = { onOpenListing(null) })
            }
            item(span = { GridItemSpan(maxLineSpan) }, key = "banner") {
                PromoBanner(onClick = { onOpenListing("shirts") })
            }
            item(span = { GridItemSpan(maxLineSpan) }, key = "grid-header") {
                SectionHeader(
                    title = if (selectedCategory == null) "For you" else ShopData.category(selectedCategory!!).name,
                    action = "See all",
                    onAction = { onOpenListing(selectedCategory) },
                    tag = "SHP-04-see-grid",
                )
            }
            items(items = gridProducts, key = { "grid-${it.number}" }) { product ->
                ProductCard(
                    product = product,
                    from = "home-grid",
                    onClick = { onOpenProduct(product.number, "home-grid") },
                    tagPrefix = "SHP-04-grid",
                )
            }
        }
    }
}

/** SRF-07: a number badge over the bag icon, hidden when the bag is empty. */
@Composable
fun BagIcon(count: Int) {
    BadgedBox(
        badge = {
            if (count > 0) {
                Badge(containerColor = MaterialTheme.colorScheme.tertiary) { Text(text = count.toString()) }
            }
        },
    ) {
        Icon(painter = painterResource(R.drawable.ic_shopping_bag), contentDescription = "Bag, $count items")
    }
}

/** SCR-09: three wide cards that grow and shrink as they scroll. */
@Composable
private fun HeroCarousel(onOpenListing: (String?) -> Unit) {
    val state = rememberCarouselState { heroes.size }
    HorizontalMultiBrowseCarousel(
        state = state,
        preferredItemWidth = 280.dp,
        itemSpacing = 8.dp,
        modifier = Modifier
            .fillMaxWidth()
            .height(240.dp)
            .testTag("SHP-04-hero"),
    ) { index ->
        val hero = heroes[index]
        Box(
            modifier = Modifier
                .fillMaxHeight()
                .maskClip(MaterialTheme.shapes.extraLarge)
                .background(MaterialTheme.colorScheme.surfaceContainerHigh)
                .clickable { onOpenListing(hero.categoryId) }
                .testTag("SHP-04-hero-$index"),
        ) {
            AsyncImage(
                model = DemoImages.url(hero.slot),
                contentDescription = null,
                contentScale = ContentScale.Fit,
                modifier = Modifier
                    .fillMaxSize()
                    .padding(top = 8.dp, bottom = 56.dp),
            )
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .background(
                        Brush.verticalGradient(
                            0.5f to Color.Transparent,
                            1f to Color.Black.copy(alpha = 0.55f),
                        ),
                    ),
            )
            // The caption follows the visible part of the item and fades out as the item shrinks.
            val drawInfo = carouselItemDrawInfo
            Column(
                modifier = Modifier
                    .align(Alignment.BottomStart)
                    .graphicsLayer {
                        translationX = drawInfo.maskRect.left
                        val range = drawInfo.maxSize - drawInfo.minSize
                        alpha = if (range <= 0f) 1f else ((drawInfo.size - drawInfo.minSize) / range).coerceIn(0f, 1f)
                    }
                    .padding(16.dp),
            ) {
                Text(
                    text = hero.kicker.uppercase(),
                    style = MaterialTheme.typography.labelMedium,
                    color = Color.White.copy(alpha = 0.85f),
                    maxLines = 1,
                )
                Text(
                    text = hero.title,
                    style = MaterialTheme.typography.titleLarge,
                    color = Color.White,
                    maxLines = 1,
                )
            }
        }
    }
}

/** SEL-08: filter chips that narrow the grid below. Each has a small network image. */
@Composable
private fun CategoryChips(selected: String?, onSelect: (String?) -> Unit) {
    LazyRow(
        horizontalArrangement = Arrangement.spacedBy(8.dp),
        contentPadding = PaddingValues(vertical = 16.dp),
        modifier = Modifier.testTag("SHP-04-categories"),
    ) {
        item {
            FilterChip(
                selected = selected == null,
                onClick = { onSelect(null) },
                label = { Text(text = "All") },
                modifier = Modifier.testTag("SHP-04-category-all"),
            )
        }
        items(items = ShopData.categories, key = { it.id }) { category ->
            FilterChip(
                selected = selected == category.id,
                onClick = { onSelect(if (selected == category.id) null else category.id) },
                label = { Text(text = category.name) },
                leadingIcon = {
                    AsyncImage(
                        model = DemoImages.url(category.imageSlot),
                        contentDescription = null,
                        modifier = Modifier
                            .size(FilterChipDefaults.IconSize + 4.dp)
                            .clip(CircleShape)
                            .background(MaterialTheme.colorScheme.surfaceContainerHighest),
                    )
                },
                modifier = Modifier.testTag("SHP-04-category-${category.id}"),
            )
        }
    }
}

@Composable
private fun SectionHeader(title: String, action: String, onAction: () -> Unit, tag: String) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(top = 8.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text(text = title, style = MaterialTheme.typography.titleLarge, modifier = Modifier.weight(1f))
        TextButton(onClick = onAction, modifier = Modifier.testTag(tag)) {
            Text(text = action)
            Spacer(Modifier.width(4.dp))
            Icon(
                painter = painterResource(R.drawable.ic_arrow_forward),
                contentDescription = null,
                modifier = Modifier.size(16.dp),
            )
        }
    }
}

/** SCR-03: a horizontal list inside the vertical grid. */
@Composable
private fun NewInRow(onOpenProduct: (Int, String) -> Unit, onSeeAll: () -> Unit) {
    Column {
        SectionHeader(title = "New in", action = "See all", onAction = onSeeAll, tag = "SHP-04-see-new")
        LazyRow(
            horizontalArrangement = Arrangement.spacedBy(12.dp),
            modifier = Modifier.testTag("SHP-04-new-in"),
        ) {
            items(items = ShopData.products.filter { it.isNew }, key = { it.number }) { product ->
                ProductCard(
                    product = product,
                    from = "home-new",
                    onClick = { onOpenProduct(product.number, "home-new") },
                    tagPrefix = "SHP-04-new",
                    modifier = Modifier.width(150.dp),
                )
            }
        }
    }
}

@Composable
private fun PromoBanner(onClick: () -> Unit) {
    Surface(
        onClick = onClick,
        shape = MaterialTheme.shapes.large,
        color = MaterialTheme.colorScheme.primary,
        contentColor = MaterialTheme.colorScheme.onPrimary,
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 16.dp)
            .height(150.dp)
            .testTag("SHP-04-banner"),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Column(
                modifier = Modifier
                    .weight(1f)
                    .padding(start = 20.dp),
            ) {
                Text(
                    text = "MID-SEASON SALE",
                    style = MaterialTheme.typography.labelMedium,
                    color = MaterialTheme.colorScheme.tertiary,
                )
                Spacer(Modifier.height(4.dp))
                Text(text = "Up to 30% off shirts", style = MaterialTheme.typography.titleLarge)
                Spacer(Modifier.height(12.dp))
                Button(
                    onClick = onClick,
                    colors = ButtonDefaults.buttonColors(
                        containerColor = MaterialTheme.colorScheme.tertiary,
                        contentColor = MaterialTheme.colorScheme.onTertiary,
                    ),
                    contentPadding = PaddingValues(horizontal = 16.dp, vertical = 6.dp),
                ) {
                    Text(text = "Shop the sale")
                }
            }
            ShopImage(
                url = DemoImages.url("banner-01"),
                contentDescription = null,
                modifier = Modifier
                    .width(130.dp)
                    .fillMaxHeight(),
                imagePadding = 8.dp,
            )
        }
    }
}

/** NAV-06: four destinations with badges. Only Home is built; the others arrive in batch 2. */
@Composable
private fun ShopBottomBar(bagCount: Int, wishlistCount: Int, onNotYet: (String) -> Unit) {
    NavigationBar(modifier = Modifier.testTag("SHP-04-navigation")) {
        NavigationBarItem(
            selected = true,
            onClick = {},
            icon = { Icon(painter = painterResource(R.drawable.ic_home), contentDescription = null) },
            label = { Text(text = "Home") },
            modifier = Modifier.testTag("SHP-04-tab-home"),
        )
        NavigationBarItem(
            selected = false,
            onClick = { onNotYet("Search") },
            icon = { Icon(painter = painterResource(R.drawable.ic_search), contentDescription = null) },
            label = { Text(text = "Search") },
            modifier = Modifier.testTag("SHP-04-tab-search"),
        )
        NavigationBarItem(
            selected = false,
            onClick = { onNotYet("The bag") },
            icon = {
                BadgedBox(
                    badge = {
                        if (bagCount > 0) Badge(containerColor = MaterialTheme.colorScheme.tertiary) { Text(text = bagCount.toString()) }
                    },
                ) {
                    Icon(painter = painterResource(R.drawable.ic_shopping_bag), contentDescription = null)
                }
            },
            label = { Text(text = "Bag") },
            modifier = Modifier.testTag("SHP-04-tab-bag"),
        )
        NavigationBarItem(
            selected = false,
            onClick = { onNotYet("Your profile") },
            icon = {
                // A dot badge: something is saved in the wishlist.
                BadgedBox(badge = { if (wishlistCount > 0) Badge(containerColor = MaterialTheme.colorScheme.tertiary) }) {
                    Icon(painter = painterResource(R.drawable.ic_person), contentDescription = null)
                }
            },
            label = { Text(text = "Profile") },
            modifier = Modifier.testTag("SHP-04-tab-profile"),
        )
    }
}
