package com.example.rrmobile.compose.catalog.layout

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.absoluteOffset
import androidx.compose.foundation.layout.absolutePadding
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.paddingFromBaseline
import androidx.compose.foundation.layout.requiredSize
import androidx.compose.foundation.layout.requiredWidth
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.visible
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.wrapContentSize
import androidx.compose.foundation.layout.wrapContentWidth
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.layout.SubcomposeLayout
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.constrainHeight
import androidx.compose.ui.unit.constrainWidth
import androidx.compose.ui.unit.dp
import androidx.compose.ui.zIndex
import com.example.rrmobile.compose.R
import com.example.rrmobile.compose.catalog.components.Block
import com.example.rrmobile.compose.catalog.components.Caption
import com.example.rrmobile.compose.catalog.components.Element
import com.example.rrmobile.compose.catalog.components.outlined
import kotlin.math.roundToInt

/** A custom layout: each child starts one step further along than the one above it. */
@Composable
private fun Staircase(
    step: Dp,
    modifier: Modifier = Modifier,
    content: @Composable () -> Unit,
) {
    Layout(content = content, modifier = modifier) { measurables, constraints ->
        val stepPx = step.roundToPx()
        val placeables = measurables.map { it.measure(constraints.copy(minWidth = 0, minHeight = 0)) }
        val width = placeables.indices.maxOfOrNull { index -> index * stepPx + placeables[index].width } ?: 0
        val height = placeables.sumOf { it.height }
        layout(constraints.constrainWidth(width), constraints.constrainHeight(height)) {
            var y = 0
            placeables.forEachIndexed { index, placeable ->
                placeable.placeRelative(x = index * stepPx, y = y)
                y += placeable.height
            }
        }
    }
}

/**
 * Measures [main] first, and only then composes [below], telling it how wide [main] turned out.
 * A plain Layout cannot do this: it has to compose all its children before it measures any.
 */
@Composable
private fun AsWideAsFirst(
    modifier: Modifier = Modifier,
    main: @Composable () -> Unit,
    below: @Composable (width: Dp) -> Unit,
) {
    SubcomposeLayout(modifier = modifier) { constraints ->
        val loose = constraints.copy(minWidth = 0, minHeight = 0)
        val mainPlaceables = subcompose("main", main).map { it.measure(loose) }
        val width = mainPlaceables.maxOfOrNull { it.width } ?: 0
        val mainHeight = mainPlaceables.maxOfOrNull { it.height } ?: 0
        val belowPlaceables = subcompose("below") { below(width.toDp()) }
            .map { it.measure(Constraints.fixedWidth(width)) }
        val gap = 8.dp.roundToPx()
        val height = mainHeight + belowPlaceables.sumOf { gap + it.height }
        layout(width, constraints.constrainHeight(height)) {
            mainPlaceables.forEach { it.placeRelative(x = 0, y = 0) }
            var y = mainHeight
            belowPlaceables.forEach { placeable ->
                placeable.placeRelative(x = 0, y = y + gap)
                y += gap + placeable.height
            }
        }
    }
}

@Composable
internal fun CustomLayouts() {
    Element(id = "LAY-09", title = "Layout, SubcomposeLayout") {
        Caption(text = "A custom Layout: a staircase with a step of 32 dp")
        Staircase(step = 32.dp, modifier = Modifier.testTag("LAY-09-layout")) {
            repeat(4) { index ->
                Block(label = "Step ${index + 1}", tone = index, modifier = Modifier.size(width = 96.dp, height = 32.dp))
            }
        }

        Caption(text = "SubcomposeLayout: the lower block is composed after the upper one is measured")
        AsWideAsFirst(
            modifier = Modifier.testTag("LAY-09-subcompose"),
            main = { Block(label = "This block sets the width", tone = 1, modifier = Modifier.height(40.dp)) },
            below = { width ->
                Block(label = "Told: ${width.value.roundToInt()} dp", tone = 3, modifier = Modifier.height(40.dp))
            },
        )
    }
}

