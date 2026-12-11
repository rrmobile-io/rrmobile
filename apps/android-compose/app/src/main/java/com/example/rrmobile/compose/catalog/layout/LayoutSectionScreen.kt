package com.example.rrmobile.compose.catalog.layout

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ContextualFlowColumn
import androidx.compose.foundation.layout.ContextualFlowColumnOverflow
import androidx.compose.foundation.layout.ContextualFlowRow
import androidx.compose.foundation.layout.ContextualFlowRowOverflow
import androidx.compose.foundation.layout.FlexBox
import androidx.compose.foundation.layout.FlexDirection
import androidx.compose.foundation.layout.FlexJustifyContent
import androidx.compose.foundation.layout.FlexWrap
import androidx.compose.foundation.layout.FlowColumn
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Grid
import androidx.compose.foundation.layout.GridTrackSize
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.material3.AssistChip
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.catalog.components.Block
import com.example.rrmobile.compose.catalog.components.Caption
import com.example.rrmobile.compose.catalog.components.ChoiceChips
import com.example.rrmobile.compose.catalog.components.Element
import com.example.rrmobile.compose.catalog.components.SectionPage
import com.example.rrmobile.compose.catalog.components.outlined
import kotlin.math.roundToInt

/**
 * Catalog section LAY: the layouts and the modifiers that size and place things. Rows LAY-01 to
 * LAY-15. The modifier rows (LAY-09 to LAY-12, LAY-14) are in LayoutModifiers.kt, and the window
 * insets screen and the ConstraintLayout row (LAY-13, LAY-15) are in InsetsAndConstraints.kt.
 *
 * @param onOpenInsets opens the window insets screen, which needs the whole window
 */
@Composable
fun LayoutSectionScreen(
    onBack: () -> Unit,
    onOpenSettings: () -> Unit,
    onOpenInsets: () -> Unit,
) {
    SectionPage(title = "Layout", tag = "LAY", onBack = onBack, onOpenSettings = onOpenSettings) {
        Boxes()
        HorizontalDivider()
        Constraints()
        HorizontalDivider()
        ColumnsAndRows()
        HorizontalDivider()
        Flows()
        HorizontalDivider()
        ContextualFlows()
        HorizontalDivider()
        FlexBoxes()
        HorizontalDivider()
        Grids()
        HorizontalDivider()
        Spacers()
        HorizontalDivider()
        CustomLayouts()
        HorizontalDivider()
        SizeModifiers()
        HorizontalDivider()
        PositionModifiers()
        HorizontalDivider()
        Visibility()
        HorizontalDivider()
        WindowInsetsRow(onOpenInsets = onOpenInsets)
        HorizontalDivider()
        LayoutDirections()
        HorizontalDivider()
        ConstraintScreen()
    }
}

@Composable
private fun Boxes() {
    Element(id = "LAY-01", title = "Box") {
        val alignments = listOf(
            "TopStart" to Alignment.TopStart,
            "TopCenter" to Alignment.TopCenter,
            "TopEnd" to Alignment.TopEnd,
            "CenterStart" to Alignment.CenterStart,
            "Center" to Alignment.Center,
            "CenterEnd" to Alignment.CenterEnd,
            "BottomStart" to Alignment.BottomStart,
            "BottomCenter" to Alignment.BottomCenter,
            "BottomEnd" to Alignment.BottomEnd,
        )
        Caption(text = "Nine children, each with its own alignment")
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(152.dp)
                .outlined()
                .padding(8.dp)
                .testTag("LAY-01-alignments"),
        ) {
            alignments.forEachIndexed { index, (name, alignment) ->
                Block(label = name, tone = index, modifier = Modifier.align(alignment))
            }
        }

        Caption(text = "Children overlap. The last one is drawn on top")
        Box(modifier = Modifier.testTag("LAY-01-overlap")) {
            Block(label = "1", tone = 0, modifier = Modifier.size(88.dp))
            Block(label = "2", tone = 1, modifier = Modifier.padding(start = 36.dp, top = 28.dp).size(88.dp))
            Block(label = "3", tone = 3, modifier = Modifier.padding(start = 72.dp, top = 56.dp).size(88.dp))
        }

        Caption(text = "matchParentSize. The background takes its size from the text")
        Box(modifier = Modifier.testTag("LAY-01-match")) {
            Box(
                modifier = Modifier
                    .matchParentSize()
                    .background(MaterialTheme.colorScheme.tertiaryContainer, MaterialTheme.shapes.small),
            )
            Text(
                text = "The box is as big as this text",
                modifier = Modifier.padding(horizontal = 16.dp, vertical = 12.dp),
                color = MaterialTheme.colorScheme.onTertiaryContainer,
            )
        }
    }
}

