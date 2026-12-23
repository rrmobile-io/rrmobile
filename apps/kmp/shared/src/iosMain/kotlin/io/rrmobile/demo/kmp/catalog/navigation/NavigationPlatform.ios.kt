package io.rrmobile.demo.kmp.catalog.navigation

import androidx.compose.material3.adaptive.layout.PaneExpansionState
import androidx.compose.material3.adaptive.layout.ThreePaneScaffoldPaneScope
import androidx.compose.material3.adaptive.layout.ThreePaneScaffoldScope
import androidx.compose.material3.adaptive.navigation.ThreePaneScaffoldNavigator
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier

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
}
