package com.example.rrmobile.compose.shop.details

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.animateContentSize
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.gestures.rememberTransformableState
import androidx.compose.foundation.gestures.transformable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.BottomAppBar
import androidx.compose.material3.Button
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedIconButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarDuration
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.SnackbarResult
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import coil3.compose.AsyncImage
import com.example.rrmobile.compose.R
import com.example.rrmobile.compose.sdk.Recording
import com.example.rrmobile.compose.shop.LocalShopState
import com.example.rrmobile.compose.shop.ShopState
import com.example.rrmobile.compose.shop.components.FavoriteToggle
import com.example.rrmobile.compose.shop.components.PriceText
import com.example.rrmobile.compose.shop.components.ProductCard
import com.example.rrmobile.compose.shop.components.RatingText
import com.example.rrmobile.compose.shop.components.ShopImage
import com.example.rrmobile.compose.shop.components.Tag
import com.example.rrmobile.compose.shop.data.DemoImages
import com.example.rrmobile.compose.shop.data.Product
import com.example.rrmobile.compose.shop.data.Review
import com.example.rrmobile.compose.shop.data.ShopData
import com.example.rrmobile.compose.shop.data.formatPrice
import com.example.rrmobile.compose.shop.home.BagIcon
import com.example.rrmobile.compose.shop.sharedPhotoModifier
import com.example.rrmobile.rrImageUrl
import kotlinx.coroutines.launch

private const val RELATED_FROM = "details-related"

/** Shown under every product description. The same for all products (fake data). */
private const val DETAILS_AND_CARE = "\n\nDetails and care\n" +
    "• Our model is 177 cm tall and wears size S\n" +
    "• Machine wash cold on a gentle cycle\n" +
    "• Do not tumble dry\n" +
    "• Iron on low heat, inside out\n" +
    "• Free returns within 30 days"

/**
 * SHP-07: product details.
 *
 * A photo pager with dots (SCR-08) whose photos zoom, pan and rotate (GES-06), the photo moving in
 * from the screen before (ANI-07), a product video (PLC-05), colour and size pickers, a quantity
 * stepper that animates its number (ANI-02), an expanding description (ANI-05), reviews, a sticky
 * bottom bar (NAV-05), an "added" snackbar with an action (OVL-13) and a size guide in a web view
 * (PLC-03).
 */
@Composable
fun ProductDetailsScreen(
    productNumber: Int,
    from: String,
    onBack: () -> Unit,
    onOpenProduct: (Int, String) -> Unit,
    onOpenBag: () -> Unit,
    onOpenSettings: () -> Unit,
) {
    val product = ShopData.product(productNumber)
    val shopState = LocalShopState.current
    var colorIndex by rememberSaveable { mutableIntStateOf(0) }
    var size by rememberSaveable { mutableStateOf(product.sizes.singleOrNull()) }
    var quantity by rememberSaveable { mutableIntStateOf(1) }
    var showSizeGuide by rememberSaveable { mutableStateOf(false) }
    val snackbarHostState = remember { SnackbarHostState() }
    val scope = rememberCoroutineScope()

    val addToBag: () -> Unit = {
        scope.launch {
            snackbarHostState.currentSnackbarData?.dismiss()
            val chosenSize = size
            if (chosenSize == null) {
                snackbarHostState.showSnackbar("Choose a size first.")
                return@launch
            }
            val added = quantity
            val lineId = shopState.addToBag(product.number, product.colors[colorIndex].name, chosenSize, added)
            Recording.event("add-to-bag", mapOf("productNumber" to product.number, "quantity" to added))
            val result = snackbarHostState.showSnackbar(
                message = "Added $added × ${product.name} ($chosenSize) to your bag.",
                actionLabel = "Undo",
                duration = SnackbarDuration.Long,
            )
            if (result == SnackbarResult.ActionPerformed) shopState.takeFromBag(lineId, added)
        }
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = {},
                navigationIcon = {
                    IconButton(onClick = onBack) {
                        Icon(painter = painterResource(R.drawable.ic_arrow_back), contentDescription = "Back")
                    }
                },
                actions = {
                    FavoriteToggle(productNumber = product.number, tag = "SHP-07-favorite")
                    IconButton(onClick = onOpenBag, modifier = Modifier.testTag("SHP-07-bag")) { BagIcon(count = shopState.bagCount) }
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
            AddToBagBar(total = product.price * quantity, onAdd = addToBag)
        },
        snackbarHost = { SnackbarHost(hostState = snackbarHostState) },
        containerColor = MaterialTheme.colorScheme.background,
    ) { padding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .verticalScroll(rememberScrollState())
                .testTag("SHP-07"),
        ) {
            PhotoPager(product = product, from = from)

            Column(modifier = Modifier.padding(horizontal = 20.dp)) {
                Spacer(Modifier.height(20.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    if (product.isNew) Tag(text = "New")
                    if (product.onSale) Tag(text = "Sale", accent = true)
                }
                Text(
                    text = product.brand.uppercase(),
                    style = MaterialTheme.typography.labelMedium.copy(letterSpacing = 1.5.sp),
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.padding(top = 8.dp),
                )
                Text(text = product.name, style = MaterialTheme.typography.headlineMedium)
                Spacer(Modifier.height(8.dp))
                Row(verticalAlignment = Alignment.CenterVertically) {
                    PriceText(product = product, large = true, modifier = Modifier.weight(1f))
                    RatingText(rating = product.rating, count = product.reviewCount)
                }

                SectionDivider()
                ColorPicker(product = product, selected = colorIndex, onSelect = { colorIndex = it })

                Spacer(Modifier.height(20.dp))
                SizePicker(
                    product = product,
                    selected = size,
                    onSelect = { size = it },
                    onOpenGuide = { showSizeGuide = true },
                )

                Spacer(Modifier.height(20.dp))
                QuantityStepper(quantity = quantity, onChange = { quantity = it })

                SectionDivider()
                Text(text = "See it move", style = MaterialTheme.typography.titleMedium)
                Spacer(Modifier.height(12.dp))
                ProductVideo()

                SectionDivider()
                Description(text = product.description + DETAILS_AND_CARE)

                SectionDivider()
                Reviews(product = product, reviews = ShopData.reviews)
            }

            SectionDivider(horizontal = 20.dp)
            Related(product = product, onOpenProduct = onOpenProduct)
            Spacer(Modifier.height(24.dp))
        }
    }

    if (showSizeGuide) {
        SizeGuideDialog(onDismiss = { showSizeGuide = false })
    }
}