@Composable
private fun Constraints() {
    Element(
        id = "LAY-02",
        title = "BoxWithConstraints",
        note = "The content reads the space it is given and picks a layout: side by side when there is room, stacked when not.",
    ) {
        var width by rememberSaveable { mutableIntStateOf(2) }
        ChoiceChips(
            options = listOf("140 dp", "220 dp", "Full width"),
            selected = width,
            onSelect = { width = it },
            tag = "LAY-02-width",
        )
        val size = when (width) {
            0 -> Modifier.width(140.dp)
            1 -> Modifier.width(220.dp)
            else -> Modifier.fillMaxWidth()
        }
        BoxWithConstraints(
            modifier = size
                .outlined()
                .padding(12.dp)
                .testTag("LAY-02-box"),
        ) {
            val available = maxWidth
            val sideBySide = available >= 180.dp
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(
                    text = "maxWidth = ${available.value.roundToInt()} dp",
                    style = MaterialTheme.typography.labelMedium,
                    modifier = Modifier.testTag("LAY-02-max-width"),
                )
                if (sideBySide) {
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        Block(label = "Photo", modifier = Modifier.size(56.dp))
                        Block(label = "Text beside it", tone = 1, modifier = Modifier.height(56.dp).weight(1f))
                    }
                } else {
                    Block(label = "Photo", modifier = Modifier.fillMaxWidth().height(56.dp))
                    Block(label = "Text below it", tone = 1, modifier = Modifier.fillMaxWidth())
                }
            }
        }
    }
}

