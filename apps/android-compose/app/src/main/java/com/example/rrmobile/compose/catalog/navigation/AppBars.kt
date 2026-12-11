package com.example.rrmobile.compose.catalog.navigation

import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.AppBarColumn
import androidx.compose.material3.AppBarOverflowIndicator
import androidx.compose.material3.AppBarRow
import androidx.compose.material3.BottomAppBar
import androidx.compose.material3.BottomAppBarDefaults
import androidx.compose.material3.CenterAlignedTopAppBar
import androidx.compose.material3.FlexibleBottomAppBar
import androidx.compose.material3.FloatingActionButton
import androidx.compose.material3.FloatingActionButtonDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LargeFlexibleTopAppBar
import androidx.compose.material3.LargeTopAppBar
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.MediumFlexibleTopAppBar
import androidx.compose.material3.MediumTopAppBar
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.material3.TwoRowsTopAppBar
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.input.nestedscroll.nestedScroll
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.R
import com.example.rrmobile.compose.catalog.components.Caption
import com.example.rrmobile.compose.catalog.components.ChoiceChips
import com.example.rrmobile.compose.catalog.components.DemoFrame
import com.example.rrmobile.compose.catalog.components.DemoFrameShape
import com.example.rrmobile.compose.catalog.components.DemoList
import com.example.rrmobile.compose.catalog.components.Element

/** The bars in this file sit inside the page, away from the screen edges, so they leave no room for system bars. */
internal val NoInsets = WindowInsets()

/** An outline around a bar that is shown on its own, so its edges are visible on the page. */
@Composable
private fun BarOutline(tag: String, content: @Composable () -> Unit) {
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .clip(DemoFrameShape)
            .border(width = 1.dp, color = MaterialTheme.colorScheme.outlineVariant, shape = DemoFrameShape)
            .testTag(tag),
    ) {
        content()
    }
}

@Composable
private fun MenuButton() {
    IconButton(onClick = {}) {
        Icon(painter = painterResource(R.drawable.ic_menu), contentDescription = "Menu")
    }
}

@Composable
private fun BackButton() {
    IconButton(onClick = {}) {
        Icon(painter = painterResource(R.drawable.ic_arrow_back), contentDescription = "Back")
    }
}

@Composable
private fun SearchAndMore() {
    IconButton(onClick = {}) {
        Icon(painter = painterResource(R.drawable.ic_search), contentDescription = "Search")
    }
    IconButton(onClick = {}) {
        Icon(painter = painterResource(R.drawable.ic_more_vert), contentDescription = "More")
    }
}

@Composable
internal fun TopAppBars() {
    Element(id = "NAV-01", title = "Top app bars") {
        Caption(text = "TopAppBar")
        BarOutline(tag = "NAV-01-small") {
            TopAppBar(
                title = { Text(text = "Orders") },
                navigationIcon = { MenuButton() },
                actions = { SearchAndMore() },
                windowInsets = NoInsets,
            )
        }
        Caption(text = "CenterAlignedTopAppBar")
        BarOutline(tag = "NAV-01-center") {
            CenterAlignedTopAppBar(
                title = { Text(text = "Orders") },
                navigationIcon = { BackButton() },
                actions = { SearchAndMore() },
                windowInsets = NoInsets,
            )
        }
        Caption(text = "MediumTopAppBar")
        BarOutline(tag = "NAV-01-medium") {
            MediumTopAppBar(
                title = { Text(text = "Orders") },
                navigationIcon = { BackButton() },
                actions = { SearchAndMore() },
                windowInsets = NoInsets,
            )
        }
        Caption(text = "LargeTopAppBar")
        BarOutline(tag = "NAV-01-large") {
            LargeTopAppBar(
                title = { Text(text = "Orders") },
                navigationIcon = { BackButton() },
                actions = { SearchAndMore() },
                windowInsets = NoInsets,
            )
        }
    }
}

