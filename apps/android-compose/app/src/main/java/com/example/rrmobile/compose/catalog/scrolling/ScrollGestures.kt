package com.example.rrmobile.compose.catalog.scrolling

import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.FlingBehavior
import androidx.compose.foundation.gestures.Orientation
import androidx.compose.foundation.gestures.ScrollScope
import androidx.compose.foundation.gestures.ScrollableDefaults
import androidx.compose.foundation.gestures.ScrollableState
import androidx.compose.foundation.gestures.snapping.SnapPosition
import androidx.compose.foundation.gestures.snapping.rememberSnapFlingBehavior
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.rememberOverscrollEffect
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.scrollableArea
import androidx.compose.material3.Icon
import androidx.compose.material3.ListItem
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedCard
import androidx.compose.material3.SwipeToDismissBox
import androidx.compose.material3.SwipeToDismissBoxValue
import androidx.compose.material3.Text
import androidx.compose.material3.nonInteractiveScrollbar
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.material3.rememberSwipeToDismissBoxState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.R
import com.example.rrmobile.compose.catalog.components.Block
import com.example.rrmobile.compose.catalog.components.Caption
import com.example.rrmobile.compose.catalog.components.ChoiceChips
import com.example.rrmobile.compose.catalog.components.DemoFrame
import com.example.rrmobile.compose.catalog.components.DemoRow
import com.example.rrmobile.compose.catalog.components.Element
import kotlin.math.roundToInt
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

@Composable
internal fun PullToRefresh() {
    Element(
        id = "SCR-10",
        title = "PullToRefreshBox",
        note = "Pull the list down from its top. The refresh takes two seconds and adds a row. " +
            "The button does the same without the gesture.",
    ) {
        var refreshes by rememberSaveable { mutableIntStateOf(0) }
        var refreshing by remember { mutableStateOf(false) }
        val scope = rememberCoroutineScope()
        val listState = rememberLazyListState()
        val refresh: () -> Unit = {
            if (!refreshing) {
                refreshing = true
                scope.launch {
                    delay(2000)
                    refreshes += 1
                    // A lazy list stays on the row it was showing, so the new first row would be
                    // added out of sight above it. Ask for the top instead.
                    listState.requestScrollToItem(index = 0)
                    refreshing = false
                }
            }
        }

        OutlinedButton(onClick = refresh, modifier = Modifier.testTag("SCR-10-refresh")) {
            Text(text = "Refresh")
        }
        Spacer(Modifier.height(8.dp))
        DemoFrame(height = 248.dp) {
            PullToRefreshBox(
                isRefreshing = refreshing,
                onRefresh = refresh,
                modifier = Modifier.fillMaxSize().testTag("SCR-10-box"),
            ) {
                LazyColumn(modifier = Modifier.fillMaxSize().testTag("SCR-10-list"), state = listState) {
                    items(count = refreshes, key = { index -> "refresh-${refreshes - index}" }) { index ->
                        DemoRow(text = "Added by refresh ${refreshes - index}", tone = 1)
                    }
                    items(count = 12, key = { it }) { index ->
                        DemoRow(text = "Row ${index + 1}")
                    }
                }
            }
        }
    }
}

private val SwipeRows = listOf("Order 1042", "Order 1043", "Order 1044", "Order 1045")

@Composable
internal fun SwipeToDismiss() {
    Element(
        id = "SCR-11",
        title = "SwipeToDismissBox",
        note = "Swipe a row toward the end to archive it, or toward the start to delete it. " +
            "Either way the row leaves the list.",
    ) {
        var rows by rememberSaveable { mutableStateOf(SwipeRows) }
        var last by rememberSaveable { mutableStateOf("Nothing swiped yet") }

        Column(modifier = Modifier.testTag("SCR-11-list"), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            rows.forEach { row ->
                // Each row keeps its own swipe state, also when a row above it leaves.
                key(row) {
                    val state = rememberSwipeToDismissBoxState()
                    SwipeToDismissBox(
                        state = state,
                        backgroundContent = { SwipeBackground(direction = state.dismissDirection) },
                        modifier = Modifier.testTag("SCR-11-row-${row.takeLast(4)}"),
                        onDismiss = { direction ->
                            val what = if (direction == SwipeToDismissBoxValue.StartToEnd) "archived" else "deleted"
                            last = "$row $what"
                            rows = rows - row
                        },
                    ) {
                        OutlinedCard(modifier = Modifier.fillMaxWidth()) {
                            ListItem(supportingContent = { Text(text = "Swipe either way") }) {
                                Text(text = row)
                            }
                        }
                    }
                }
            }
        }
        Text(
            text = last,
            style = MaterialTheme.typography.labelMedium,
            modifier = Modifier.padding(vertical = 8.dp).testTag("SCR-11-last"),
        )
        OutlinedButton(
            onClick = {
                rows = SwipeRows
                last = "Nothing swiped yet"
            },
            modifier = Modifier.testTag("SCR-11-reset"),
        ) {
            Text(text = "Bring the rows back")
        }
    }
}