@Composable
private fun ColumnsAndRows() {
    Element(id = "LAY-03", title = "Column, Row") {
        val horizontal = listOf(
            "Start" to Arrangement.Start,
            "Center" to Arrangement.Center,
            "End" to Arrangement.End,
            "SpaceBetween" to Arrangement.SpaceBetween,
            "SpaceAround" to Arrangement.SpaceAround,
            "SpaceEvenly" to Arrangement.SpaceEvenly,
            "spacedBy(12.dp)" to Arrangement.spacedBy(12.dp),
        )
        Caption(text = "Row: horizontal arrangements")
        Column(
            modifier = Modifier.testTag("LAY-03-arrangements"),
            verticalArrangement = Arrangement.spacedBy(6.dp),
        ) {
            horizontal.forEach { (name, arrangement) ->
                Row(
                    modifier = Modifier.fillMaxWidth().outlined().padding(4.dp),
                    horizontalArrangement = arrangement,
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Block(label = name, tone = 0, modifier = Modifier.height(28.dp))
                    Block(label = "2", tone = 1, modifier = Modifier.size(28.dp))
                    Block(label = "3", tone = 3, modifier = Modifier.size(28.dp))
                }
            }
        }

        Caption(text = "Row: each child picks its vertical alignment")
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .height(80.dp)
                .outlined()
                .padding(4.dp)
                .testTag("LAY-03-alignment"),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            Block(label = "Top", tone = 0, modifier = Modifier.align(Alignment.Top))
            Block(label = "CenterVertically", tone = 1, modifier = Modifier.align(Alignment.CenterVertically))
            Block(label = "Bottom", tone = 3, modifier = Modifier.align(Alignment.Bottom))
        }

        Caption(text = "Row: weight 1, weight 2, and a fixed 64 dp")
        Row(
            modifier = Modifier.fillMaxWidth().testTag("LAY-03-weight"),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            Block(label = "1", tone = 0, modifier = Modifier.weight(1f).height(40.dp))
            Block(label = "2", tone = 1, modifier = Modifier.weight(2f).height(40.dp))
            Block(label = "64 dp", tone = 3, modifier = Modifier.width(64.dp).height(40.dp))
        }

        Caption(text = "Column: Top with Start, Center with CenterHorizontally, SpaceBetween with End")
        Row(
            modifier = Modifier.fillMaxWidth().height(148.dp).testTag("LAY-03-columns"),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            val columns = listOf(
                Arrangement.Top to Alignment.Start,
                Arrangement.Center to Alignment.CenterHorizontally,
                Arrangement.SpaceBetween to Alignment.End,
            )
            columns.forEach { (arrangement, alignment) ->
                Column(
                    modifier = Modifier.weight(1f).fillMaxSize().outlined().padding(4.dp),
                    verticalArrangement = arrangement,
                    horizontalAlignment = alignment,
                ) {
                    Block(label = "1", tone = 0, modifier = Modifier.size(width = 48.dp, height = 28.dp))
                    Block(label = "2", tone = 1, modifier = Modifier.size(width = 64.dp, height = 28.dp))
                    Block(label = "3", tone = 3, modifier = Modifier.size(width = 40.dp, height = 28.dp))
                }
            }
        }
    }
}

private val FlowWords = listOf(
    "Linen", "Cotton poplin", "Wool", "Silk", "Denim", "Corduroy", "Jersey", "Cashmere blend", "Twill", "Velvet",
)

@Composable
private fun Flows() {
    Element(id = "LAY-04", title = "FlowRow, FlowColumn") {
        Caption(text = "FlowRow: children wrap to the next line")
        FlowRow(
            modifier = Modifier.fillMaxWidth().testTag("LAY-04-row"),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            FlowWords.forEachIndexed { index, word ->
                Block(label = word, tone = index, modifier = Modifier.height(32.dp))
            }
        }

        Caption(text = "FlowRow: three in each row, sharing the width by weight")
        FlowRow(
            modifier = Modifier.fillMaxWidth().testTag("LAY-04-row-weights"),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp),
            maxItemsInEachRow = 3,
        ) {
            repeat(7) { index ->
                Block(label = "${index + 1}", tone = index, modifier = Modifier.weight(1f).height(32.dp))
            }
        }

        Caption(text = "FlowColumn: children wrap to the next column")
        FlowColumn(
            modifier = Modifier.height(128.dp).testTag("LAY-04-column"),
            verticalArrangement = Arrangement.spacedBy(8.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            repeat(8) { index ->
                Block(label = "Item ${index + 1}", tone = index, modifier = Modifier.size(width = 72.dp, height = 36.dp))
            }
        }
    }
}

