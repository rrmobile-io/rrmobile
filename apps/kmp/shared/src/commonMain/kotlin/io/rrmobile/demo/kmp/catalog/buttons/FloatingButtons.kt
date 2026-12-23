package io.rrmobile.demo.kmp.catalog.buttons

import io.rrmobile.demo.kmp.resources.*
import io.rrmobile.demo.kmp.platform.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.material3.ExtendedFloatingActionButton
import androidx.compose.material3.FloatingActionButton
import androidx.compose.material3.FloatingActionButtonDefaults
import androidx.compose.material3.FloatingActionButtonMenu
import androidx.compose.material3.FloatingActionButtonMenuItem
import androidx.compose.material3.Icon
import androidx.compose.material3.LargeExtendedFloatingActionButton
import androidx.compose.material3.LargeFloatingActionButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.MediumExtendedFloatingActionButton
import androidx.compose.material3.MediumFloatingActionButton
import androidx.compose.material3.SmallExtendedFloatingActionButton
import androidx.compose.material3.SmallFloatingActionButton
import androidx.compose.material3.Text
import androidx.compose.material3.ToggleFloatingActionButton
import androidx.compose.material3.ToggleFloatingActionButtonDefaults.animateIcon
import androidx.compose.material3.animateFloatingActionButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.testTag
import org.jetbrains.compose.resources.painterResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.catalog.components.Caption
import io.rrmobile.demo.kmp.catalog.components.Element

/**
 * A small scrolling list in a frame, with something floating over it. The floating
 * buttons of BTN-05 to BTN-07 each sit over one of these.
 */
@Composable
private fun ListWithOverlay(
    height: Dp,
    listState: LazyListState,
    tag: String,
    overlay: @Composable BoxScope.() -> Unit,
) {
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .height(height)
            .clip(MaterialTheme.shapes.large)
            .background(MaterialTheme.colorScheme.surfaceContainer)
            .testTag(tag),
    ) {
        LazyColumn(state = listState, modifier = Modifier.fillMaxSize()) {
            items(count = 12) { index ->
                Text(
                    text = "Order RR-${10400 + index}",
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 20.dp, vertical = 16.dp),
                )
            }
        }
        overlay()
    }
}

@Composable
internal fun FloatingButtons() {
    Element(
        id = "BTN-05",
        title = "FloatingActionButton: small, default, medium, large",
        note = "The four sizes float over a list. Scroll the list: the buttons stay where they are.",
    ) {
        var taps by rememberSaveable { mutableIntStateOf(0) }
        ListWithOverlay(height = 300.dp, listState = rememberLazyListState(), tag = "BTN-05-list") {
            Row(
                modifier = Modifier
                    .align(Alignment.BottomEnd)
                    .padding(12.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                verticalAlignment = Alignment.Bottom,
            ) {
                SmallFloatingActionButton(onClick = { taps++ }, modifier = Modifier.testTag("BTN-05-small")) {
                    Icon(painter = painterResource(Res.drawable.ic_add), contentDescription = "Add, small")
                }
                FloatingActionButton(onClick = { taps++ }, modifier = Modifier.testTag("BTN-05-default")) {
                    Icon(painter = painterResource(Res.drawable.ic_add), contentDescription = "Add")
                }
                MediumFloatingActionButton(onClick = { taps++ }, modifier = Modifier.testTag("BTN-05-medium")) {
                    Icon(
                        painter = painterResource(Res.drawable.ic_add),
                        contentDescription = "Add, medium",
                        modifier = Modifier.size(FloatingActionButtonDefaults.MediumIconSize),
                    )
                }
                LargeFloatingActionButton(onClick = { taps++ }, modifier = Modifier.testTag("BTN-05-large")) {
                    Icon(
                        painter = painterResource(Res.drawable.ic_add),
                        contentDescription = "Add, large",
                        modifier = Modifier.size(FloatingActionButtonDefaults.LargeIconSize),
                    )
                }
            }
        }
        Caption(text = "Taps: $taps")
    }
}

@Composable
internal fun ExtendedFloatingButtons() {
    Element(
        id = "BTN-06",
        title = "ExtendedFloatingActionButton: default, small, medium, large",
        note = "Scroll the list down: the button loses its text and gets narrower. Scroll back to the top: it widens again.",
    ) {
        val listState = rememberLazyListState()
        val atTop by remember { derivedStateOf { listState.firstVisibleItemIndex == 0 } }
        ListWithOverlay(height = 260.dp, listState = listState, tag = "BTN-06-list") {
            ExtendedFloatingActionButton(
                text = { Text(text = "New order") },
                icon = { Icon(painter = painterResource(Res.drawable.ic_edit), contentDescription = "New order") },
                onClick = {},
                modifier = Modifier
                    .align(Alignment.BottomEnd)
                    .padding(12.dp)
                    .testTag("BTN-06-animated"),
                expanded = atTop,
            )
        }
        Caption(text = if (atTop) "Expanded" else "Collapsed")

        Caption(text = "The three other sizes")
        Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
            SmallExtendedFloatingActionButton(
                text = { Text(text = "Small") },
                icon = { Icon(painter = painterResource(Res.drawable.ic_edit), contentDescription = null) },
                onClick = {},
                modifier = Modifier.testTag("BTN-06-small"),
            )
            MediumExtendedFloatingActionButton(
                text = { Text(text = "Medium") },
                icon = {
                    Icon(
                        painter = painterResource(Res.drawable.ic_edit),
                        contentDescription = null,
                        modifier = Modifier.size(FloatingActionButtonDefaults.MediumIconSize),
                    )
                },
                onClick = {},
                modifier = Modifier.testTag("BTN-06-medium"),
            )
            LargeExtendedFloatingActionButton(
                text = { Text(text = "Large") },
                icon = {
                    Icon(
                        painter = painterResource(Res.drawable.ic_edit),
                        contentDescription = null,
                        modifier = Modifier.size(FloatingActionButtonDefaults.LargeIconSize),
                    )
                },
                onClick = {},
                modifier = Modifier.testTag("BTN-06-large"),
            )
        }
    }
}

