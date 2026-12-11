package com.example.rrmobile.compose.catalog.navigation

import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.systemGestureExclusion
import androidx.compose.material3.Badge
import androidx.compose.material3.DismissibleDrawerSheet
import androidx.compose.material3.DismissibleNavigationDrawer
import androidx.compose.material3.DrawerState
import androidx.compose.material3.DrawerValue
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LeadingIconTab
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalDrawerSheet
import androidx.compose.material3.ModalNavigationDrawer
import androidx.compose.material3.NavigationDrawerItem
import androidx.compose.material3.NavigationDrawerItemDefaults
import androidx.compose.material3.PermanentDrawerSheet
import androidx.compose.material3.PermanentNavigationDrawer
import androidx.compose.material3.PrimaryScrollableTabRow
import androidx.compose.material3.PrimaryTabRow
import androidx.compose.material3.ScrollableTabRow
import androidx.compose.material3.SecondaryScrollableTabRow
import androidx.compose.material3.SecondaryTabRow
import androidx.compose.material3.Tab
import androidx.compose.material3.TabRow
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.rememberDrawerState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.R
import com.example.rrmobile.compose.catalog.components.Block
import com.example.rrmobile.compose.catalog.components.Caption
import com.example.rrmobile.compose.catalog.components.DemoFrame
import com.example.rrmobile.compose.catalog.components.Element
import kotlinx.coroutines.launch

/** The title and the destinations every drawer in this file shows. */
@Composable
private fun ColumnScope.DrawerItems(selected: Int, tag: String, onSelect: (Int) -> Unit) {
    Text(
        text = "Velloro",
        style = MaterialTheme.typography.titleMedium,
        modifier = Modifier.padding(horizontal = 28.dp, vertical = 20.dp),
    )
    Destinations.take(4).forEachIndexed { index, destination ->
        NavigationDrawerItem(
            label = { Text(text = destination.label) },
            selected = index == selected,
            onClick = { onSelect(index) },
            modifier = Modifier
                .padding(NavigationDrawerItemDefaults.ItemPadding)
                .testTag("$tag-${destination.label.lowercase()}"),
            icon = { DestinationIcon(destination) },
            badge = if (destination.label == "Bag") {
                { Badge { Text(text = "3") } }
            } else {
                null
            },
        )
    }
}

/** What the drawers open over: a small top bar with a menu button, and the chosen destination. */
@Composable
private fun DrawerPage(selected: Int, tag: String, hint: String, onMenu: () -> Unit) {
    Column(modifier = Modifier.fillMaxSize()) {
        TopAppBar(
            title = { Text(text = Destinations[selected].label) },
            navigationIcon = {
                IconButton(onClick = onMenu, modifier = Modifier.testTag("$tag-menu")) {
                    Icon(painter = painterResource(R.drawable.ic_menu), contentDescription = "Open or close the drawer")
                }
            },
            windowInsets = NoInsets,
        )
        Text(
            text = hint,
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier.padding(horizontal = 16.dp),
        )
    }
}

private suspend fun DrawerState.toggle() {
    if (isOpen) close() else open()
}

@Composable
internal fun ModalDrawers() {
    Element(
        id = "NAV-10",
        title = "ModalNavigationDrawer, ModalDrawerSheet",
        note = "The drawer opens over the page, with a scrim. Open it with the menu button or by swiping " +
            "from the start edge of the frame. A tap on the scrim, a swipe back or an item closes it.",
    ) {
        var selected by rememberSaveable { mutableIntStateOf(0) }
        val drawerState = rememberDrawerState(initialValue = DrawerValue.Closed)
        val scope = rememberCoroutineScope()

        // The frame starts close to the screen edge. Without the exclusion, a swipe from the
        // frame's edge could be taken by the system's back gesture instead.
        DemoFrame(height = 380.dp, modifier = Modifier.systemGestureExclusion()) {
            ModalNavigationDrawer(
                drawerContent = {
                    ModalDrawerSheet(
                        drawerState = drawerState,
                        modifier = Modifier.width(264.dp).testTag("NAV-10-sheet"),
                        windowInsets = NoInsets,
                    ) {
                        DrawerItems(selected = selected, tag = "NAV-10") {
                            selected = it
                            scope.launch { drawerState.close() }
                        }
                    }
                },
                modifier = Modifier.fillMaxSize().testTag("NAV-10-drawer"),
                drawerState = drawerState,
            ) {
                DrawerPage(
                    selected = selected,
                    tag = "NAV-10",
                    hint = "Swipe from the start edge, or use the menu button.",
                    onMenu = { scope.launch { drawerState.toggle() } },
                )
            }
        }
    }
}