@Composable
private fun SectionDivider(horizontal: androidx.compose.ui.unit.Dp = 0.dp) {
    HorizontalDivider(modifier = Modifier.padding(horizontal = horizontal, vertical = 24.dp))
}

/** SCR-08 with GES-06: three photos with page dots. Pinch to zoom and rotate; double-tap to reset. */
@Composable
private fun PhotoPager(product: Product, from: String) {
    val photos = product.photos
    val pagerState = rememberPagerState { photos.size }
    // Nearly square in portrait. In landscape that would be taller than the screen, so the
    // height is capped at 60% of the screen height.
    val configuration = LocalConfiguration.current
    val photoHeight = minOf(configuration.screenWidthDp / 0.95f, configuration.screenHeightDp * 0.6f).dp
    Column {
        HorizontalPager(
            state = pagerState,
            key = { it },
            modifier = Modifier
                .fillMaxWidth()
                .height(photoHeight)
                .testTag("SHP-07-photos"),
        ) { page ->
            ZoomablePhoto(
                url = photos[page],
                contentDescription = "${product.name}, photo ${page + 1} of ${photos.size}",
                // Only the first photo is the one that moved in from the screen before.
                imageModifier = if (page == 0) sharedPhotoModifier(product.number, from) else Modifier,
                tag = "SHP-07-photo-$page",
            )
        }
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(top = 12.dp)
                .testTag("SHP-07-photo-dots"),
            horizontalArrangement = Arrangement.Center,
        ) {
            repeat(photos.size) { index ->
                val selected = pagerState.currentPage == index
                val width by animateDpAsState(if (selected) 22.dp else 8.dp, label = "dot-width")
                Box(
                    modifier = Modifier
                        .padding(horizontal = 3.dp)
                        .size(width = width, height = 8.dp)
                        .clip(CircleShape)
                        .background(
                            if (selected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.outlineVariant,
                        ),
                )
            }
        }
    }
}

@Composable
private fun ZoomablePhoto(url: String, contentDescription: String, imageModifier: Modifier, tag: String) {
    var scale by remember { mutableFloatStateOf(1f) }
    var rotation by remember { mutableFloatStateOf(0f) }
    var offset by remember { mutableStateOf(Offset.Zero) }
    // The first value is the centre of the gesture; this simple zoom ignores it.
    val transformState = rememberTransformableState { _, zoomChange, panChange, rotationChange ->
        scale = (scale * zoomChange).coerceIn(1f, 4f)
        rotation += rotationChange
        offset += panChange
    }
    ShopImage(
        url = url,
        contentDescription = contentDescription,
        imagePadding = 24.dp,
        imageModifier = imageModifier,
        modifier = Modifier
            .fillMaxSize()
            .pointerInput(Unit) {
                detectTapGestures(
                    onDoubleTap = {
                        scale = 1f
                        rotation = 0f
                        offset = Offset.Zero
                    },
                )
            }
            // Panning is passed on to the pager until the photo is zoomed in.
            .transformable(state = transformState, canPan = { scale > 1f })
            .graphicsLayer {
                scaleX = scale
                scaleY = scale
                rotationZ = rotation
                translationX = offset.x
                translationY = offset.y
            }
            .testTag(tag),
    )
}