/** What shows behind a row while it is swiped: archive on one side, delete on the other. */
@Composable
private fun SwipeBackground(direction: SwipeToDismissBoxValue) {
    val scheme = MaterialTheme.colorScheme
    val archive = direction == SwipeToDismissBoxValue.StartToEnd
    val color = when (direction) {
        SwipeToDismissBoxValue.StartToEnd -> scheme.tertiaryContainer
        SwipeToDismissBoxValue.EndToStart -> scheme.errorContainer
        else -> scheme.surfaceContainer
    }
    Row(
        modifier = Modifier
            .fillMaxSize()
            .background(color = color, shape = MaterialTheme.shapes.medium)
            .padding(horizontal = 20.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = if (archive) Arrangement.Start else Arrangement.End,
    ) {
        if (direction != SwipeToDismissBoxValue.Settled) {
            Icon(
                painter = painterResource(if (archive) R.drawable.ic_check else R.drawable.ic_delete),
                contentDescription = if (archive) "Archive" else "Delete",
                tint = if (archive) scheme.onTertiaryContainer else scheme.onErrorContainer,
            )
        }
    }
}

@Composable
internal fun Scrollbars() {
    Element(
        id = "SCR-12",
        title = "Scrollbar",
        note = "Material 3 1.5.0 has Modifier.nonInteractiveScrollbar only: a thumb that shows where the " +
            "content is and cannot be dragged. It has no interactive scrollbar.",
    ) {
        Caption(text = "A vertical scrollbar that stays visible")
        val listState = rememberLazyListState()
        val listIndicator = listState.scrollIndicatorState
        val listScrollbar = if (listIndicator != null) {
            Modifier.nonInteractiveScrollbar(
                state = listIndicator,
                orientation = Orientation.Vertical,
                isFadeEnabled = false,
            )
        } else {
            Modifier
        }
        DemoFrame(height = 200.dp) {
            LazyColumn(
                modifier = Modifier.fillMaxSize().then(listScrollbar).testTag("SCR-12-vertical"),
                state = listState,
            ) {
                items(count = 60, key = { it }) { index ->
                    DemoRow(text = "Row ${index + 1}", tone = index)
                }
            }
        }

        Caption(text = "A horizontal scrollbar that fades out when the row stops")
        val rowState = rememberScrollState()
        val rowIndicator = rowState.scrollIndicatorState
        val rowScrollbar = if (rowIndicator != null) {
            Modifier.nonInteractiveScrollbar(state = rowIndicator, orientation = Orientation.Horizontal)
        } else {
            Modifier
        }
        Row(
            modifier = Modifier
                .fillMaxWidth()
                // Before horizontalScroll, so the scrollbar stays put while the content moves.
                .then(rowScrollbar)
                .horizontalScroll(rowState)
                .padding(bottom = 12.dp)
                .testTag("SCR-12-horizontal"),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            repeat(20) { index ->
                Block(label = "${index + 1}", tone = index, modifier = Modifier.size(width = 72.dp, height = 48.dp))
            }
        }
    }
}

/** A fling that does nothing: the list stops where the finger lets go. */
private object NoFling : FlingBehavior {
    // Reports no velocity left over, so the page around the list does not fling in its place.
    override suspend fun ScrollScope.performFling(initialVelocity: Float): Float = 0f
}

@Composable
internal fun OverscrollAndFling() {
    Element(
        id = "SCR-13",
        title = "Overscroll and fling",
        note = "Drag the list past either end to see the overscroll effect: a stretch on Android 12 and " +
            "later, a glow before that. Flick the list to fling it.",
    ) {
        var overscroll by rememberSaveable { mutableIntStateOf(0) }
        var fling by rememberSaveable { mutableIntStateOf(0) }
        val listState = rememberLazyListState()

        Caption(text = "Overscroll")
        ChoiceChips(
            options = listOf("Platform effect", "No effect"),
            selected = overscroll,
            onSelect = { overscroll = it },
            tag = "SCR-13-overscroll",
        )
        Caption(text = "Fling")
        ChoiceChips(
            options = listOf("Default", "Snap to a row", "No fling"),
            selected = fling,
            onSelect = { fling = it },
            tag = "SCR-13-fling",
        )
        val flingBehavior = when (fling) {
            1 -> rememberSnapFlingBehavior(lazyListState = listState, snapPosition = SnapPosition.Start)
            2 -> NoFling
            else -> ScrollableDefaults.flingBehavior()
        }
        Spacer(Modifier.height(8.dp))
        DemoFrame(height = 232.dp) {
            LazyColumn(
                modifier = Modifier.fillMaxSize().testTag("SCR-13-list"),
                state = listState,
                flingBehavior = flingBehavior,
                overscrollEffect = if (overscroll == 0) rememberOverscrollEffect() else null,
            ) {
                items(count = 40, key = { it }) { index ->
                    DemoRow(text = "Row ${index + 1}", tone = index)
                }
            }
        }
    }
}

/** How far a scrollable area has moved along one axis, kept between zero and [max]. */
@Stable
private class PanState {
    var value by mutableFloatStateOf(0f)
        private set

    /** The content's length minus the viewport's, set each time the area is measured. */
    var max = 0f

    val scrollable = ScrollableState { delta ->
        val target = (value + delta).coerceIn(0f, max)
        val consumed = target - value
        value = target
        consumed
    }
}

private const val SheetColumns = 10
private const val SheetRows = 16

@Composable
internal fun TwoDirectionScroll() {
    Element(
        id = "SCR-15",
        title = "Modifier.scrollableArea",
        note = "The modifier that verticalScroll and the lazy lists are built on, used twice on one custom " +
            "layout: a sheet of 160 cells that scrolls up and down and sideways.",
    ) {
        val panX = remember { PanState() }
        val panY = remember { PanState() }
        val density = LocalDensity.current

        Text(
            text = with(density) { "Moved ${panX.value.toDp().value.roundToInt()} dp across, ${panY.value.toDp().value.roundToInt()} dp down" },
            style = MaterialTheme.typography.labelMedium,
            modifier = Modifier.padding(bottom = 8.dp).testTag("SCR-15-position"),
        )
        DemoFrame(height = 248.dp) {
            Layout(
                content = {
                    repeat(SheetRows * SheetColumns) { index ->
                        val column = index % SheetColumns
                        val row = index / SheetColumns
                        Block(label = "${'A' + column}${row + 1}", tone = column + row)
                    }
                },
                modifier = Modifier
                    .fillMaxSize()
                    .scrollableArea(state = panY.scrollable, orientation = Orientation.Vertical)
                    .scrollableArea(state = panX.scrollable, orientation = Orientation.Horizontal)
                    .testTag("SCR-15-area"),
            ) { measurables, constraints ->
                val cellWidth = 80.dp.roundToPx()
                val cellHeight = 48.dp.roundToPx()
                val gap = 8.dp.roundToPx()
                val placeables = measurables.map { it.measure(Constraints.fixed(cellWidth, cellHeight)) }
                panX.max = (gap + SheetColumns * (cellWidth + gap) - constraints.maxWidth).coerceAtLeast(0).toFloat()
                panY.max = (gap + SheetRows * (cellHeight + gap) - constraints.maxHeight).coerceAtLeast(0).toFloat()

                layout(constraints.maxWidth, constraints.maxHeight) {
                    val left = panX.value.roundToInt()
                    val top = panY.value.roundToInt()
                    placeables.forEachIndexed { index, placeable ->
                        placeable.placeRelative(
                            x = gap + (index % SheetColumns) * (cellWidth + gap) - left,
                            y = gap + (index / SheetColumns) * (cellHeight + gap) - top,
                        )
                    }
                }
            }
        }
    }
}
