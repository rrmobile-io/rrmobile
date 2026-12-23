package io.rrmobile.demo.kmp.catalog.navigation

import org.jetbrains.compose.resources.DrawableResource
import io.rrmobile.demo.kmp.resources.*
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Badge
import androidx.compose.material3.BadgedBox
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalWideNavigationRail
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationItemIconPosition
import androidx.compose.material3.NavigationRail
import androidx.compose.material3.NavigationRailItem
import androidx.compose.material3.ShortNavigationBar
import androidx.compose.material3.ShortNavigationBarArrangement
import androidx.compose.material3.ShortNavigationBarItem
import androidx.compose.material3.SmallFloatingActionButton
import androidx.compose.material3.Text
import androidx.compose.material3.WideNavigationRail
import androidx.compose.material3.WideNavigationRailItem
import androidx.compose.material3.WideNavigationRailValue
import androidx.compose.material3.rememberWideNavigationRailState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.testTag
import org.jetbrains.compose.resources.painterResource
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.catalog.components.Caption
import io.rrmobile.demo.kmp.catalog.components.ChoiceChips
import io.rrmobile.demo.kmp.catalog.components.DemoFrame
import io.rrmobile.demo.kmp.catalog.components.DemoFrameShape
import io.rrmobile.demo.kmp.catalog.components.Element
import kotlinx.coroutines.launch

/** A place the navigation components in this section can go to. */
internal data class Destination(val label: String, val icon: DrawableResource)

internal val Destinations = listOf(
    Destination(label = "Home", icon = Res.drawable.ic_home),
    Destination(label = "Search", icon = Res.drawable.ic_search),
    Destination(label = "Saved", icon = Res.drawable.ic_favorite),
    Destination(label = "Bag", icon = Res.drawable.ic_shopping_bag),
    Destination(label = "Profile", icon = Res.drawable.ic_person),
)

@Composable
internal fun DestinationIcon(destination: Destination) {
    Icon(painter = painterResource(destination.icon), contentDescription = null)
}

/** What a frame shows beside or above its navigation: the name of the chosen destination. */
@Composable
internal fun DestinationContent(destination: Destination, modifier: Modifier = Modifier) {
    Box(modifier = modifier, contentAlignment = Alignment.Center) {
        Text(text = destination.label, style = MaterialTheme.typography.headlineSmall)
    }
}

/** An outline around a bar that is shown on its own. */
@Composable
private fun Modifier.barOutline(): Modifier = this
    .fillMaxWidth()
    .clip(DemoFrameShape)
    .border(width = 1.dp, color = MaterialTheme.colorScheme.outlineVariant, shape = DemoFrameShape)

@Composable
internal fun NavigationBars() {
    Element(
        id = "NAV-06",
        title = "NavigationBar, NavigationBarItem",
        note = "Three to five destinations. Saved has a dot badge and Bag has a badge with a number.",
    ) {
        var count by rememberSaveable { mutableIntStateOf(2) }
        var selected by rememberSaveable { mutableIntStateOf(0) }
        val shown = Destinations.take(count + 3)

        ChoiceChips(
            options = listOf("3 destinations", "4 destinations", "5 destinations"),
            selected = count,
            onSelect = {
                count = it
                selected = selected.coerceAtMost(it + 2)
            },
            tag = "NAV-06-count",
        )
        NavigationBar(
            modifier = Modifier.padding(top = 8.dp).barOutline().testTag("NAV-06-bar"),
            windowInsets = NoInsets,
        ) {
            shown.forEachIndexed { index, destination ->
                NavigationBarItem(
                    selected = index == selected,
                    onClick = { selected = index },
                    icon = {
                        when (destination.label) {
                            "Saved" -> BadgedBox(badge = { Badge() }) { DestinationIcon(destination) }
                            "Bag" -> BadgedBox(badge = { Badge { Text(text = "3") } }) { DestinationIcon(destination) }
                            else -> DestinationIcon(destination)
                        }
                    },
                    label = { Text(text = destination.label) },
                    modifier = Modifier.testTag("NAV-06-${destination.label.lowercase()}"),
                )
            }
        }
    }
}

@Composable
internal fun ShortNavigationBars() {
    Element(
        id = "NAV-07",
        title = "ShortNavigationBar, ShortNavigationBarItem",
        note = "The expressive navigation bar: shorter than NavigationBar, and its items can put the icon beside the label.",
    ) {
        var selected by rememberSaveable { mutableIntStateOf(0) }
        var selectedBeside by rememberSaveable { mutableIntStateOf(0) }

        // The outline is on a Box around each bar, not on the bar. A bar that is told to fill the
        // width (a minimum width) gives every item that whole width, and only the first one shows.
        Caption(text = "Icon above the label, items of equal weight")
        Box(modifier = Modifier.barOutline()) {
            ShortNavigationBar(
                modifier = Modifier.testTag("NAV-07-vertical"),
                windowInsets = NoInsets,
                arrangement = ShortNavigationBarArrangement.EqualWeight,
            ) {
                Destinations.take(4).forEachIndexed { index, destination ->
                    ShortNavigationBarItem(
                        selected = index == selected,
                        onClick = { selected = index },
                        icon = { DestinationIcon(destination) },
                        label = { Text(text = destination.label) },
                        modifier = Modifier.testTag("NAV-07-vertical-${destination.label.lowercase()}"),
                    )
                }
            }
        }

        Caption(text = "Icon beside the label, items centered. The form for a wider window")
        Box(modifier = Modifier.barOutline()) {
            ShortNavigationBar(
                modifier = Modifier.testTag("NAV-07-horizontal"),
                windowInsets = NoInsets,
                arrangement = ShortNavigationBarArrangement.Centered,
            ) {
                Destinations.take(3).forEachIndexed { index, destination ->
                    ShortNavigationBarItem(
                        selected = index == selectedBeside,
                        onClick = { selectedBeside = index },
                        icon = { DestinationIcon(destination) },
                        label = { Text(text = destination.label) },
                        iconPosition = NavigationItemIconPosition.Start,
                        modifier = Modifier.testTag("NAV-07-horizontal-${destination.label.lowercase()}"),
                    )
                }
            }
        }
    }
}

