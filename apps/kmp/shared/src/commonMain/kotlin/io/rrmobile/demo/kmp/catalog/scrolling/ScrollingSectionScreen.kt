package io.rrmobile.demo.kmp.catalog.scrolling

import io.rrmobile.demo.kmp.resources.*
import androidx.compose.foundation.gestures.animateScrollBy
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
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
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import org.jetbrains.compose.resources.painterResource
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.catalog.components.Block
import io.rrmobile.demo.kmp.catalog.components.Caption
import io.rrmobile.demo.kmp.catalog.components.DemoFrame
import io.rrmobile.demo.kmp.catalog.components.DemoRow
import io.rrmobile.demo.kmp.catalog.components.Element
import io.rrmobile.demo.kmp.catalog.components.OpenDemoButton
import io.rrmobile.demo.kmp.catalog.components.SectionPage
import io.rrmobile.demo.kmp.catalog.components.TargetNotice
import io.rrmobile.demo.kmp.platform.Target
import io.rrmobile.demo.kmp.platform.currentTarget
import kotlinx.coroutines.launch

/**
 * Catalog section SCR: lists, grids, pagers and everything else that scrolls. Rows SCR-01 to
 * SCR-15, and SCR-K01, which only desktop has. The lists inside the page have a fixed height; a drag on one scrolls that list, and a
 * drag anywhere else scrolls the page.
 *
 * The grids (SCR-04, SCR-05) are in Grids.kt, the pagers and carousels (SCR-08, SCR-09) in
 * PagersAndCarousels.kt, the gesture rows (SCR-10 to SCR-13, SCR-15) in ScrollGestures.kt, and the
 * two rows that need the whole window (SCR-01, SCR-07) in LongListScreens.kt.
 */
@Composable
fun ScrollingSectionScreen(
    onBack: () -> Unit,
    onOpenSettings: () -> Unit,
    onOpenLongList: () -> Unit,
    onOpenCollapsingBar: () -> Unit,
) {
    SectionPage(title = "Lists and scrolling", tag = "SCR", onBack = onBack, onOpenSettings = onOpenSettings) {
        LongList(onOpen = onOpenLongList)
        HorizontalDivider()
        ItemChanges()
        HorizontalDivider()
        RowsInAList()
        HorizontalDivider()
        LazyGrids()
        HorizontalDivider()
        StaggeredGrids()
        HorizontalDivider()
        ScrollModifiers()
        HorizontalDivider()
        NestedScroll(onOpen = onOpenCollapsingBar)
        HorizontalDivider()
        Pagers()
        HorizontalDivider()
        Carousels()
        HorizontalDivider()
        PullToRefresh()
        HorizontalDivider()
        SwipeToDismiss()
        HorizontalDivider()
        Scrollbars()
        HorizontalDivider()
        OverscrollAndFling()
        HorizontalDivider()
        ProgrammaticScroll()
        HorizontalDivider()
        TwoDirectionScroll()
        HorizontalDivider()
        DesktopScrollbars()
    }
}

@Composable
private fun DesktopScrollbars() {
    Element(
        id = "SCR-K01",
        title = "VerticalScrollbar, HorizontalScrollbar",
        note = "Desktop's scrollbars: a track and a thumb beside what scrolls, for a mouse to drag. " +
            "They are elements of their own, laid out next to the list, not drawn by the list.",
    ) {
        if (currentTarget == Target.Desktop) {
            DesktopScrollbarsDemo()
        } else {
            TargetNotice(what = "VerticalScrollbar and HorizontalScrollbar", why = "are in Compose for desktop only")
        }
    }
}

@Composable
private fun LongList(onOpen: () -> Unit) {
    Element(
        id = "SCR-01",
        title = "LazyColumn",
        note = "1,000 rows of five kinds in groups of 50, with sticky headers and content padding. " +
            "A chip reverses the layout. Only the rows on screen exist at any time.",
    ) {
        OpenDemoButton(text = "Open the list of 1,000 rows", tag = "SCR-01-open", onClick = onOpen)
    }
}

@Composable
private fun ItemChanges() {
    Element(
        id = "SCR-02",
        title = "Item changes",
        note = "Every row has a key and animateItem, so rows fade in, fade out and slide to their new place.",
    ) {
        var items by remember { mutableStateOf(listOf(1, 2, 3, 4)) }
        var next by remember { mutableIntStateOf(5) }

        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            OutlinedButton(
                onClick = {
                    items = listOf(next) + items
                    next += 1
                },
                modifier = Modifier.testTag("SCR-02-add"),
            ) {
                Text(text = "Add")
            }
            OutlinedButton(
                onClick = { items = items.shuffled() },
                modifier = Modifier.testTag("SCR-02-shuffle"),
            ) {
                Text(text = "Shuffle")
            }
            OutlinedButton(
                onClick = {
                    items = listOf(1, 2, 3, 4)
                    next = 5
                },
                modifier = Modifier.testTag("SCR-02-reset"),
            ) {
                Text(text = "Reset")
            }
        }
        Spacer(Modifier.height(8.dp))
        DemoFrame(height = 264.dp) {
            LazyColumn(modifier = Modifier.fillMaxSize().testTag("SCR-02-list")) {
                items(items = items, key = { it }) { number ->
                    Row(
                        modifier = Modifier.animateItem().testTag("SCR-02-item-$number"),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        DemoRow(text = "Item $number", tone = number, modifier = Modifier.weight(1f))
                        IconButton(onClick = { items = items - number }) {
                            Icon(
                                painter = painterResource(Res.drawable.ic_close),
                                contentDescription = "Remove item $number",
                            )
                        }
                    }
                }
            }
        }
    }
}

