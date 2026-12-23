package io.rrmobile.demo.kmp.catalog.navigation

import androidx.compose.material3.adaptive.layout.ListDetailPaneScaffold
import androidx.compose.material3.adaptive.layout.PaneExpansionState
import androidx.compose.material3.adaptive.layout.SupportingPaneScaffold
import androidx.compose.material3.adaptive.layout.ThreePaneScaffoldPaneScope
import androidx.compose.material3.adaptive.layout.ThreePaneScaffoldScope
import androidx.compose.material3.adaptive.navigation.ThreePaneScaffoldNavigator
import androidx.compose.runtime.Composable
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Modifier
import io.rrmobile.demo.kmp.platform.BackHandler
import kotlinx.coroutines.launch

// The parts of the navigation section that are not the same on every target. Each has a file
// beside this one for every target: NavigationPlatform.android.kt and so on.

/**
 * NAV-18: a list-detail scaffold that follows [navigator] and takes the system's back while there
 * is a pane to go back to. On Android this is the library's NavigableListDetailPaneScaffold, which
 * also moves the panes with the back gesture. The library has that one for Android only, so the
 * other targets get [PlainListDetailPanes].
 */
@Composable
internal expect fun <T> NavigableListDetailPanes(
    navigator: ThreePaneScaffoldNavigator<T>,
    listPane: @Composable ThreePaneScaffoldPaneScope.() -> Unit,
    detailPane: @Composable ThreePaneScaffoldPaneScope.() -> Unit,
    modifier: Modifier,
    paneExpansionDragHandle: @Composable ThreePaneScaffoldScope.(PaneExpansionState) -> Unit,
    paneExpansionState: PaneExpansionState,
)

/** NAV-18: the same for the supporting pane scaffold. */
@Composable
internal expect fun <T> NavigableSupportingPanes(
    navigator: ThreePaneScaffoldNavigator<T>,
    mainPane: @Composable ThreePaneScaffoldPaneScope.() -> Unit,
    supportingPane: @Composable ThreePaneScaffoldPaneScope.() -> Unit,
    modifier: Modifier,
    paneExpansionDragHandle: @Composable ThreePaneScaffoldScope.(PaneExpansionState) -> Unit,
    paneExpansionState: PaneExpansionState,
)

/** ListDetailPaneScaffold with the navigator's state, and back handled by hand. */
@Composable
internal fun <T> PlainListDetailPanes(
    navigator: ThreePaneScaffoldNavigator<T>,
    listPane: @Composable ThreePaneScaffoldPaneScope.() -> Unit,
    detailPane: @Composable ThreePaneScaffoldPaneScope.() -> Unit,
    modifier: Modifier,
    paneExpansionDragHandle: @Composable ThreePaneScaffoldScope.(PaneExpansionState) -> Unit,
    paneExpansionState: PaneExpansionState,
) {
    val scope = rememberCoroutineScope()
    BackHandler(enabled = navigator.canNavigateBack()) { scope.launch { navigator.navigateBack() } }
    ListDetailPaneScaffold(
        directive = navigator.scaffoldDirective,
        scaffoldState = navigator.scaffoldState,
        listPane = listPane,
        detailPane = detailPane,
        modifier = modifier,
        paneExpansionDragHandle = paneExpansionDragHandle,
        paneExpansionState = paneExpansionState,
    )
}

/** SupportingPaneScaffold with the navigator's state, and back handled by hand. */
@Composable
internal fun <T> PlainSupportingPanes(
    navigator: ThreePaneScaffoldNavigator<T>,
    mainPane: @Composable ThreePaneScaffoldPaneScope.() -> Unit,
    supportingPane: @Composable ThreePaneScaffoldPaneScope.() -> Unit,
    modifier: Modifier,
    paneExpansionDragHandle: @Composable ThreePaneScaffoldScope.(PaneExpansionState) -> Unit,
    paneExpansionState: PaneExpansionState,
) {
    val scope = rememberCoroutineScope()
    BackHandler(enabled = navigator.canNavigateBack()) { scope.launch { navigator.navigateBack() } }
    SupportingPaneScaffold(
        directive = navigator.scaffoldDirective,
        scaffoldState = navigator.scaffoldState,
        mainPane = mainPane,
        supportingPane = supportingPane,
        modifier = modifier,
        paneExpansionDragHandle = paneExpansionDragHandle,
        paneExpansionState = paneExpansionState,
    )
}

/**
 * NAV-K04: the buttons that ask the desktop application for a second window and a dialog window.
 * Only desktop has them; the row shows a notice on the other targets.
 */
@Composable
internal expect fun DesktopWindowButtons()

/** NAV-K05: what the browser's address shows now. Only the web has one. */
@Composable
internal expect fun BrowserAddress()
