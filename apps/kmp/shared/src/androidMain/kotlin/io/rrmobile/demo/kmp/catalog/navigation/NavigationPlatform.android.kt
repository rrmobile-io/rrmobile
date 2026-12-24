package io.rrmobile.demo.kmp.catalog.navigation

import androidx.compose.material3.adaptive.layout.PaneExpansionState
import androidx.compose.material3.adaptive.layout.ThreePaneScaffoldPaneScope
import androidx.compose.material3.adaptive.layout.ThreePaneScaffoldScope
import androidx.compose.material3.adaptive.navigation.NavigableListDetailPaneScaffold
import androidx.compose.material3.adaptive.navigation.NavigableSupportingPaneScaffold
import androidx.compose.material3.adaptive.navigation.ThreePaneScaffoldNavigator
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier

// The scaffold takes the system's back gesture while there is a pane to go back to, and moves
// the panes with the gesture.
@Composable
internal actual fun <T> NavigableListDetailPanes(
    navigator: ThreePaneScaffoldNavigator<T>,
    listPane: @Composable ThreePaneScaffoldPaneScope.() -> Unit,
    detailPane: @Composable ThreePaneScaffoldPaneScope.() -> Unit,
    modifier: Modifier,
    paneExpansionDragHandle: @Composable ThreePaneScaffoldScope.(PaneExpansionState) -> Unit,
    paneExpansionState: PaneExpansionState,
) {
    NavigableListDetailPaneScaffold(
        navigator = navigator,
        listPane = listPane,
        detailPane = detailPane,
        modifier = modifier,
        paneExpansionDragHandle = paneExpansionDragHandle,
        paneExpansionState = paneExpansionState,
    )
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
    NavigableSupportingPaneScaffold(
        navigator = navigator,
        mainPane = mainPane,
        supportingPane = supportingPane,
        modifier = modifier,
        paneExpansionDragHandle = paneExpansionDragHandle,
        paneExpansionState = paneExpansionState,
    )
}

@Composable
internal actual fun DesktopWindowButtons() {
}

@Composable
internal actual fun BrowserAddress() {
}