@Composable
internal fun DismissibleDrawers() {
    Element(
        id = "NAV-11",
        title = "DismissibleNavigationDrawer, DismissibleDrawerSheet",
        note = "The drawer pushes the page aside and has no scrim, so the page stays in use while it is open.",
    ) {
        var selected by rememberSaveable { mutableIntStateOf(0) }
        val drawerState = rememberDrawerState(initialValue = DrawerValue.Closed)
        val scope = rememberCoroutineScope()

        DemoFrame(height = 380.dp, modifier = Modifier.systemGestureExclusion()) {
            DismissibleNavigationDrawer(
                drawerContent = {
                    DismissibleDrawerSheet(
                        drawerState = drawerState,
                        modifier = Modifier.width(232.dp).testTag("NAV-11-sheet"),
                        windowInsets = NoInsets,
                    ) {
                        DrawerItems(selected = selected, tag = "NAV-11") { selected = it }
                    }
                },
                modifier = Modifier.fillMaxSize().testTag("NAV-11-drawer"),
                drawerState = drawerState,
            ) {
                DrawerPage(
                    selected = selected,
                    tag = "NAV-11",
                    hint = "The menu button opens and closes the drawer.",
                    onMenu = { scope.launch { drawerState.toggle() } },
                )
            }
        }
    }
}

@Composable
internal fun PermanentDrawers() {
    Element(
        id = "NAV-12",
        title = "PermanentNavigationDrawer, PermanentDrawerSheet",
        note = "A drawer that is always open, for a wide window. The frame holds a window 600 dp wide: " +
            "scroll it sideways to see the rest of the page.",
    ) {
        var selected by rememberSaveable { mutableIntStateOf(0) }
        DemoFrame(height = 340.dp) {
            Box(modifier = Modifier.horizontalScroll(rememberScrollState()).testTag("NAV-12-window")) {
                PermanentNavigationDrawer(
                    drawerContent = {
                        PermanentDrawerSheet(
                            modifier = Modifier.width(240.dp).testTag("NAV-12-sheet"),
                            windowInsets = NoInsets,
                        ) {
                            DrawerItems(selected = selected, tag = "NAV-12") { selected = it }
                        }
                    },
                    modifier = Modifier.width(600.dp).fillMaxHeight().testTag("NAV-12-drawer"),
                ) {
                    DestinationContent(destination = Destinations[selected], modifier = Modifier.fillMaxSize())
                }
            }
        }
    }
}

private val ShopTabs = listOf(
    Destination(label = "Women", icon = R.drawable.ic_favorite),
    Destination(label = "Men", icon = R.drawable.ic_star),
    Destination(label = "Sale", icon = R.drawable.ic_local_offer),
)

private val ManyTabs = listOf(
    "Dresses", "Shirts", "Knitwear", "Trousers", "Shoes", "Bags", "Sunglasses", "Jewellery", "Sale",
)