@Composable
private fun ColorPicker(product: Product, selected: Int, onSelect: (Int) -> Unit) {
    Text(
        text = "Colour: " + product.colors[selected].name,
        style = MaterialTheme.typography.titleMedium,
    )
    Spacer(Modifier.height(12.dp))
    Row(
        horizontalArrangement = Arrangement.spacedBy(12.dp),
        modifier = Modifier.testTag("SHP-07-colors"),
    ) {
        product.colors.forEachIndexed { index, color ->
            val isSelected = index == selected
            Box(
                modifier = Modifier
                    .size(40.dp)
                    .clip(CircleShape)
                    .selectable(selected = isSelected, role = Role.RadioButton, onClick = { onSelect(index) })
                    .border(
                        width = 2.dp,
                        color = if (isSelected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.background,
                        shape = CircleShape,
                    )
                    .padding(4.dp)
                    .clip(CircleShape)
                    .background(color.swatch)
                    .border(1.dp, MaterialTheme.colorScheme.outlineVariant, CircleShape)
                    .testTag("SHP-07-color-$index"),
            )
        }
    }
}

@Composable
private fun SizePicker(product: Product, selected: String?, onSelect: (String) -> Unit, onOpenGuide: () -> Unit) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Text(text = "Size", style = MaterialTheme.typography.titleMedium, modifier = Modifier.weight(1f))
        TextButton(onClick = onOpenGuide, modifier = Modifier.testTag("SHP-07-size-guide-open")) {
            Icon(painter = painterResource(R.drawable.ic_straighten), contentDescription = null, modifier = Modifier.size(18.dp))
            Spacer(Modifier.width(6.dp))
            Text(text = "Size guide")
        }
    }
    Spacer(Modifier.height(4.dp))
    FlowRow(
        horizontalArrangement = Arrangement.spacedBy(8.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp),
        modifier = Modifier.testTag("SHP-07-sizes"),
    ) {
        product.sizes.forEach { option ->
            val isSelected = option == selected
            Surface(
                selected = isSelected,
                onClick = { onSelect(option) },
                shape = MaterialTheme.shapes.small,
                color = if (isSelected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.background,
                contentColor = if (isSelected) MaterialTheme.colorScheme.onPrimary else MaterialTheme.colorScheme.onSurface,
                border = if (isSelected) null else androidx.compose.foundation.BorderStroke(1.dp, MaterialTheme.colorScheme.outline),
                modifier = Modifier.testTag("SHP-07-size-$option"),
            ) {
                Text(
                    text = option,
                    style = MaterialTheme.typography.labelLarge,
                    modifier = Modifier.padding(horizontal = 18.dp, vertical = 12.dp),
                )
            }
        }
    }
}

/** ANI-02: the number slides up or down as it changes. */
@Composable
private fun QuantityStepper(quantity: Int, onChange: (Int) -> Unit) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Text(text = "Quantity", style = MaterialTheme.typography.titleMedium, modifier = Modifier.weight(1f))
        OutlinedIconButton(
            onClick = { onChange(quantity - 1) },
            enabled = quantity > 1,
            modifier = Modifier.testTag("SHP-07-quantity-minus"),
        ) {
            Icon(painter = painterResource(R.drawable.ic_remove), contentDescription = "One fewer")
        }
        AnimatedContent(
            targetState = quantity,
            transitionSpec = {
                val up = targetState > initialState
                (slideInVertically { if (up) it else -it } + fadeIn()) togetherWith
                    (slideOutVertically { if (up) -it else it } + fadeOut())
            },
            label = "quantity",
            modifier = Modifier
                .width(44.dp)
                .testTag("SHP-07-quantity"),
            contentAlignment = Alignment.Center,
        ) { value ->
            Text(text = value.toString(), style = MaterialTheme.typography.titleLarge)
        }
        OutlinedIconButton(
            onClick = { onChange(quantity + 1) },
            enabled = quantity < ShopState.MAX_QUANTITY,
            modifier = Modifier.testTag("SHP-07-quantity-plus"),
        ) {
            Icon(painter = painterResource(R.drawable.ic_add), contentDescription = "One more")
        }
    }
}