private val Shelves = listOf("New in", "Dresses", "Shirts", "Shoes", "Bags", "Jewellery")

@Composable
private fun RowsInAList() {
    Element(
        id = "SCR-03",
        title = "LazyRow inside a vertical list",
        note = "Each shelf scrolls sideways on its own, and the list of shelves scrolls up and down.",
    ) {
        DemoFrame(height = 300.dp) {
            LazyColumn(
                modifier = Modifier.fillMaxSize().testTag("SCR-03-list"),
                contentPadding = PaddingValues(vertical = 12.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                items(items = Shelves, key = { it }) { shelf ->
                    Column {
                        Text(
                            text = shelf,
                            style = MaterialTheme.typography.titleSmall,
                            modifier = Modifier.padding(horizontal = 16.dp),
                        )
                        Spacer(Modifier.height(8.dp))
                        LazyRow(
                            modifier = Modifier.testTag("SCR-03-row-${shelf.lowercase().replace(' ', '-')}"),
                            contentPadding = PaddingValues(horizontal = 16.dp),
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                        ) {
                            items(count = 12, key = { it }) { index ->
                                Block(
                                    label = "$shelf ${index + 1}",
                                    tone = index,
                                    modifier = Modifier.size(width = 112.dp, height = 72.dp),
                                )
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun ScrollModifiers() {
    Element(
        id = "SCR-06",
        title = "verticalScroll, horizontalScroll",
        note = "Not lazy: every child exists, on screen or not.",
    ) {
        Caption(text = "horizontalScroll on a Row of 20 blocks")
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .horizontalScroll(rememberScrollState())
                .testTag("SCR-06-horizontal"),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            repeat(20) { index ->
                Block(label = "${index + 1}", tone = index, modifier = Modifier.size(width = 72.dp, height = 48.dp))
            }
        }

        Caption(text = "verticalScroll on a Column of 30 lines")
        DemoFrame(height = 168.dp) {
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .verticalScroll(rememberScrollState())
                    .padding(horizontal = 16.dp, vertical = 12.dp)
                    .testTag("SCR-06-vertical"),
                verticalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                repeat(30) { index ->
                    Text(text = "Line ${index + 1} of 30")
                }
            }
        }
    }
}

@Composable
private fun NestedScroll(onOpen: () -> Unit) {
    Element(
        id = "SCR-07",
        title = "Nested scroll",
        note = "One drag is shared: it first collapses a large top bar, then shrinks a banner, and only then moves the list.",
    ) {
        OpenDemoButton(text = "Open the collapsing top bar", tag = "SCR-07-open", onClick = onOpen)
    }
}

@Composable
private fun ProgrammaticScroll() {
    Element(
        id = "SCR-14",
        title = "Programmatic scroll",
        note = "The buttons move a list of 1,000 rows. A jump lands at once. An animated scroll passes through the rows on its way.",
    ) {
        val listState = rememberLazyListState()
        val scope = rememberCoroutineScope()
        val firstVisible by remember { derivedStateOf { listState.firstVisibleItemIndex + 1 } }
        val step = with(LocalDensity.current) { 300.dp.toPx() }

        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            OutlinedButton(
                onClick = { scope.launch { listState.scrollToItem(index = 499) } },
                modifier = Modifier.testTag("SCR-14-jump"),
            ) {
                Text(text = "Jump to item 500")
            }
            OutlinedButton(
                onClick = { scope.launch { listState.animateScrollBy(step) } },
                modifier = Modifier.testTag("SCR-14-by"),
            ) {
                Text(text = "Scroll down 300 dp")
            }
            OutlinedButton(
                onClick = { scope.launch { listState.animateScrollToItem(index = 0) } },
                modifier = Modifier.testTag("SCR-14-top"),
            ) {
                Text(text = "Animate to item 1")
            }
        }
        Text(
            text = "First visible: item $firstVisible",
            style = MaterialTheme.typography.labelMedium,
            modifier = Modifier.padding(vertical = 8.dp).testTag("SCR-14-position"),
        )
        DemoFrame(height = 232.dp) {
            LazyColumn(modifier = Modifier.fillMaxSize().testTag("SCR-14-list"), state = listState) {
                items(count = 1000, key = { it }) { index ->
                    DemoRow(text = "Item ${index + 1}", tone = index)
                }
            }
        }
    }
}