@Composable
internal fun FixedTabs() {
    Element(id = "NAV-13", title = "PrimaryTabRow, SecondaryTabRow") {
        val scope = rememberCoroutineScope()

        Caption(text = "PrimaryTabRow of Tab, with a pager below. A tab turns the page, and a swipe moves the tab")
        val pagerState = rememberPagerState(pageCount = { ShopTabs.size })
        PrimaryTabRow(
            selectedTabIndex = pagerState.currentPage,
            modifier = Modifier.testTag("NAV-13-primary"),
        ) {
            ShopTabs.forEachIndexed { index, tab ->
                Tab(
                    selected = index == pagerState.currentPage,
                    onClick = { scope.launch { pagerState.animateScrollToPage(index) } },
                    text = { Text(text = tab.label) },
                    icon = { DestinationIcon(tab) },
                    modifier = Modifier.testTag("NAV-13-primary-${tab.label.lowercase()}"),
                )
            }
        }
        HorizontalPager(
            state = pagerState,
            modifier = Modifier.fillMaxWidth().testTag("NAV-13-pager"),
        ) { page ->
            Block(
                label = "The ${ShopTabs[page].label} page",
                tone = page,
                modifier = Modifier.fillMaxWidth().padding(top = 8.dp).height(96.dp),
            )
        }

        Caption(text = "SecondaryTabRow of LeadingIconTab: the icon sits before the label")
        var secondary by rememberSaveable { mutableIntStateOf(0) }
        SecondaryTabRow(
            selectedTabIndex = secondary,
            modifier = Modifier.testTag("NAV-13-secondary"),
        ) {
            ShopTabs.forEachIndexed { index, tab ->
                LeadingIconTab(
                    selected = index == secondary,
                    onClick = { secondary = index },
                    text = { Text(text = tab.label) },
                    icon = { DestinationIcon(tab) },
                    modifier = Modifier.testTag("NAV-13-secondary-${tab.label.lowercase()}"),
                )
            }
        }
    }
}

@Composable
internal fun ScrollableTabs() {
    Element(
        id = "NAV-14",
        title = "PrimaryScrollableTabRow, SecondaryScrollableTabRow",
        note = "Nine tabs each: more than fit, so the row scrolls sideways.",
    ) {
        var primary by rememberSaveable { mutableIntStateOf(0) }
        var secondary by rememberSaveable { mutableIntStateOf(0) }

        Caption(text = "PrimaryScrollableTabRow")
        PrimaryScrollableTabRow(
            selectedTabIndex = primary,
            modifier = Modifier.testTag("NAV-14-primary"),
            edgePadding = 0.dp,
        ) {
            ManyTabs.forEachIndexed { index, label ->
                Tab(
                    selected = index == primary,
                    onClick = { primary = index },
                    text = { Text(text = label) },
                )
            }
        }
        Caption(text = "SecondaryScrollableTabRow")
        SecondaryScrollableTabRow(
            selectedTabIndex = secondary,
            modifier = Modifier.testTag("NAV-14-secondary"),
            edgePadding = 0.dp,
        ) {
            ManyTabs.forEachIndexed { index, label ->
                Tab(
                    selected = index == secondary,
                    onClick = { secondary = index },
                    text = { Text(text = label) },
                )
            }
        }
    }
}

// Deprecated in Material 3 in favor of the Primary and Secondary tab rows. The catalog keeps
// deprecated components on purpose, because apps in the wild still use them.
@Suppress("DEPRECATION")
@Composable
internal fun DeprecatedTabs() {
    Element(
        id = "NAV-15",
        title = "TabRow, ScrollableTabRow",
        note = "Deprecated: the Primary and Secondary tab rows replace them.",
    ) {
        var fixed by rememberSaveable { mutableIntStateOf(0) }
        var scrolling by rememberSaveable { mutableIntStateOf(0) }

        Caption(text = "TabRow")
        TabRow(selectedTabIndex = fixed, modifier = Modifier.testTag("NAV-15-fixed")) {
            ShopTabs.forEachIndexed { index, tab ->
                Tab(
                    selected = index == fixed,
                    onClick = { fixed = index },
                    text = { Text(text = tab.label) },
                )
            }
        }
        Spacer(Modifier.height(8.dp))
        Caption(text = "ScrollableTabRow")
        ScrollableTabRow(
            selectedTabIndex = scrolling,
            modifier = Modifier.testTag("NAV-15-scrollable"),
            edgePadding = 0.dp,
        ) {
            ManyTabs.forEachIndexed { index, label ->
                Tab(
                    selected = index == scrolling,
                    onClick = { scrolling = index },
                    text = { Text(text = label) },
                )
            }
        }
    }
}
