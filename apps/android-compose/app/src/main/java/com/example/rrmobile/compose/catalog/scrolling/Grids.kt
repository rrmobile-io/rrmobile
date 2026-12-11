package com.example.rrmobile.compose.catalog.scrolling

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.GridItemSpan
import androidx.compose.foundation.lazy.grid.LazyHorizontalGrid
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.staggeredgrid.LazyHorizontalStaggeredGrid
import androidx.compose.foundation.lazy.staggeredgrid.LazyVerticalStaggeredGrid
import androidx.compose.foundation.lazy.staggeredgrid.StaggeredGridCells
import androidx.compose.foundation.lazy.staggeredgrid.StaggeredGridItemSpan
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.catalog.components.Block
import com.example.rrmobile.compose.catalog.components.Caption
import com.example.rrmobile.compose.catalog.components.DemoFrame
import com.example.rrmobile.compose.catalog.components.Element

private val GridPadding = PaddingValues(12.dp)
private val GridSpacing = Arrangement.spacedBy(8.dp)

@Composable
internal fun LazyGrids() {
    Element(id = "SCR-04", title = "LazyVerticalGrid, LazyHorizontalGrid") {
        Caption(text = "Three fixed columns. The header spans the line, and cell 4 spans two columns")
        DemoFrame(height = 232.dp) {
            LazyVerticalGrid(
                columns = GridCells.Fixed(3),
                modifier = Modifier.fillMaxSize().testTag("SCR-04-fixed"),
                contentPadding = GridPadding,
                horizontalArrangement = GridSpacing,
                verticalArrangement = GridSpacing,
            ) {
                item(key = "header", span = { GridItemSpan(maxLineSpan) }) {
                    Block(label = "Header: spans the whole line", tone = 3, modifier = Modifier.height(36.dp))
                }
                items(
                    count = 40,
                    key = { it },
                    span = { index -> GridItemSpan(if (index == 3) 2 else 1) },
                ) { index ->
                    Block(label = "${index + 1}", tone = index, modifier = Modifier.height(56.dp))
                }
            }
        }

        Caption(text = "Adaptive columns: as many as fit, each at least 72 dp wide")
        DemoFrame(height = 168.dp) {
            LazyVerticalGrid(
                columns = GridCells.Adaptive(minSize = 72.dp),
                modifier = Modifier.fillMaxSize().testTag("SCR-04-adaptive"),
                contentPadding = GridPadding,
                horizontalArrangement = GridSpacing,
                verticalArrangement = GridSpacing,
            ) {
                items(count = 40, key = { it }) { index ->
                    Block(label = "${index + 1}", tone = index, modifier = Modifier.height(48.dp))
                }
            }
        }

        Caption(text = "LazyHorizontalGrid: two fixed rows that scroll sideways")
        DemoFrame(height = 148.dp) {
            LazyHorizontalGrid(
                rows = GridCells.Fixed(2),
                modifier = Modifier.fillMaxSize().testTag("SCR-04-horizontal"),
                contentPadding = GridPadding,
                horizontalArrangement = GridSpacing,
                verticalArrangement = GridSpacing,
            ) {
                items(count = 40, key = { it }) { index ->
                    Block(label = "${index + 1}", tone = index, modifier = Modifier.width(88.dp))
                }
            }
        }
    }
}

/** A size that differs from cell to cell but is the same on every run. */
private fun unevenSize(index: Int): Int = 48 + (index * 37 % 5) * 20

@Composable
internal fun StaggeredGrids() {
    Element(
        id = "SCR-05",
        title = "LazyVerticalStaggeredGrid, LazyHorizontalStaggeredGrid",
        note = "Cells keep their own length, and each new cell goes to the shortest lane.",
    ) {
        Caption(text = "Two columns of uneven cells. Cell 6 spans the full line")
        DemoFrame(height = 280.dp) {
            LazyVerticalStaggeredGrid(
                columns = StaggeredGridCells.Fixed(2),
                modifier = Modifier.fillMaxSize().testTag("SCR-05-vertical"),
                contentPadding = GridPadding,
                verticalItemSpacing = 8.dp,
                horizontalArrangement = GridSpacing,
            ) {
                items(
                    count = 40,
                    key = { it },
                    span = { index -> if (index == 5) StaggeredGridItemSpan.FullLine else StaggeredGridItemSpan.SingleLane },
                ) { index ->
                    Block(
                        label = if (index == 5) "6: full line" else "${index + 1}",
                        tone = index,
                        modifier = Modifier.fillMaxWidth().height(unevenSize(index).dp),
                    )
                }
            }
        }

        Caption(text = "LazyHorizontalStaggeredGrid: two rows of uneven cells")
        DemoFrame(height = 148.dp) {
            LazyHorizontalStaggeredGrid(
                rows = StaggeredGridCells.Fixed(2),
                modifier = Modifier.fillMaxSize().testTag("SCR-05-horizontal"),
                contentPadding = GridPadding,
                horizontalItemSpacing = 8.dp,
                verticalArrangement = GridSpacing,
            ) {
                items(count = 40, key = { it }) { index ->
                    Block(label = "${index + 1}", tone = index, modifier = Modifier.width(unevenSize(index).dp))
                }
            }
        }
    }
}