// Deprecated in foundation 1.13: "ContextualFlowLayouts are no longer maintained". The catalog
// keeps deprecated layouts on purpose, because apps in the wild still use them.
@Suppress("DEPRECATION")
@Composable
private fun ContextualFlows() {
    Element(
        id = "LAY-05",
        title = "ContextualFlowRow, ContextualFlowColumn",
        note = "Deprecated: the library no longer maintains them. They compose only the items that fit, " +
            "and an indicator stands in for the rest.",
    ) {
        val total = 40
        var maxLines by rememberSaveable { mutableIntStateOf(2) }

        Caption(text = "ContextualFlowRow: 40 items, two lines at first")
        ContextualFlowRow(
            itemCount = total,
            modifier = Modifier.fillMaxWidth().testTag("LAY-05-row"),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp),
            itemVerticalAlignment = Alignment.CenterVertically,
            maxLines = maxLines,
            overflow = ContextualFlowRowOverflow.expandOrCollapseIndicator(
                expandIndicator = {
                    AssistChip(
                        onClick = { maxLines += 2 },
                        label = { Text(text = "Show more (${totalItemCount - shownItemCount})") },
                        modifier = Modifier.testTag("LAY-05-more"),
                    )
                },
                collapseIndicator = {
                    AssistChip(
                        onClick = { maxLines = 2 },
                        label = { Text(text = "Show less") },
                        modifier = Modifier.testTag("LAY-05-less"),
                    )
                },
                minRowsToShowCollapse = 3,
            ),
        ) { index ->
            Block(label = "Item ${index + 1}", tone = index, modifier = Modifier.height(32.dp))
        }

        Caption(text = "ContextualFlowColumn: 30 items, three columns, then a count of the rest")
        ContextualFlowColumn(
            itemCount = 30,
            modifier = Modifier.height(128.dp).testTag("LAY-05-column"),
            verticalArrangement = Arrangement.spacedBy(8.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            maxLines = 3,
            overflow = ContextualFlowColumnOverflow.expandIndicator {
                Block(
                    label = "+${totalItemCount - shownItemCount}",
                    tone = 3,
                    modifier = Modifier.size(width = 72.dp, height = 36.dp),
                )
            },
        ) { index ->
            Block(label = "Item ${index + 1}", tone = index, modifier = Modifier.size(width = 72.dp, height = 36.dp))
        }
    }
}

@Composable
private fun FlexBoxes() {
    Element(
        id = "LAY-06",
        title = "FlexBox",
        note = "A layout that follows the CSS flexible box model.",
    ) {
        Caption(text = "grow: a fixed child, then grow 1 and grow 2 share what is left")
        FlexBox(
            modifier = Modifier.fillMaxWidth().testTag("LAY-06-grow"),
            config = {
                direction(FlexDirection.Row)
                gap(8.dp)
            },
        ) {
            Block(label = "64 dp", tone = 3, modifier = Modifier.size(width = 64.dp, height = 40.dp))
            Block(label = "grow 1", tone = 0, modifier = Modifier.height(40.dp).flex { grow(1f) })
            Block(label = "grow 2", tone = 1, modifier = Modifier.height(40.dp).flex { grow(2f) })
        }

        Caption(text = "shrink: the children want 120, 160 and 160 dp. Only shrink 1 and shrink 2 give way")
        FlexBox(
            modifier = Modifier.fillMaxWidth().testTag("LAY-06-shrink"),
            config = {
                direction(FlexDirection.Row)
                wrap(FlexWrap.NoWrap)
                gap(8.dp)
            },
        ) {
            Block(
                label = "shrink 0",
                tone = 3,
                modifier = Modifier.height(40.dp).flex { basis(120.dp); shrink(0f) },
            )
            Block(
                label = "shrink 1",
                tone = 0,
                modifier = Modifier.height(40.dp).flex { basis(160.dp); shrink(1f) },
            )
            Block(
                label = "shrink 2",
                tone = 1,
                modifier = Modifier.height(40.dp).flex { basis(160.dp); shrink(2f) },
            )
        }

        Caption(text = "wrap: children move to the next line, with a gap of 8 dp")
        FlexBox(
            modifier = Modifier.fillMaxWidth().testTag("LAY-06-wrap"),
            config = {
                direction(FlexDirection.Row)
                wrap(FlexWrap.Wrap)
                gap(8.dp)
            },
        ) {
            repeat(7) { index ->
                Block(label = "${index + 1}", tone = index, modifier = Modifier.size(width = 80.dp, height = 36.dp))
            }
        }

        Caption(text = "justifyContent: SpaceBetween")
        FlexBox(
            modifier = Modifier.fillMaxWidth().outlined().padding(4.dp).testTag("LAY-06-justify"),
            config = {
                direction(FlexDirection.Row)
                justifyContent(FlexJustifyContent.SpaceBetween)
            },
        ) {
            repeat(3) { index ->
                Block(label = "${index + 1}", tone = index, modifier = Modifier.size(width = 56.dp, height = 32.dp))
            }
        }
    }
}