@Composable
internal fun NavigationRails() {
    Element(
        id = "NAV-08",
        title = "NavigationRail, NavigationRailItem",
        note = "Navigation at the side, for a wide window. Here it stands in a frame, with a floating button as its header.",
    ) {
        var selected by rememberSaveable { mutableIntStateOf(0) }
        DemoFrame(height = 380.dp) {
            Row(modifier = Modifier.fillMaxSize()) {
                NavigationRail(
                    modifier = Modifier.testTag("NAV-08-rail"),
                    header = {
                        SmallFloatingActionButton(onClick = {}) {
                            Icon(painter = painterResource(Res.drawable.ic_add), contentDescription = "Add")
                        }
                    },
                    windowInsets = NoInsets,
                ) {
                    Destinations.take(4).forEachIndexed { index, destination ->
                        NavigationRailItem(
                            selected = index == selected,
                            onClick = { selected = index },
                            icon = { DestinationIcon(destination) },
                            label = { Text(text = destination.label) },
                            modifier = Modifier.testTag("NAV-08-${destination.label.lowercase()}"),
                        )
                    }
                }
                DestinationContent(destination = Destinations[selected], modifier = Modifier.weight(1f).fillMaxHeight())
            }
        }
    }
}

@Composable
internal fun WideNavigationRails() {
    Element(
        id = "NAV-09",
        title = "WideNavigationRail, ModalWideNavigationRail",
        note = "The expressive rail. Collapsed, it is a narrow rail. Expanded, its items put the label beside the icon.",
    ) {
        var selected by rememberSaveable { mutableIntStateOf(0) }
        val scope = rememberCoroutineScope()

        Caption(text = "WideNavigationRail. The menu button expands and collapses it in place")
        val railState = rememberWideNavigationRailState()
        val expanded = railState.targetValue == WideNavigationRailValue.Expanded
        DemoFrame(height = 440.dp) {
            Row(modifier = Modifier.fillMaxSize()) {
                WideNavigationRail(
                    modifier = Modifier.testTag("NAV-09-rail"),
                    state = railState,
                    header = {
                        IconButton(
                            onClick = { scope.launch { railState.toggle() } },
                            modifier = Modifier.padding(start = 24.dp).testTag("NAV-09-toggle"),
                        ) {
                            Icon(
                                painter = painterResource(Res.drawable.ic_menu),
                                contentDescription = if (expanded) "Collapse the rail" else "Expand the rail",
                            )
                        }
                    },
                    windowInsets = NoInsets,
                ) {
                    Destinations.take(4).forEachIndexed { index, destination ->
                        WideNavigationRailItem(
                            selected = index == selected,
                            onClick = { selected = index },
                            icon = { DestinationIcon(destination) },
                            label = { Text(text = destination.label) },
                            railExpanded = expanded,
                        )
                    }
                }
                Column(
                    modifier = Modifier.weight(1f).fillMaxHeight(),
                    horizontalAlignment = Alignment.CenterHorizontally,
                ) {
                    DestinationContent(destination = Destinations[selected], modifier = Modifier.weight(1f))
                    Text(
                        text = if (expanded) "The rail is expanded" else "The rail is collapsed",
                        style = MaterialTheme.typography.labelMedium,
                        modifier = Modifier.padding(bottom = 16.dp).testTag("NAV-09-state"),
                    )
                }
            }
        }

        Caption(text = "ModalWideNavigationRail. It opens over the whole screen with a scrim, and a tap outside closes it")
        val modalState = rememberWideNavigationRailState()
        FilledTonalButton(
            onClick = { scope.launch { modalState.expand() } },
            modifier = Modifier.testTag("NAV-09-open-modal"),
        ) {
            Text(text = "Open the modal rail")
        }
        // With hideOnCollapse, nothing of the rail shows until it is expanded.
        ModalWideNavigationRail(
            state = modalState,
            hideOnCollapse = true,
            header = {
                IconButton(
                    onClick = { scope.launch { modalState.collapse() } },
                    modifier = Modifier.padding(start = 24.dp).testTag("NAV-09-close-modal"),
                ) {
                    Icon(painter = painterResource(Res.drawable.ic_close), contentDescription = "Close the rail")
                }
            },
        ) {
            Destinations.take(4).forEachIndexed { index, destination ->
                WideNavigationRailItem(
                    selected = index == selected,
                    onClick = {
                        selected = index
                        scope.launch { modalState.collapse() }
                    },
                    icon = { DestinationIcon(destination) },
                    label = { Text(text = destination.label) },
                    railExpanded = true,
                )
            }
        }
    }
}