@Composable
internal fun FlexibleTopAppBars() {
    Element(
        id = "NAV-02",
        title = "Flexible top app bars",
        note = "The expressive bars: a title with a subtitle under it, aligned to the start or the center.",
    ) {
        Caption(text = "MediumFlexibleTopAppBar with a subtitle")
        BarOutline(tag = "NAV-02-medium") {
            MediumFlexibleTopAppBar(
                title = { Text(text = "Orders") },
                subtitle = { Text(text = "12 this year") },
                navigationIcon = { BackButton() },
                actions = { SearchAndMore() },
                windowInsets = NoInsets,
            )
        }
        Caption(text = "LargeFlexibleTopAppBar with a subtitle, centered")
        BarOutline(tag = "NAV-02-large") {
            LargeFlexibleTopAppBar(
                title = { Text(text = "Orders") },
                subtitle = { Text(text = "12 this year") },
                navigationIcon = { BackButton() },
                actions = { SearchAndMore() },
                titleHorizontalAlignment = Alignment.CenterHorizontally,
                windowInsets = NoInsets,
            )
        }
        Caption(text = "TwoRowsTopAppBar: the title and subtitle are told whether the bar is expanded")
        BarOutline(tag = "NAV-02-two-rows") {
            TwoRowsTopAppBar(
                title = { expanded -> Text(text = if (expanded) "Orders, expanded" else "Orders") },
                subtitle = { expanded -> Text(text = if (expanded) "The second row holds these two lines" else "Collapsed") },
                navigationIcon = { BackButton() },
                actions = { SearchAndMore() },
                windowInsets = NoInsets,
            )
        }
    }
}

@Composable
internal fun ScrollBehaviors() {
    Element(
        id = "NAV-03",
        title = "Top app bar scroll behaviors",
        note = "Scroll the list. Pinned: the bar stays and changes color once rows pass under it. " +
            "Enter always: the bar leaves on the way down and returns at the first drag up. " +
            "Exit until collapsed: a medium bar shrinks to a small one.",
    ) {
        var choice by rememberSaveable { mutableIntStateOf(0) }
        ChoiceChips(
            options = listOf("Pinned", "Enter always", "Exit until collapsed"),
            selected = choice,
            onSelect = { choice = it },
            tag = "NAV-03-behavior",
        )
        // A new bar and a new list for each choice, so each starts from the top.
        key(choice) {
            val behavior = when (choice) {
                0 -> TopAppBarDefaults.pinnedScrollBehavior()
                1 -> TopAppBarDefaults.enterAlwaysScrollBehavior()
                else -> TopAppBarDefaults.exitUntilCollapsedScrollBehavior()
            }
            DemoFrame(height = 340.dp, modifier = Modifier.padding(top = 8.dp)) {
                Column(modifier = Modifier.fillMaxSize().nestedScroll(behavior.nestedScrollConnection)) {
                    if (choice == 2) {
                        MediumTopAppBar(
                            title = { Text(text = "Orders") },
                            navigationIcon = { BackButton() },
                            windowInsets = NoInsets,
                            scrollBehavior = behavior,
                            modifier = Modifier.testTag("NAV-03-bar"),
                        )
                    } else {
                        TopAppBar(
                            title = { Text(text = "Orders") },
                            navigationIcon = { BackButton() },
                            windowInsets = NoInsets,
                            scrollBehavior = behavior,
                            modifier = Modifier.testTag("NAV-03-bar"),
                        )
                    }
                    DemoList(modifier = Modifier.fillMaxSize().testTag("NAV-03-list"))
                }
            }
        }
    }
}

private val RowActions = listOf(
    "Edit" to R.drawable.ic_edit,
    "Share" to R.drawable.ic_share,
    "Send" to R.drawable.ic_send,
    "Delete" to R.drawable.ic_delete,
)