@Composable
private fun Grids() {
    Element(
        id = "LAY-07",
        title = "Grid",
        note = "A layout with rows and columns that follows CSS grid. It is not a lazy grid: it composes every child.",
    ) {
        Caption(text = "Tracks: an 88 dp column and a 1 fr column; an auto row, a 1 fr row and a 40 dp row")
        Grid(
            config = {
                column(88.dp)
                column(1.fr)
                row(GridTrackSize.Auto)
                row(1.fr)
                row(40.dp)
                gap(8.dp)
            },
            modifier = Modifier.fillMaxWidth().height(200.dp).testTag("LAY-07-tracks"),
        ) {
            Block(
                label = "Header: spans two columns",
                tone = 3,
                modifier = Modifier.gridItem(row = 1, column = 1, columnSpan = 2).fillMaxWidth().height(36.dp),
            )
            Block(label = "Side", tone = 0, modifier = Modifier.gridItem(row = 2, column = 1).fillMaxSize())
            Block(label = "Main", tone = 1, modifier = Modifier.gridItem(row = 2, column = 2).fillMaxSize())
            Block(
                label = "Footer: spans two columns",
                tone = 2,
                modifier = Modifier.gridItem(row = 3, columnSpan = 2).fillMaxSize(),
            )
        }

        Caption(text = "Three equal columns, children placed in order. One spans two columns, one spans two rows")
        Grid(
            config = {
                repeat(3) { column(1.fr) }
                gap(8.dp)
            },
            modifier = Modifier.fillMaxWidth().testTag("LAY-07-spans"),
        ) {
            Block(label = "1", tone = 0, modifier = Modifier.fillMaxWidth().height(40.dp))
            Block(
                label = "2: two columns",
                tone = 1,
                modifier = Modifier.gridItem(columnSpan = 2).fillMaxWidth().height(40.dp),
            )
            Block(
                label = "3: two rows",
                tone = 3,
                modifier = Modifier.gridItem(rowSpan = 2).fillMaxWidth().height(88.dp),
            )
            Block(label = "4", tone = 2, modifier = Modifier.fillMaxWidth().height(40.dp))
            Block(label = "5", tone = 0, modifier = Modifier.fillMaxWidth().height(40.dp))
            Block(label = "6", tone = 1, modifier = Modifier.fillMaxWidth().height(40.dp))
            Block(label = "7", tone = 2, modifier = Modifier.fillMaxWidth().height(40.dp))
        }
    }
}

@Composable
private fun Spacers() {
    Element(id = "LAY-08", title = "Spacer") {
        Caption(text = "A 24 dp spacer, then a spacer with weight 1 that takes the rest of the row")
        Row(
            modifier = Modifier.fillMaxWidth().outlined().padding(4.dp).testTag("LAY-08-row"),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Block(label = "A", tone = 0, modifier = Modifier.size(36.dp))
            Spacer(Modifier.width(24.dp))
            Block(label = "B", tone = 1, modifier = Modifier.size(36.dp))
            Spacer(Modifier.weight(1f))
            Block(label = "C", tone = 3, modifier = Modifier.size(36.dp))
        }

        Caption(text = "A 24 dp spacer between two blocks in a column")
        Column(modifier = Modifier.outlined().padding(4.dp).testTag("LAY-08-column")) {
            Block(label = "A", tone = 0, modifier = Modifier.size(width = 96.dp, height = 28.dp))
            Spacer(Modifier.height(24.dp))
            Block(label = "B", tone = 1, modifier = Modifier.size(width = 96.dp, height = 28.dp))
        }
    }
}
