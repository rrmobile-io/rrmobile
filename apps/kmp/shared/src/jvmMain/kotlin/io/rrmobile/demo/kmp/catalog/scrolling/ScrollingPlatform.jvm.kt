package io.rrmobile.demo.kmp.catalog.scrolling

import androidx.compose.foundation.HorizontalScrollbar
import androidx.compose.foundation.VerticalScrollbar
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.rememberScrollbarAdapter
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.catalog.components.Block
import io.rrmobile.demo.kmp.catalog.components.Caption
import io.rrmobile.demo.kmp.catalog.components.DemoFrame
import io.rrmobile.demo.kmp.catalog.components.DemoList

@Composable
internal actual fun DesktopScrollbarsDemo() {
    Caption(text = "VerticalScrollbar beside a LazyColumn")
    DemoFrame(height = 200.dp) {
        val state = rememberLazyListState()
        // Room at the end for the scrollbar, so it does not lie over the rows.
        DemoList(
            modifier = Modifier
                .fillMaxSize()
                .padding(end = 12.dp)
                .testTag("SCR-K01-list"),
            count = 40,
            state = state,
        )
        VerticalScrollbar(
            adapter = rememberScrollbarAdapter(state),
            modifier = Modifier
                .align(Alignment.CenterEnd)
                .fillMaxHeight()
                .testTag("SCR-K01-vertical"),
        )
    }

    Caption(text = "HorizontalScrollbar under a Row")
    DemoFrame(height = 104.dp) {
        val state = rememberScrollState()
        Row(
            modifier = Modifier
                .horizontalScroll(state)
                .padding(start = 12.dp, top = 12.dp, end = 12.dp, bottom = 20.dp)
                .testTag("SCR-K01-row"),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            repeat(20) { index ->
                Block(label = "${index + 1}", modifier = Modifier.size(72.dp), tone = index)
            }
        }
        HorizontalScrollbar(
            adapter = rememberScrollbarAdapter(state),
            modifier = Modifier
                .align(Alignment.BottomStart)
                .fillMaxWidth()
                .testTag("SCR-K01-horizontal"),
        )
    }
}