@Composable
internal fun SizeModifiers() {
    Element(id = "LAY-10", title = "Size modifiers") {
        val spacing = Arrangement.spacedBy(8.dp)

        Caption(text = "size(56.dp), size(width = 88.dp, height = 40.dp), width(72.dp), height(56.dp)")
        FlowRow(
            modifier = Modifier.testTag("LAY-10-size"),
            horizontalArrangement = spacing,
            verticalArrangement = spacing,
        ) {
            Block(label = "size", tone = 0, modifier = Modifier.size(56.dp))
            Block(label = "size", tone = 1, modifier = Modifier.size(width = 88.dp, height = 40.dp))
            Block(label = "width", tone = 3, modifier = Modifier.width(72.dp))
            Block(label = "height", tone = 2, modifier = Modifier.height(56.dp))
        }

        Caption(text = "fillMaxWidth(), fillMaxWidth(0.5f)")
        Column(modifier = Modifier.testTag("LAY-10-fill-width"), verticalArrangement = spacing) {
            Block(label = "fillMaxWidth()", tone = 0, modifier = Modifier.fillMaxWidth())
            Block(label = "fillMaxWidth(0.5f)", tone = 1, modifier = Modifier.fillMaxWidth(0.5f))
        }

        Caption(text = "fillMaxHeight() and fillMaxSize() in a row 72 dp tall")
        Row(
            modifier = Modifier.fillMaxWidth().height(72.dp).outlined().padding(4.dp).testTag("LAY-10-fill-height"),
            horizontalArrangement = spacing,
        ) {
            Block(label = "fillMaxHeight()", tone = 0, modifier = Modifier.fillMaxHeight())
            Box(modifier = Modifier.weight(1f)) {
                Block(label = "fillMaxSize()", tone = 1, modifier = Modifier.fillMaxSize())
            }
        }

        Caption(text = "wrapContentWidth(Alignment.End) and wrapContentSize() in a slot larger than the child")
        Column(modifier = Modifier.testTag("LAY-10-wrap"), verticalArrangement = spacing) {
            Box(modifier = Modifier.fillMaxWidth().outlined()) {
                Block(
                    label = "wrapContentWidth(End)",
                    tone = 0,
                    modifier = Modifier.fillMaxWidth().wrapContentWidth(Alignment.End),
                )
            }
            Box(modifier = Modifier.fillMaxWidth().outlined()) {
                Block(
                    label = "wrapContentSize()",
                    tone = 1,
                    modifier = Modifier.fillMaxWidth().height(64.dp).wrapContentSize(),
                )
            }
        }

        Caption(text = "requiredSize(80.dp) in a 48 dp box and requiredWidth(128.dp) in a 72 dp box: the child ignores its parent")
        Row(
            modifier = Modifier.padding(horizontal = 32.dp, vertical = 16.dp).testTag("LAY-10-required"),
            horizontalArrangement = Arrangement.spacedBy(72.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Box(modifier = Modifier.size(48.dp).outlined()) {
                Block(label = "80 dp", tone = 0, modifier = Modifier.requiredSize(80.dp))
            }
            Box(modifier = Modifier.size(width = 72.dp, height = 48.dp).outlined(), contentAlignment = Alignment.Center) {
                Block(label = "128 dp wide", tone = 1, modifier = Modifier.requiredWidth(128.dp))
            }
        }

        Caption(text = "widthIn(min = 96.dp, max = 180.dp) with a short and a long label, and heightIn(min = 48.dp)")
        Column(modifier = Modifier.testTag("LAY-10-in"), verticalArrangement = spacing) {
            Block(label = "Short", tone = 0, modifier = Modifier.widthIn(min = 96.dp, max = 180.dp))
            Block(
                label = "A label that wants more than 180 dp wraps instead",
                tone = 1,
                modifier = Modifier.widthIn(min = 96.dp, max = 180.dp),
            )
            Block(label = "heightIn(min = 48.dp)", tone = 3, modifier = Modifier.heightIn(min = 48.dp))
        }

        Caption(text = "defaultMinSize(minWidth = 120.dp, minHeight = 48.dp)")
        Block(
            label = "Min",
            tone = 2,
            modifier = Modifier.defaultMinSize(minWidth = 120.dp, minHeight = 48.dp).testTag("LAY-10-default-min"),
        )

        Caption(text = "aspectRatio(16f / 9f) from a width of 160 dp, aspectRatio(1f) from a height of 90 dp")
        Row(modifier = Modifier.testTag("LAY-10-aspect"), horizontalArrangement = spacing) {
            Block(label = "16:9", tone = 0, modifier = Modifier.width(160.dp).aspectRatio(16f / 9f))
            Block(label = "1:1", tone = 1, modifier = Modifier.height(90.dp).aspectRatio(1f))
        }
    }
}

@Composable
internal fun PositionModifiers() {
    Element(id = "LAY-11", title = "Position modifiers") {
        val spacing = Arrangement.spacedBy(8.dp)

        Caption(text = "padding(16.dp), padding(horizontal = 24.dp, vertical = 4.dp)")
        Row(modifier = Modifier.testTag("LAY-11-padding"), horizontalArrangement = spacing) {
            Box(modifier = Modifier.outlined()) {
                Block(label = "16 dp", tone = 0, modifier = Modifier.padding(16.dp))
            }
            Box(modifier = Modifier.outlined()) {
                Block(label = "24 and 4 dp", tone = 1, modifier = Modifier.padding(horizontal = 24.dp, vertical = 4.dp))
            }
        }

        Caption(text = "padding(start = 40.dp) follows the layout direction. absolutePadding(left = 40.dp) does not")
        Column(modifier = Modifier.testTag("LAY-11-absolute-padding"), verticalArrangement = spacing) {
            Box(modifier = Modifier.fillMaxWidth().outlined()) {
                Block(label = "padding(start = 40.dp)", tone = 0, modifier = Modifier.padding(start = 40.dp))
            }
            Box(modifier = Modifier.fillMaxWidth().outlined()) {
                Block(label = "absolutePadding(left = 40.dp)", tone = 1, modifier = Modifier.absolutePadding(left = 40.dp))
            }
        }

        Caption(text = "paddingFromBaseline(top = 40.dp, bottom = 16.dp)")
        Text(
            text = "The baseline of this text is 40 dp below the top",
            style = MaterialTheme.typography.bodyMedium,
            modifier = Modifier
                .outlined()
                .padding(horizontal = 12.dp)
                .paddingFromBaseline(top = 40.dp, bottom = 16.dp)
                .testTag("LAY-11-baseline"),
        )

        Caption(text = "offset(x = 24.dp, y = 12.dp) moves the drawing out of its slot. absoluteOffset(x = 24.dp) always moves right")
        Row(
            modifier = Modifier.padding(bottom = 12.dp).testTag("LAY-11-offset"),
            horizontalArrangement = Arrangement.spacedBy(40.dp),
        ) {
            Box(modifier = Modifier.outlined()) {
                Block(
                    label = "offset",
                    tone = 0,
                    modifier = Modifier.offset(x = 24.dp, y = 12.dp).size(width = 96.dp, height = 40.dp),
                )
            }
            Box(modifier = Modifier.outlined()) {
                Block(
                    label = "absoluteOffset",
                    tone = 1,
                    modifier = Modifier.absoluteOffset(x = 24.dp).size(width = 112.dp, height = 40.dp),
                )
            }
        }

        Caption(text = "zIndex(1f): the first child is drawn on top of the two after it")
        Box(modifier = Modifier.testTag("LAY-11-zindex")) {
            Block(label = "1: zIndex 1", tone = 0, modifier = Modifier.zIndex(1f).size(88.dp))
            Block(label = "2", tone = 1, modifier = Modifier.padding(start = 36.dp, top = 28.dp).size(88.dp))
            Block(label = "3", tone = 3, modifier = Modifier.padding(start = 72.dp, top = 56.dp).size(88.dp))
        }
    }
}

@Composable
internal fun Visibility() {
    Element(
        id = "LAY-12",
        title = "Modifier.visible",
        note = "A hidden child is not drawn and takes no taps, but it is still measured and keeps its place.",
    ) {
        var shown by rememberSaveable { mutableStateOf(false) }
        val spacing = Arrangement.spacedBy(8.dp)

        Row(verticalAlignment = Alignment.CenterVertically) {
            Switch(
                checked = shown,
                onCheckedChange = { shown = it },
                modifier = Modifier.testTag("LAY-12-switch"),
            )
            Spacer(Modifier.width(12.dp))
            Text(text = "Show block B")
        }

        Caption(text = "visible(show): while hidden, B keeps its place")
        Row(modifier = Modifier.outlined().padding(4.dp).testTag("LAY-12-visible"), horizontalArrangement = spacing) {
            Block(label = "A", tone = 0, modifier = Modifier.size(56.dp))
            Block(label = "B", tone = 1, modifier = Modifier.visible(shown).size(56.dp).testTag("LAY-12-hidden"))
            Block(label = "C", tone = 3, modifier = Modifier.size(56.dp))
        }

        Caption(text = "if (show): while left out, C moves into the gap")
        Row(modifier = Modifier.outlined().padding(4.dp).testTag("LAY-12-removed"), horizontalArrangement = spacing) {
            Block(label = "A", tone = 0, modifier = Modifier.size(56.dp))
            if (shown) {
                Block(label = "B", tone = 1, modifier = Modifier.size(56.dp))
            }
            Block(label = "C", tone = 3, modifier = Modifier.size(56.dp))
        }
    }
}

/** A small screen with a start and an end, so a change of layout direction shows everywhere. */
@Composable
private fun MiniScreen(modifier: Modifier = Modifier) {
    Column(modifier = modifier.fillMaxWidth().outlined()) {
        Row(
            modifier = Modifier.fillMaxWidth().padding(horizontal = 4.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            IconButton(onClick = {}) {
                Icon(painter = painterResource(R.drawable.ic_arrow_back), contentDescription = "Back")
            }
            Text(text = "Orders", style = MaterialTheme.typography.titleMedium, modifier = Modifier.weight(1f))
            IconButton(onClick = {}) {
                Icon(painter = painterResource(R.drawable.ic_search), contentDescription = "Search")
            }
        }
        HorizontalDivider()
        Row(
            modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 12.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Block(label = "AL", tone = 3, modifier = Modifier.size(40.dp))
            Column(modifier = Modifier.weight(1f).padding(start = 16.dp)) {
                Text(text = "Order 1042", style = MaterialTheme.typography.bodyLarge)
                Text(
                    text = "Two items. Arrives on Friday",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }
            Icon(painter = painterResource(R.drawable.ic_chevron_right), contentDescription = null)
        }
        Row(modifier = Modifier.fillMaxWidth().padding(start = 16.dp, end = 16.dp, bottom = 12.dp)) {
            Block(label = "Start, weight 2", tone = 0, modifier = Modifier.weight(2f).height(28.dp))
            Spacer(Modifier.width(8.dp))
            Block(label = "End", tone = 1, modifier = Modifier.weight(1f).height(28.dp))
        }
    }
}

@Composable
internal fun LayoutDirections() {
    Element(
        id = "LAY-14",
        title = "Layout direction",
        note = "The same small screen twice: forced left-to-right, then forced right-to-left. Start and end " +
            "swap, and the arrows turn around. The settings sheet turns the whole app.",
    ) {
        Caption(text = "LayoutDirection.Ltr")
        CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
            MiniScreen(modifier = Modifier.testTag("LAY-14-ltr"))
        }
        Caption(text = "LayoutDirection.Rtl")
        CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Rtl) {
            MiniScreen(modifier = Modifier.testTag("LAY-14-rtl"))
        }
    }
}
