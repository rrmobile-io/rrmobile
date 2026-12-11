package com.example.rrmobile.compose.catalog.navigation

import android.app.Activity
import android.content.Intent
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.catalog.components.Element
import com.example.rrmobile.compose.catalog.components.OpenDemoButton
import com.example.rrmobile.compose.catalog.components.SectionPage

/**
 * Catalog section NAV: app bars, navigation bars, rails, drawers, tabs, toolbars, and the ways to
 * move between screens. Rows NAV-01 to NAV-21.
 *
 * The rows are spread over the files of this package: AppBars.kt (NAV-01 to NAV-05),
 * BarsAndRails.kt (NAV-06 to NAV-09), DrawersAndTabs.kt (NAV-10 to NAV-15) and
 * ToolbarsAndTransitions.kt (NAV-16, NAV-20). Four rows need the whole window and open a screen of
 * their own: AdaptiveScreens.kt (NAV-17, NAV-18), NavigationComposeDemo.kt and Navigation3Demo.kt
 * (NAV-19). NAV-21 opens SecondActivity.
 */
@Composable
fun NavigationSectionScreen(
    onBack: () -> Unit,
    onOpenSettings: () -> Unit,
    onOpenNavigationSuite: () -> Unit,
    onOpenPaneScaffolds: () -> Unit,
    onOpenNavigationCompose: () -> Unit,
    onOpenNavigation3: () -> Unit,
) {
    SectionPage(title = "Navigation and app bars", tag = "NAV", onBack = onBack, onOpenSettings = onOpenSettings) {
        TopAppBars()
        HorizontalDivider()
        FlexibleTopAppBars()
        HorizontalDivider()
        ScrollBehaviors()
        HorizontalDivider()
        AppBarRows()
        HorizontalDivider()
        BottomAppBars()
        HorizontalDivider()
        NavigationBars()
        HorizontalDivider()
        ShortNavigationBars()
        HorizontalDivider()
        NavigationRails()
        HorizontalDivider()
        WideNavigationRails()
        HorizontalDivider()
        ModalDrawers()
        HorizontalDivider()
        DismissibleDrawers()
        HorizontalDivider()
        PermanentDrawers()
        HorizontalDivider()
        FixedTabs()
        HorizontalDivider()
        ScrollableTabs()
        HorizontalDivider()
        DeprecatedTabs()
        HorizontalDivider()
        FloatingToolbars()
        HorizontalDivider()
        NavigationSuite(onOpen = onOpenNavigationSuite)
        HorizontalDivider()
        PaneScaffolds(onOpen = onOpenPaneScaffolds)
        HorizontalDivider()
        ScreenNavigation(onOpenNavigationCompose = onOpenNavigationCompose, onOpenNavigation3 = onOpenNavigation3)
        HorizontalDivider()
        Transitions()
        HorizontalDivider()
        SecondActivityRow()
    }
}

@Composable
private fun NavigationSuite(onOpen: () -> Unit) {
    Element(
        id = "NAV-17",
        title = "NavigationSuiteScaffold",
        note = "Navigation that changes form with the size of the window: a bar at the bottom of a phone, " +
            "a rail or a drawer at the side of a tablet. It needs the whole window, so it has a screen of its own.",
    ) {
        OpenDemoButton(text = "Open the navigation suite", tag = "NAV-17-open", onClick = onOpen)
    }
}

@Composable
private fun PaneScaffolds(onOpen: () -> Unit) {
    Element(
        id = "NAV-18",
        title = "ListDetailPaneScaffold, SupportingPaneScaffold, VerticalDragHandle",
        note = "One pane at a time on a phone, two side by side on a tablet, with a handle between them " +
            "that resizes them. A switch on the screen gives a phone room for two panes.",
    ) {
        OpenDemoButton(text = "Open the pane scaffolds", tag = "NAV-18-open", onClick = onOpen)
    }
}

@Composable
private fun ScreenNavigation(onOpenNavigationCompose: () -> Unit, onOpenNavigation3: () -> Unit) {
    Element(
        id = "NAV-19",
        title = "Screen navigation",
        note = "The same small app twice, once on each library: three tabs with a back stack each, " +
            "and pages that push, pop, replace, enter a nested graph and open a deep link. " +
            "A strip above the tabs reports every screen change and the name the library gives the screen.",
    ) {
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            OpenDemoButton(
                text = "Open it with Navigation Compose",
                tag = "NAV-19-open-navigation-compose",
                onClick = onOpenNavigationCompose,
            )
            OpenDemoButton(
                text = "Open it with Navigation 3",
                tag = "NAV-19-open-navigation-3",
                onClick = onOpenNavigation3,
            )
        }
    }
}

@Composable
private fun SecondActivityRow() {
    Element(
        id = "NAV-21",
        title = "A second activity",
        note = "Every other screen of this app lives in one activity. This button starts another one, " +
            "so the screen changes without either navigation library taking part.",
    ) {
        val context = LocalContext.current
        var visits by rememberSaveable { mutableIntStateOf(0) }
        var lastClose by rememberSaveable { mutableStateOf("") }
        val launcher = rememberLauncherForActivityResult(ActivityResultContracts.StartActivityForResult()) { result ->
            visits += 1
            lastClose = if (result.resultCode == Activity.RESULT_OK) "its Close button" else "the back gesture"
        }

        OpenDemoButton(
            text = "Open the second activity",
            tag = "NAV-21-open",
            onClick = { launcher.launch(Intent(context, SecondActivity::class.java)) },
        )
        Text(
            text = when (visits) {
                0 -> "Not opened yet."
                1 -> "Opened and closed once. Closed with $lastClose."
                else -> "Opened and closed $visits times. Last closed with $lastClose."
            },
            style = MaterialTheme.typography.labelMedium,
            modifier = Modifier.padding(top = 8.dp).testTag("NAV-21-result"),
        )
    }
}