private val MenuActions = listOf(
    "Reply" to Res.drawable.ic_send,
    "Share" to Res.drawable.ic_share,
    "Save" to Res.drawable.ic_bookmark,
    "Delete" to Res.drawable.ic_delete,
)

@Composable
internal fun FloatingButtonMenu() {
    Element(
        id = "BTN-07",
        title = "FloatingActionButtonMenu, FloatingActionButtonMenuItem, ToggleFloatingActionButton, animateFloatingActionButton",
        note = "Tap the button to open the menu over the list. Scroll the list to the middle: the button hides.",
    ) {
        val listState = rememberLazyListState()
        val atAnEnd by remember {
            derivedStateOf { listState.firstVisibleItemIndex == 0 || !listState.canScrollForward }
        }
        var open by rememberSaveable { mutableStateOf(false) }
        var lastAction by rememberSaveable { mutableStateOf("None yet") }
        BackHandler(enabled = open) { open = false }

        ListWithOverlay(height = 420.dp, listState = listState, tag = "BTN-07-list") {
            FloatingActionButtonMenu(
                expanded = open,
                button = {
                    ToggleFloatingActionButton(
                        checked = open,
                        onCheckedChange = { open = it },
                        modifier = Modifier
                            .semantics {
                                stateDescription = if (open) "Expanded" else "Collapsed"
                                contentDescription = "Message actions"
                            }
                            .animateFloatingActionButton(
                                visible = atAnEnd || open,
                                alignment = Alignment.BottomEnd,
                            )
                            .testTag("BTN-07-toggle"),
                    ) {
                        Icon(
                            painter = painterResource(if (checkedProgress > 0.5f) Res.drawable.ic_close else Res.drawable.ic_add),
                            contentDescription = null,
                            modifier = Modifier.animateIcon(checkedProgress = { checkedProgress }),
                        )
                    }
                },
                modifier = Modifier.align(Alignment.BottomEnd),
            ) {
                MenuActions.forEach { (label, icon) ->
                    FloatingActionButtonMenuItem(
                        onClick = {
                            lastAction = label
                            open = false
                        },
                        text = { Text(text = label) },
                        icon = { Icon(painter = painterResource(icon), contentDescription = null) },
                        modifier = Modifier.testTag("BTN-07-${label.lowercase()}"),
                    )
                }
            }
        }
        Caption(text = "Last action: $lastAction")
    }
}
