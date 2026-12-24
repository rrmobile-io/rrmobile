package io.rrmobile.demo.kmp.catalog.navigation

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.adaptive.layout.PaneExpansionState
import androidx.compose.material3.adaptive.layout.ThreePaneScaffoldPaneScope
import androidx.compose.material3.adaptive.layout.ThreePaneScaffoldScope
import androidx.compose.material3.adaptive.navigation.ThreePaneScaffoldNavigator
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import io.rrmobile.demo.kmp.catalog.components.Caption
import kotlinx.browser.window
import kotlinx.coroutines.delay

@Composable
internal actual fun <T> NavigableListDetailPanes(
    navigator: ThreePaneScaffoldNavigator<T>,
    listPane: @Composable ThreePaneScaffoldPaneScope.() -> Unit,
    detailPane: @Composable ThreePaneScaffoldPaneScope.() -> Unit,
    modifier: Modifier,
    paneExpansionDragHandle: @Composable ThreePaneScaffoldScope.(PaneExpansionState) -> Unit,
    paneExpansionState: PaneExpansionState,
) {
    PlainListDetailPanes(navigator, listPane, detailPane, modifier, paneExpansionDragHandle, paneExpansionState)
}

@Composable
internal actual fun <T> NavigableSupportingPanes(
    navigator: ThreePaneScaffoldNavigator<T>,
    mainPane: @Composable ThreePaneScaffoldPaneScope.() -> Unit,
    supportingPane: @Composable ThreePaneScaffoldPaneScope.() -> Unit,
    modifier: Modifier,
    paneExpansionDragHandle: @Composable ThreePaneScaffoldScope.(PaneExpansionState) -> Unit,
    paneExpansionState: PaneExpansionState,
) {
    PlainSupportingPanes(navigator, mainPane, supportingPane, modifier, paneExpansionDragHandle, paneExpansionState)
}

@Composable
internal actual fun DesktopWindowButtons() {
}

@Composable
internal actual fun BrowserAddress() {
    // The binding writes the address a moment after the screen changes, and the browser tells
    // nobody when a page changes its own address. So the row looks at it a few times a second.
    var fragment by remember { mutableStateOf(window.location.hash) }
    LaunchedEffect(Unit) {
        while (true) {
            fragment = window.location.hash
            delay(250)
        }
    }
    Text(
        text = if (fragment.isEmpty()) {
            "The address has nothing after its # yet."
        } else {
            "The address ends with $fragment, the route of this screen."
        },
        style = MaterialTheme.typography.bodyMedium,
        modifier = Modifier.testTag("NAV-K05-address"),
    )
    Caption(
        text = "The browser's back button goes one screen back, and its forward button returns. " +
            "The pages inside the shop and inside the NAV-19 demos have no address of their own.",
    )
}
