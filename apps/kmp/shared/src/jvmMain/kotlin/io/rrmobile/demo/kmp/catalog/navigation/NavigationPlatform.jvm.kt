package io.rrmobile.demo.kmp.catalog.navigation

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.material3.adaptive.layout.PaneExpansionState
import androidx.compose.material3.adaptive.layout.ThreePaneScaffoldPaneScope
import androidx.compose.material3.adaptive.layout.ThreePaneScaffoldScope
import androidx.compose.material3.adaptive.navigation.ThreePaneScaffoldNavigator
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.catalog.components.Caption
import io.rrmobile.demo.kmp.platform.DesktopShell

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
    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        OutlinedButton(
            onClick = { DesktopShell.openSecondWindow?.invoke() },
            modifier = Modifier.testTag("NAV-K04-open-window"),
            enabled = DesktopShell.openSecondWindow != null,
        ) {
            Text(text = "Open a Window")
        }
        OutlinedButton(
            onClick = { DesktopShell.openDialogWindow?.invoke() },
            modifier = Modifier.testTag("NAV-K04-open-dialog"),
            enabled = DesktopShell.openDialogWindow != null,
        ) {
            Text(text = "Open a DialogWindow")
        }
    }
    Text(
        text = "The MenuBar is at the top of the app's window, or at the top of the screen on a Mac. " +
            "The Tray icon is with the system's other icons, and has a menu of its own.",
        style = MaterialTheme.typography.bodyMedium,
        modifier = Modifier.testTag("NAV-K04-where"),
    )
    Caption(text = "A Window stays open beside the app. A DialogWindow keeps the app's window from being used until it closes.")
}

@Composable
internal actual fun BrowserAddress() {
}
