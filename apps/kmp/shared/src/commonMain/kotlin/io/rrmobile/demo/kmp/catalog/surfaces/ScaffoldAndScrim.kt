package io.rrmobile.demo.kmp.catalog.surfaces

import io.rrmobile.demo.kmp.resources.*
import io.rrmobile.demo.kmp.platform.BackHandler
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Button
import androidx.compose.material3.FloatingActionButton
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Scrim
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.testTag
import org.jetbrains.compose.resources.painterResource
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.catalog.components.Caption
import io.rrmobile.demo.kmp.catalog.components.Element
import kotlinx.coroutines.launch

/** Both rows draw in a frame of a fixed height, as wide as the page. */
private fun Modifier.demoFrame(height: Int): Modifier = this
    .fillMaxWidth()
    .height(height.dp)

private val FrameShape = RoundedCornerShape(16.dp)

private val Tabs = listOf(
    "Home" to Res.drawable.ic_home,
    "Search" to Res.drawable.ic_search,
    "Bag" to Res.drawable.ic_shopping_bag,
)

@Composable
internal fun ScaffoldFrame() {
    Element(
        id = "SRF-10",
        title = "Scaffold",
        note = "A whole screen frame inside a box: top bar, content, bottom bar, a floating button and a snackbar slot. " +
            "Tap the floating button to show a snackbar.",
    ) {
        val snackbars = remember { SnackbarHostState() }
        val scope = rememberCoroutineScope()
        var tab by rememberSaveable { mutableIntStateOf(0) }
        var added by rememberSaveable { mutableIntStateOf(0) }
        // The frame is not at the screen edges, so no part of it leaves room for the system bars.
        val noInsets = WindowInsets()

        Scaffold(
            modifier = Modifier
                .demoFrame(height = 440)
                .clip(FrameShape)
                .border(width = 1.dp, color = MaterialTheme.colorScheme.outlineVariant, shape = FrameShape)
                .testTag("SRF-10-scaffold"),
            topBar = {
                TopAppBar(
                    title = { Text(text = Tabs[tab].first) },
                    navigationIcon = {
                        IconButton(onClick = {}) {
                            Icon(painter = painterResource(Res.drawable.ic_menu), contentDescription = "Menu")
                        }
                    },
                    actions = {
                        IconButton(onClick = {}) {
                            Icon(painter = painterResource(Res.drawable.ic_more_vert), contentDescription = "More")
                        }
                    },
                    windowInsets = noInsets,
                )
            },
            bottomBar = {
                NavigationBar(windowInsets = noInsets) {
                    Tabs.forEachIndexed { index, (label, icon) ->
                        NavigationBarItem(
                            selected = tab == index,
                            onClick = { tab = index },
                            icon = { Icon(painter = painterResource(icon), contentDescription = null) },
                            modifier = Modifier.testTag("SRF-10-tab-${label.lowercase()}"),
                            label = { Text(text = label) },
                        )
                    }
                }
            },
            snackbarHost = { SnackbarHost(hostState = snackbars) },
            floatingActionButton = {
                FloatingActionButton(
                    onClick = {
                        added++
                        scope.launch {
                            snackbars.currentSnackbarData?.dismiss()
                            snackbars.showSnackbar(message = "Added item $added")
                        }
                    },
                    modifier = Modifier.testTag("SRF-10-fab"),
                ) {
                    Icon(painter = painterResource(Res.drawable.ic_add), contentDescription = "Add an item")
                }
            },
            contentWindowInsets = noInsets,
        ) { padding ->
            LazyColumn(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding),
            ) {
                items(count = 8) { index ->
                    Text(
                        text = "${Tabs[tab].first} row ${index + 1}",
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = 16.dp, vertical = 14.dp),
                    )
                }
            }
        }
        Caption(text = "Tab: ${Tabs[tab].first} · Items added: $added")
    }
}

@Composable
internal fun ScrimBehindSheet() {
    Element(
        id = "SRF-11",
        title = "Scrim",
        note = "The dim layer behind a sheet. Open the sheet, then tap the dim area to close it.",
    ) {
        var open by rememberSaveable { mutableStateOf(false) }
        var closedBy by rememberSaveable { mutableStateOf("Not opened yet") }
        val dim by animateFloatAsState(targetValue = if (open) 1f else 0f, label = "scrim")
        BackHandler(enabled = open) {
            open = false
            closedBy = "Closed with Back"
        }

        Box(
            modifier = Modifier
                .demoFrame(height = 360)
                .clip(FrameShape)
                .border(width = 1.dp, color = MaterialTheme.colorScheme.outlineVariant, shape = FrameShape)
                .testTag("SRF-11-frame"),
        ) {
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(16.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                Text(text = "Corset Gown", style = MaterialTheme.typography.titleMedium)
                Text(text = "This text sits under the scrim. It stays on screen, but dimmed, while the sheet is open.")
                Button(onClick = { open = true }, modifier = Modifier.testTag("SRF-11-open")) {
                    Text(text = "Choose a size")
                }
            }

            if (open || dim > 0f) {
                Scrim(
                    contentDescription = "Close the sheet",
                    modifier = Modifier.testTag("SRF-11-scrim"),
                    onClick = {
                        open = false
                        closedBy = "Closed by a tap on the scrim"
                    },
                    alpha = { dim },
                )
            }

            // Fully qualified: inside a Column, the plain name picks the ColumnScope version.
            androidx.compose.animation.AnimatedVisibility(
                visible = open,
                modifier = Modifier.align(Alignment.BottomCenter),
                enter = slideInVertically { it },
                exit = slideOutVertically { it },
            ) {
                Surface(
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("SRF-11-sheet"),
                    shape = RoundedCornerShape(topStart = 28.dp, topEnd = 28.dp),
                    color = MaterialTheme.colorScheme.surfaceContainerLow,
                ) {
                    Column(modifier = Modifier.padding(24.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
                        Text(text = "Size", style = MaterialTheme.typography.titleMedium)
                        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            listOf("S", "M", "L").forEach { size ->
                                OutlinedButton(
                                    onClick = {
                                        open = false
                                        closedBy = "Closed by picking $size"
                                    },
                                    modifier = Modifier.testTag("SRF-11-size-$size"),
                                ) { Text(text = size) }
                            }
                        }
                    }
                }
            }
        }
        Caption(text = closedBy)
    }
}