@Composable
internal fun AppBarRows() {
    Element(
        id = "NAV-04",
        title = "AppBarRow, AppBarColumn, AppBarOverflowIndicator",
        note = "Five actions and room for fewer: the ones that do not fit move into a menu behind the overflow indicator.",
    ) {
        var max by rememberSaveable { mutableIntStateOf(1) }
        var saved by rememberSaveable { mutableStateOf(false) }
        var last by rememberSaveable { mutableStateOf("None yet") }
        val maxItems = listOf(2, 3, 5)[max]

        ChoiceChips(
            options = listOf("At most 2", "At most 3", "At most 5"),
            selected = max,
            onSelect = { max = it },
            tag = "NAV-04-max",
        )
        Caption(text = "AppBarRow in a top app bar. The overflow indicator counts as one of the items")
        BarOutline(tag = "NAV-04-row") {
            TopAppBar(
                title = { Text(text = "Order") },
                actions = {
                    AppBarRow(
                        maxItemCount = maxItems,
                        overflowIndicator = { menuState ->
                            AppBarOverflowIndicator(menuState = menuState, modifier = Modifier.testTag("NAV-04-overflow"))
                        },
                    ) {
                        RowActions.forEach { (label, icon) ->
                            clickableItem(
                                onClick = { last = label },
                                icon = { Icon(painter = painterResource(icon), contentDescription = label) },
                                label = label,
                            )
                        }
                        toggleableItem(
                            checked = saved,
                            onCheckedChange = {
                                saved = it
                                last = if (it) "Save, on" else "Save, off"
                            },
                            icon = {
                                Icon(
                                    painter = painterResource(if (saved) R.drawable.ic_bookmark else R.drawable.ic_bookmark_border),
                                    contentDescription = "Save",
                                )
                            },
                            label = "Save",
                        )
                    }
                },
                windowInsets = NoInsets,
            )
        }
        Text(
            text = "Last action: $last",
            style = MaterialTheme.typography.labelMedium,
            modifier = Modifier.padding(top = 8.dp).testTag("NAV-04-last"),
        )

        Caption(text = "AppBarColumn: the same actions in a column")
        Surface(
            shape = MaterialTheme.shapes.large,
            color = MaterialTheme.colorScheme.surfaceContainer,
            modifier = Modifier.testTag("NAV-04-column"),
        ) {
            // The page scrolls, so it puts no limit on height, and AppBarColumn fails to measure
            // without one (its arithmetic overflows in Material 3 1.5.0). The limit is never reached.
            AppBarColumn(maxItemCount = maxItems, modifier = Modifier.heightIn(max = 360.dp).padding(4.dp)) {
                RowActions.forEach { (label, icon) ->
                    clickableItem(
                        onClick = { last = label },
                        icon = { Icon(painter = painterResource(icon), contentDescription = label) },
                        label = label,
                    )
                }
            }
        }
    }
}

@Composable
private fun BottomActions() {
    listOf(
        "Edit" to R.drawable.ic_edit,
        "Share" to R.drawable.ic_share,
        "Delete" to R.drawable.ic_delete,
    ).forEach { (label, icon) ->
        IconButton(onClick = {}) {
            Icon(painter = painterResource(icon), contentDescription = label)
        }
    }
}

@Composable
internal fun BottomAppBars() {
    Element(id = "NAV-05", title = "BottomAppBar, FlexibleBottomAppBar") {
        Caption(text = "BottomAppBar with a floating action button. It slides away when the list scrolls down")
        val hideOnScroll = BottomAppBarDefaults.exitAlwaysScrollBehavior()
        DemoFrame(height = 300.dp) {
            DemoList(
                modifier = Modifier
                    .fillMaxSize()
                    .nestedScroll(hideOnScroll.nestedScrollConnection)
                    .testTag("NAV-05-list"),
                contentPadding = PaddingValues(bottom = 80.dp),
            )
            BottomAppBar(
                actions = { BottomActions() },
                floatingActionButton = {
                    FloatingActionButton(
                        onClick = {},
                        containerColor = BottomAppBarDefaults.bottomAppBarFabColor,
                        elevation = FloatingActionButtonDefaults.bottomAppBarFabElevation(),
                    ) {
                        Icon(painter = painterResource(R.drawable.ic_add), contentDescription = "Add")
                    }
                },
                modifier = Modifier.align(Alignment.BottomCenter).testTag("NAV-05-bar"),
                windowInsets = NoInsets,
                scrollBehavior = hideOnScroll,
            )
        }

        Caption(text = "FlexibleBottomAppBar: the arrangement spreads the actions. SpaceBetween, then SpaceEvenly")
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            BarOutline(tag = "NAV-05-flexible-between") {
                FlexibleBottomAppBar(
                    horizontalArrangement = Arrangement.SpaceBetween,
                    windowInsets = NoInsets,
                ) {
                    BottomActions()
                    IconButton(onClick = {}) {
                        Icon(painter = painterResource(R.drawable.ic_search), contentDescription = "Search")
                    }
                }
            }
            BarOutline(tag = "NAV-05-flexible-evenly") {
                FlexibleBottomAppBar(
                    horizontalArrangement = Arrangement.SpaceEvenly,
                    windowInsets = NoInsets,
                ) {
                    BottomActions()
                    IconButton(onClick = {}) {
                        Icon(painter = painterResource(R.drawable.ic_search), contentDescription = "Search")
                    }
                }
            }
        }
    }
}
