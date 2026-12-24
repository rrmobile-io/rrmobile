package io.rrmobile.demo.kmp.catalog.navigation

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
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.catalog.components.Element
import io.rrmobile.demo.kmp.catalog.components.OpenDemoButton
import io.rrmobile.demo.kmp.catalog.components.SectionPage
import io.rrmobile.demo.kmp.catalog.components.TargetNotice
import io.rrmobile.demo.kmp.platform.NativeScreen
import io.rrmobile.demo.kmp.platform.Target
import io.rrmobile.demo.kmp.platform.currentTarget

/**
 * Catalog section NAV: app bars, navigation bars, rails, drawers, tabs, toolbars, and the ways to
 * move between screens. Rows NAV-01 to NAV-21, and NAV-K01 to NAV-K05, which only one target has
 * each: the iOS shell (NativeShellRows.kt), desktop (NAV-K04) and the web (NAV-K05).
 *
 * The rows are spread over the files of this package: AppBars.kt (NAV-01 to NAV-05),
 * BarsAndRails.kt (NAV-06 to NAV-09), DrawersAndTabs.kt (NAV-10 to NAV-15) and
 * ToolbarsAndTransitions.kt (NAV-16, NAV-20). Four rows need the whole window and open a screen of
 * their own: AdaptiveScreens.kt (NAV-17, NAV-18), NavigationComposeDemo.kt and Navigation3Demo.kt
 * (NAV-19). NAV-21 opens a screen of the target's own toolkit, which the target's entry point
 * makes. The parts of NAV-K04 and NAV-K05 that only one target has are in NavigationPlatform.kt.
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
        NativeScreenRow()
        HorizontalDivider()
        // NAV-K01 to NAV-K03, in NativeShellRows.kt.
        NativeShellRows()
        HorizontalDivider()
        DesktopWindows()
        HorizontalDivider()
        BrowserHistory()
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
private fun NativeScreenRow() {
    Element(
        id = "NAV-21",
        title = "A native screen in front of Compose",
        note = "Every other screen of this app is drawn by Compose, in one window. This button opens " +
            "a screen made with the target's own toolkit: a second activity on Android, a SwiftUI " +
            "screen on iOS, a second window on desktop. The screen changes without either " +
            "navigation library taking part.",
    ) {
        val open = NativeScreen.open
        if (open == null) {
            TargetNotice(what = "A native screen", why = "has no place in a page that is one canvas")
        } else {
            var visits by rememberSaveable { mutableIntStateOf(0) }
            var lastClose by rememberSaveable { mutableStateOf("") }

            OpenDemoButton(
                text = "Open the native screen",
                tag = "NAV-21-open",
                onClick = {
                    open { how ->
                        visits += 1
                        lastClose = how ?: "closed"
                    }
                },
            )
            Text(
                text = when (visits) {
                    0 -> "Not opened yet."
                    1 -> "Opened and closed once. It was $lastClose."
                    else -> "Opened and closed $visits times. The last time it was $lastClose."
                },
                style = MaterialTheme.typography.labelMedium,
                modifier = Modifier.padding(top = 8.dp).testTag("NAV-21-result"),
            )
        }
    }
}

@Composable
private fun DesktopWindows() {
    Element(
        id = "NAV-K04",
        title = "Window, DialogWindow, MenuBar, Tray",
        note = "Desktop's own windows and menus. They are made by the application, outside every " +
            "page, so the buttons here only ask the application for them.",
    ) {
        if (currentTarget == Target.Desktop) {
            DesktopWindowButtons()
        } else {
            TargetNotice(what = "Window, DialogWindow, MenuBar and Tray", why = "are desktop's windows and menus")
        }
    }
}

@Composable
private fun BrowserHistory() {
    Element(
        id = "NAV-K05",
        title = "The browser's address and back button",
        note = "Navigation Compose bound to the browser's history: every screen of the catalog puts " +
            "its route after the # of the address, and the browser's back and forward buttons move " +
            "through the app's back stack.",
    ) {
        if (currentTarget == Target.Web) {
            BrowserAddress()
        } else {
            TargetNotice(what = "The browser's address and back button", why = "are only in a browser")
        }
    }
}