/** ANI-05: three lines, then the whole text; the height animates. */
@Composable
private fun Description(text: String) {
    var expanded by rememberSaveable { mutableStateOf(false) }
    Text(text = "Description", style = MaterialTheme.typography.titleMedium)
    Spacer(Modifier.height(8.dp))
    Text(
        text = text,
        style = MaterialTheme.typography.bodyLarge,
        color = MaterialTheme.colorScheme.onSurfaceVariant,
        maxLines = if (expanded) Int.MAX_VALUE else 3,
        modifier = Modifier
            .animateContentSize()
            .testTag("SHP-07-description"),
    )
    TextButton(
        onClick = { expanded = !expanded },
        contentPadding = PaddingValues(0.dp),
        modifier = Modifier.testTag("SHP-07-description-toggle"),
    ) {
        Text(text = if (expanded) "Show less" else "Read more")
    }
}

@Composable
private fun Reviews(product: Product, reviews: List<Review>) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Text(text = "Reviews", style = MaterialTheme.typography.titleMedium, modifier = Modifier.weight(1f))
        RatingText(rating = product.rating, count = product.reviewCount)
    }
    Spacer(Modifier.height(8.dp))
    Column(modifier = Modifier.testTag("SHP-07-reviews")) {
        reviews.forEachIndexed { index, review ->
            if (index > 0) HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant)
            ReviewItem(review = review)
        }
    }
}

@Composable
private fun ReviewItem(review: Review) {
    Column(modifier = Modifier.padding(vertical = 14.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            AsyncImage(
                model = DemoImages.url(review.avatarSlot),
                contentDescription = null,
                modifier = Modifier
                    .size(36.dp)
                    .clip(CircleShape)
                    .background(MaterialTheme.colorScheme.surfaceContainerHigh)
                    .rrImageUrl(DemoImages.url(review.avatarSlot)),
            )
            Spacer(Modifier.width(12.dp))
            Column(modifier = Modifier.weight(1f)) {
                Text(text = review.author, style = MaterialTheme.typography.titleSmall)
                Text(
                    text = review.date,
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }
            Row {
                repeat(5) { star ->
                    Icon(
                        painter = painterResource(R.drawable.ic_star),
                        contentDescription = null,
                        tint = if (star < review.rating) MaterialTheme.colorScheme.tertiary else MaterialTheme.colorScheme.outlineVariant,
                        modifier = Modifier.size(14.dp),
                    )
                }
            }
        }
        Spacer(Modifier.height(8.dp))
        Text(text = review.title, style = MaterialTheme.typography.titleSmall)
        Text(
            text = review.body,
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
    }
}

@Composable
private fun Related(product: Product, onOpenProduct: (Int, String) -> Unit) {
    val related = ShopData.products
        .filter { it.number != product.number }
        .sortedByDescending { it.categoryId == product.categoryId }
        .take(6)
    Text(
        text = "You may also like",
        style = MaterialTheme.typography.titleMedium,
        modifier = Modifier.padding(horizontal = 20.dp),
    )
    Spacer(Modifier.height(12.dp))
    LazyRow(
        horizontalArrangement = Arrangement.spacedBy(12.dp),
        contentPadding = PaddingValues(horizontal = 20.dp),
        modifier = Modifier.testTag("SHP-07-related"),
    ) {
        items(items = related, key = { it.number }) { item ->
            ProductCard(
                product = item,
                from = RELATED_FROM,
                onClick = { onOpenProduct(item.number, RELATED_FROM) },
                tagPrefix = "SHP-07-related",
                modifier = Modifier.width(150.dp),
            )
        }
    }
}

/** NAV-05: the bottom app bar stays put while the page scrolls. */
@Composable
private fun AddToBagBar(total: Int, onAdd: () -> Unit) {
    BottomAppBar(
        containerColor = MaterialTheme.colorScheme.surfaceContainerLow,
        contentPadding = PaddingValues(horizontal = 20.dp),
        modifier = Modifier.testTag("SHP-07-bottom-bar"),
    ) {
        Column(modifier = Modifier.weight(1f)) {
            Text(
                text = "Total",
                style = MaterialTheme.typography.labelMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
            Text(text = formatPrice(total), style = MaterialTheme.typography.titleLarge)
        }
        Button(
            onClick = onAdd,
            shape = MaterialTheme.shapes.medium,
            contentPadding = PaddingValues(horizontal = 24.dp),
            modifier = Modifier
                .height(52.dp)
                .testTag("SHP-07-add"),
        ) {
            Icon(painter = painterResource(R.drawable.ic_shopping_bag), contentDescription = null, modifier = Modifier.size(18.dp))
            Spacer(Modifier.width(8.dp))
            Text(text = "Add to bag")
        }
    }
}
