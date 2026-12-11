package com.example.rrmobile.compose.catalog.scrolling

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LargeTopAppBar
import androidx.compose.material3.ListItem
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedCard
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.input.nestedscroll.NestedScrollConnection
import androidx.compose.ui.input.nestedscroll.NestedScrollSource
import androidx.compose.ui.input.nestedscroll.nestedScroll
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.layout.layout
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.R
import com.example.rrmobile.compose.catalog.components.Block
import com.example.rrmobile.compose.catalog.components.DemoScreen
import com.example.rrmobile.compose.shop.components.ShopImage
import com.example.rrmobile.compose.shop.data.DemoImages
import com.example.rrmobile.compose.shop.data.ShopData
import kotlin.math.roundToInt

private const val RowCount = 1000
private const val GroupSize = 50

/** The five kinds of row in the long list. Each kind is its own content type, so rows are reused. */
private enum class RowKind { Plain, TwoLine, Photo, Card, Toggle }

/**
 * SCR-01 on a screen of its own: a LazyColumn of 1,000 rows of five kinds, in groups of 50 with
 * sticky headers, with content padding, and with a switch that reverses the layout.
 */
@Composable
fun LongListScreen(
    onBack: () -> Unit,
    onOpenSettings: () -> Unit,
) {
    var reversed by rememberSaveable { mutableStateOf(false) }
    val listState = rememberLazyListState()
    // Rows that scroll away are disposed, so what the user turned on is kept outside the rows.
    val turnedOn = remember { mutableStateMapOf<Int, Boolean>() }
    val firstVisible by remember { derivedStateOf { listState.firstVisibleItemIndex } }

    DemoScreen(title = "LazyColumn", onBack = onBack, onOpenSettings = onOpenSettings) { padding ->
        Column(modifier = Modifier.fillMaxSize().padding(top = padding.calculateTopPadding())) {
            Row(
                modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                FilterChip(
                    selected = reversed,
                    onClick = { reversed = !reversed },
                    label = { Text(text = "Reverse layout") },
                    modifier = Modifier.testTag("SCR-01-reverse"),
                )
                Spacer(Modifier.weight(1f))
                Text(
                    text = "First visible item: $firstVisible",
                    style = MaterialTheme.typography.labelMedium,
                    modifier = Modifier.testTag("SCR-01-position"),
                )
            }
            LazyColumn(
                modifier = Modifier.fillMaxSize().testTag("SCR-01-list"),
                state = listState,
                // The bottom padding keeps the last row clear of the navigation bar, and the list
                // still draws behind the bar while it scrolls.
                contentPadding = PaddingValues(
                    start = 16.dp,
                    end = 16.dp,
                    top = 8.dp,
                    bottom = 16.dp + padding.calculateBottomPadding(),
                ),
                reverseLayout = reversed,
                verticalArrangement = Arrangement.spacedBy(4.dp),
            ) {
                for (group in 0 until RowCount / GroupSize) {
                    val first = group * GroupSize + 1
                    stickyHeader(key = "header-$group", contentType = "header") {
                        Text(
                            text = "Rows $first to ${first + GroupSize - 1}",
                            style = MaterialTheme.typography.labelLarge,
                            modifier = Modifier
                                .fillMaxWidth()
                                .background(MaterialTheme.colorScheme.surfaceContainerHigh, MaterialTheme.shapes.small)
                                .padding(horizontal = 12.dp, vertical = 8.dp)
                                .testTag("SCR-01-header-$first"),
                        )
                    }
                    items(
                        items = (first until first + GroupSize).toList(),
                        key = { it },
                        contentType = { RowKind.entries[it % RowKind.entries.size] },
                    ) { number ->
                        LongListRow(
                            number = number,
                            checked = turnedOn[number] == true,
                            onCheckedChange = { turnedOn[number] = it },
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun LongListRow(
    number: Int,
    checked: Boolean,
    onCheckedChange: (Boolean) -> Unit,
) {
    val tag = Modifier.testTag("SCR-01-row-$number")
    when (RowKind.entries[number % RowKind.entries.size]) {
        RowKind.Plain -> ListItem(modifier = tag) { Text(text = "Row $number") }

        RowKind.TwoLine -> ListItem(
            modifier = tag,
            leadingContent = { Block(label = "${number % 100}", tone = number, modifier = Modifier.size(40.dp)) },
            supportingContent = { Text(text = "A row with a leading block and a second line") },
        ) {
            Text(text = "Row $number")
        }

        RowKind.Photo -> {
            val product = ShopData.products[number % ShopData.products.size]
            ListItem(
                modifier = tag,
                leadingContent = {
                    ShopImage(
                        url = DemoImages.product(product.number),
                        contentDescription = null,
                        modifier = Modifier.size(56.dp).clip(MaterialTheme.shapes.small),
                        contentScale = ContentScale.Crop,
                        imagePadding = 0.dp,
                    )
                },
                supportingContent = { Text(text = product.brand) },
            ) {
                Text(text = "Row $number: ${product.name}")
            }
        }

        RowKind.Card -> OutlinedCard(modifier = tag.fillMaxWidth()) {
            Row(
                modifier = Modifier.padding(start = 16.dp, end = 8.dp, top = 4.dp, bottom = 4.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Text(text = "Row $number: a card", modifier = Modifier.weight(1f))
                TextButton(onClick = {}) { Text(text = "Open") }
            }
        }

        RowKind.Toggle -> ListItem(
            modifier = tag,
            trailingContent = { Switch(checked = checked, onCheckedChange = onCheckedChange) },
        ) {
            Text(text = "Row $number: a switch")
        }
    }
}

/**
 * SCR-07 on a screen of its own: nested scrolling. A drag on the list first collapses the large
 * top bar (Material's own scroll behavior), then shrinks the banner (a NestedScrollConnection
 * written here), and only then moves the list.
 */
@Composable
fun CollapsingBarScreen(
    onBack: () -> Unit,
    onOpenSettings: () -> Unit,
) {
    val scrollBehavior = TopAppBarDefaults.exitUntilCollapsedScrollBehavior()
    val bannerMax = with(LocalDensity.current) { 96.dp.toPx() }
    var bannerHeight by remember { mutableFloatStateOf(bannerMax) }
    val bannerConnection = remember(bannerMax) {
        object : NestedScrollConnection {
            // Before the list scrolls up, the banner takes what it can to shrink.
            override fun onPreScroll(available: Offset, source: NestedScrollSource): Offset {
                if (available.y >= 0f) return Offset.Zero
                val target = (bannerHeight + available.y).coerceIn(0f, bannerMax)
                val used = target - bannerHeight
                bannerHeight = target
                return Offset(x = 0f, y = used)
            }

            // After the list has scrolled down as far as it goes, the rest opens the banner again.
            override fun onPostScroll(consumed: Offset, available: Offset, source: NestedScrollSource): Offset {
                if (available.y <= 0f) return Offset.Zero
                val target = (bannerHeight + available.y).coerceIn(0f, bannerMax)
                val used = target - bannerHeight
                bannerHeight = target
                return Offset(x = 0f, y = used)
            }
        }
    }

    Scaffold(
        modifier = Modifier.nestedScroll(scrollBehavior.nestedScrollConnection),
        topBar = {
            LargeTopAppBar(
                title = { Text(text = "Nested scroll") },
                navigationIcon = {
                    IconButton(onClick = onBack) {
                        Icon(painter = painterResource(R.drawable.ic_arrow_back), contentDescription = "Back")
                    }
                },
                actions = {
                    IconButton(onClick = onOpenSettings) {
                        Icon(painter = painterResource(R.drawable.ic_tune), contentDescription = "Settings and SDK panel")
                    }
                },
                scrollBehavior = scrollBehavior,
                modifier = Modifier.testTag("SCR-07-bar"),
            )
        },
        containerColor = MaterialTheme.colorScheme.background,
    ) { padding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(top = padding.calculateTopPadding())
                .nestedScroll(bannerConnection),
        ) {
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .clipToBounds()
                    // The height is read while laying out, so a scroll does not recompose the screen.
                    .layout { measurable, constraints ->
                        val height = bannerHeight.roundToInt()
                        val placeable = measurable.measure(constraints.copy(minHeight = 0, maxHeight = bannerMax.roundToInt()))
                        layout(placeable.width, height) { placeable.place(x = 0, y = height - placeable.height) }
                    }
                    .background(MaterialTheme.colorScheme.tertiaryContainer)
                    .testTag("SCR-07-banner"),
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    text = "A banner. It shrinks before the list moves",
                    color = MaterialTheme.colorScheme.onTertiaryContainer,
                    modifier = Modifier.fillMaxWidth().padding(horizontal = 24.dp, vertical = 36.dp),
                )
            }
            LazyColumn(
                modifier = Modifier.fillMaxSize().testTag("SCR-07-list"),
                contentPadding = PaddingValues(bottom = padding.calculateBottomPadding()),
            ) {
                items(count = 60, key = { it }) { index ->
                    ListItem(supportingContent = { Text(text = "Drag the list up and down") }) {
                        Text(text = "Row ${index + 1}")
                    }
                }
            }
        }
    }
}

/** A row of a demo list: a colored square and one line of text. */
@Composable
internal fun DemoRow(text: String, modifier: Modifier = Modifier, tone: Int = 0) {
    Row(
        modifier = modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 10.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Block(label = "", tone = tone, modifier = Modifier.size(28.dp))
        Spacer(Modifier.width(16.dp))
        Text(text = text, style = MaterialTheme.typography.bodyLarge)
    }
}
