package com.example.rrmobile.compose.catalog.navigation

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.consumeWindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.systemBars
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.material3.Button
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FloatingActionButton
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.LocalMinimumInteractiveComponentSize
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.VerticalDragHandle
import androidx.compose.material3.adaptive.currentWindowAdaptiveInfoV2
import androidx.compose.material3.adaptive.layout.AnimatedPane
import androidx.compose.material3.adaptive.layout.ListDetailPaneScaffoldRole
import androidx.compose.material3.adaptive.layout.PaneAdaptedValue
import androidx.compose.material3.adaptive.layout.PaneExpansionAnchor
import androidx.compose.material3.adaptive.layout.PaneExpansionState
import androidx.compose.material3.adaptive.layout.PaneScaffoldDirective
import androidx.compose.material3.adaptive.layout.SupportingPaneScaffoldRole
import androidx.compose.material3.adaptive.layout.ThreePaneScaffoldScope
import androidx.compose.material3.adaptive.layout.calculatePaneScaffoldDirective
import androidx.compose.material3.adaptive.layout.rememberPaneExpansionState
import androidx.compose.material3.adaptive.navigation.NavigableListDetailPaneScaffold
import androidx.compose.material3.adaptive.navigation.NavigableSupportingPaneScaffold
import androidx.compose.material3.adaptive.navigation.rememberListDetailPaneScaffoldNavigator
import androidx.compose.material3.adaptive.navigation.rememberSupportingPaneScaffoldNavigator
import androidx.compose.material3.adaptive.navigationsuite.NavigationSuiteItem
import androidx.compose.material3.adaptive.navigationsuite.NavigationSuiteScaffold
import androidx.compose.material3.adaptive.navigationsuite.NavigationSuiteScaffoldDefaults
import androidx.compose.material3.adaptive.navigationsuite.NavigationSuiteType
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalWindowInfo
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.R
import com.example.rrmobile.compose.catalog.components.ChoiceChips
import com.example.rrmobile.compose.ui.components.AppTopBar
import kotlin.math.roundToInt
import kotlinx.coroutines.launch

/** A form the navigation suite can take, and the name the demo shows for it. */
private class SuiteForm(val label: String, val type: NavigationSuiteType?)

private val SuiteForms = listOf(
    SuiteForm(label = "From the window", type = null),
    SuiteForm(label = "Short bar", type = NavigationSuiteType.ShortNavigationBarCompact),
    SuiteForm(label = "Short bar, medium", type = NavigationSuiteType.ShortNavigationBarMedium),
    SuiteForm(label = "Wide rail", type = NavigationSuiteType.WideNavigationRailCollapsed),
    SuiteForm(label = "Wide rail, expanded", type = NavigationSuiteType.WideNavigationRailExpanded),
    SuiteForm(label = "Navigation bar", type = NavigationSuiteType.NavigationBar),
    SuiteForm(label = "Navigation rail", type = NavigationSuiteType.NavigationRail),
    SuiteForm(label = "Navigation drawer", type = NavigationSuiteType.NavigationDrawer),
)

/**
 * NAV-17, on a screen of its own: a NavigationSuiteScaffold, which picks a bar, a rail or a drawer
 * from the size of the window. A phone only ever gets two of the forms, so the chips can force the
 * others, which stand for the tablet widths.
 */
@Composable
fun NavigationSuiteScreen(onBack: () -> Unit, onOpenSettings: () -> Unit) {
    var form by rememberSaveable { mutableIntStateOf(0) }
    var selected by rememberSaveable { mutableIntStateOf(0) }

    val fromWindow = NavigationSuiteScaffoldDefaults.navigationSuiteType(currentWindowAdaptiveInfoV2())
    val type = SuiteForms[form].type ?: fromWindow
    val window = LocalWindowInfo.current.containerDpSize

    // A Surface under everything: the pages below draw no background of their own, and without it
    // they would sit on the window's, which does not follow the theme.
    Surface(color = MaterialTheme.colorScheme.background, modifier = Modifier.fillMaxSize().testTag("NAV-17-screen")) {
        Column(modifier = Modifier.fillMaxSize()) {
            AppTopBar(title = "NavigationSuiteScaffold", onOpenSettings = onOpenSettings, onBack = onBack)
            Surface(color = MaterialTheme.colorScheme.background, modifier = Modifier.fillMaxWidth()) {
                Row(
                    modifier = Modifier
                        .horizontalScroll(rememberScrollState())
                        .padding(horizontal = 16.dp)
                        .testTag("NAV-17-forms"),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    SuiteForms.forEachIndexed { index, option ->
                        FilterChip(
                            selected = index == form,
                            onClick = { form = index },
                            label = { Text(text = option.label) },
                            modifier = Modifier.testTag("NAV-17-form-${option.label.lowercase().replace(", ", "-").replace(' ', '-')}"),
                        )
                    }
                }
            }
            // The top bar above has taken the top of the window, so the scaffold must not leave
            // room for the status bar a second time.
            NavigationSuiteScaffold(
                navigationItems = {
                    Destinations.take(4).forEachIndexed { index, destination ->
                        NavigationSuiteItem(
                            selected = index == selected,
                            onClick = { selected = index },
                            icon = { DestinationIcon(destination) },
                            label = { Text(text = destination.label) },
                            navigationSuiteType = type,
                            modifier = Modifier.testTag("NAV-17-${destination.label.lowercase()}"),
                        )
                    }
                },
                modifier = Modifier
                    .weight(1f)
                    .consumeWindowInsets(WindowInsets.systemBars.only(WindowInsetsSides.Top))
                    .testTag("NAV-17-scaffold"),
                navigationSuiteType = type,
                primaryActionContent = {
                    FloatingActionButton(onClick = {}, modifier = Modifier.testTag("NAV-17-action")) {
                        Icon(painter = painterResource(R.drawable.ic_add), contentDescription = "Add")
                    }
                },
            ) {
                BoxWithConstraints(modifier = Modifier.fillMaxSize()) {
                    if (maxWidth < 160.dp) {
                        // A drawer on a phone leaves the content a strip too narrow for text.
                        Box(modifier = Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                            DestinationIcon(Destinations[selected])
                        }
                    } else {
                        Column(
                            modifier = Modifier.fillMaxSize().padding(24.dp),
                            verticalArrangement = Arrangement.spacedBy(8.dp, Alignment.CenterVertically),
                        ) {
                            Text(text = Destinations[selected].label, style = MaterialTheme.typography.headlineSmall)
                            Text(
                                text = "Form in use: $type",
                                style = MaterialTheme.typography.bodyMedium,
                                modifier = Modifier.testTag("NAV-17-type"),
                            )
                            Text(
                                text = "The window is ${window.width.value.roundToInt()} by " +
                                    "${window.height.value.roundToInt()} dp. For this size the scaffold picks $fromWindow.",
                                style = MaterialTheme.typography.bodyMedium,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                                modifier = Modifier.testTag("NAV-17-window"),
                            )
                            Text(
                                text = "Turn the device on its side and \"From the window\" changes form.",
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                            )
                        }
                    }
                }
            }
        }
    }
}

private class Order(val number: Int, val item: String, val state: String)

private val Orders = listOf(
    Order(number = 1041, item = "Linen shirt", state = "Delivered"),
    Order(number = 1042, item = "Wool coat", state = "On its way"),
    Order(number = 1043, item = "Leather belt", state = "Packed"),
    Order(number = 1044, item = "Silk scarf", state = "Delivered"),
    Order(number = 1045, item = "Cotton trousers", state = "Returned"),
    Order(number = 1046, item = "Canvas bag", state = "Delivered"),
)

/**
 * NAV-18, on a screen of its own: the list-detail and the supporting pane scaffolds. A phone has
 * room for one pane across, so a switch tells the scaffolds there is room for two, as on a tablet.
 * With two panes side by side, the drag handle between them resizes them.
 */
@Composable
fun PaneScaffoldsScreen(onBack: () -> Unit, onOpenSettings: () -> Unit) {
    var kind by rememberSaveable { mutableIntStateOf(0) }
    var twoPanes by rememberSaveable { mutableStateOf(false) }

    // A Surface under everything, for the same reason as on the navigation suite screen: the list
    // pane has no background of its own.
    Surface(color = MaterialTheme.colorScheme.background, modifier = Modifier.fillMaxSize().testTag("NAV-18-screen")) {
        Column(modifier = Modifier.fillMaxSize()) {
            AppTopBar(title = "Pane scaffolds", onOpenSettings = onOpenSettings, onBack = onBack)
            Surface(color = MaterialTheme.colorScheme.background, modifier = Modifier.fillMaxWidth()) {
                Column(modifier = Modifier.padding(horizontal = 16.dp)) {
                    ChoiceChips(
                        options = listOf("List and detail", "Main and supporting"),
                        selected = kind,
                        onSelect = { kind = it },
                        tag = "NAV-18-kind",
                    )
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clickable(role = Role.Switch) { twoPanes = !twoPanes }
                            .testTag("NAV-18-two-panes"),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Text(
                            text = "Room for two panes",
                            style = MaterialTheme.typography.bodyLarge,
                            modifier = Modifier.weight(1f),
                        )
                        Switch(checked = twoPanes, onCheckedChange = null)
                    }
                    Spacer(Modifier.height(8.dp))
                }
            }
            HorizontalDivider()

            // What the window allows, and on top of it what the switch asks for.
            val fromWindow = calculatePaneScaffoldDirective(currentWindowAdaptiveInfoV2())
            val directive = if (twoPanes) {
                fromWindow.copy(maxHorizontalPartitions = 2, horizontalPartitionSpacerSize = 24.dp)
            } else {
                fromWindow
            }
            Box(
                modifier = Modifier
                    .weight(1f)
                    .consumeWindowInsets(WindowInsets.systemBars.only(WindowInsetsSides.Top)),
            ) {
                // A new scaffold for each kind, so each starts from its first pane. And a new one when
                // the switch changes: the navigator's scaffold state follows navigation only, so a
                // scaffold that is already on screen does not pick up a changed directive.
                key(kind, twoPanes) {
                    if (kind == 0) {
                        ListAndDetail(directive = directive)
                    } else {
                        MainAndSupporting(directive = directive)
                    }
                }
            }
        }
    }
}

/** The anchors the drag handle settles on: a third, a half and two thirds of the width. */
private val PaneAnchors = listOf(
    PaneExpansionAnchor.Proportion(0.34f),
    PaneExpansionAnchor.Proportion(0.5f),
    PaneExpansionAnchor.Proportion(0.66f),
)

@Composable
private fun ThreePaneScaffoldScope.PaneDragHandle(state: PaneExpansionState) {
    val interactionSource = remember { MutableInteractionSource() }
    VerticalDragHandle(
        modifier = Modifier
            .paneExpansionDraggable(
                state = state,
                minTouchTargetSize = LocalMinimumInteractiveComponentSize.current,
                interactionSource = interactionSource,
            )
            .testTag("NAV-18-drag-handle"),
        interactionSource = interactionSource,
    )
}

@Composable
private fun ListAndDetail(directive: PaneScaffoldDirective) {
    val navigator = rememberListDetailPaneScaffoldNavigator<Int>(scaffoldDirective = directive)
    val scope = rememberCoroutineScope()
    val chosen = navigator.currentDestination?.contentKey

    // The scaffold takes the system's back gesture while there is a pane to go back to.
    NavigableListDetailPaneScaffold(
        navigator = navigator,
        listPane = {
            AnimatedPane(modifier = Modifier.testTag("NAV-18-list-pane")) {
                LazyColumn(modifier = Modifier.fillMaxSize()) {
                    items(items = Orders, key = { it.number }) { order ->
                        Column(
                            modifier = Modifier
                                .fillMaxWidth()
                                .background(
                                    if (order.number == chosen) {
                                        MaterialTheme.colorScheme.secondaryContainer
                                    } else {
                                        Color.Transparent
                                    },
                                )
                                .clickable {
                                    scope.launch {
                                        navigator.navigateTo(ListDetailPaneScaffoldRole.Detail, order.number)
                                    }
                                }
                                .padding(horizontal = 16.dp, vertical = 12.dp)
                                .testTag("NAV-18-order-${order.number}"),
                        ) {
                            Text(text = "Order ${order.number}", style = MaterialTheme.typography.bodyLarge)
                            Text(
                                text = order.item,
                                style = MaterialTheme.typography.bodyMedium,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                            )
                        }
                    }
                }
            }
        },
        detailPane = {
            AnimatedPane(modifier = Modifier.testTag("NAV-18-detail-pane")) {
                val order = Orders.firstOrNull { it.number == chosen }
                PaneBody(
                    title = if (order == null) "No order chosen" else "Order ${order.number}",
                    lines = if (order == null) {
                        listOf("Choose an order from the list.")
                    } else {
                        listOf(order.item, order.state)
                    },
                    backLabel = "Back to the list",
                    onBack = if (navigator.canNavigateBack()) {
                        { scope.launch { navigator.navigateBack() } }
                    } else {
                        null
                    },
                )
            }
        },
        modifier = Modifier.testTag("NAV-18-list-detail"),
        paneExpansionDragHandle = { state -> PaneDragHandle(state) },
        paneExpansionState = rememberPaneExpansionState(anchors = PaneAnchors),
    )
}

/**
 * With room for one pane across, the scaffold has two answers. An upright phone has room for two
 * panes down, so the supporting pane goes under the main one. A window that is small both ways has
 * not, so the supporting pane is hidden, and a button in the main pane shows it in the main pane's
 * place. A phone does not reach the second case: on its side it is wide enough for two panes.
 */
@Composable
private fun MainAndSupporting(directive: PaneScaffoldDirective) {
    val navigator = rememberSupportingPaneScaffoldNavigator(scaffoldDirective = directive)
    val scope = rememberCoroutineScope()
    val order = Orders[1]
    val supportingHidden = navigator.scaffoldValue[SupportingPaneScaffoldRole.Supporting] == PaneAdaptedValue.Hidden

    NavigableSupportingPaneScaffold(
        navigator = navigator,
        mainPane = {
            AnimatedPane(modifier = Modifier.testTag("NAV-18-main-pane")) {
                PaneBody(
                    title = "Order ${order.number}",
                    lines = listOf(order.item, order.state, "The main pane."),
                    forwardLabel = "Show the supporting pane",
                    onForward = if (supportingHidden) {
                        { scope.launch { navigator.navigateTo(SupportingPaneScaffoldRole.Supporting) } }
                    } else {
                        null
                    },
                )
            }
        },
        supportingPane = {
            AnimatedPane(modifier = Modifier.testTag("NAV-18-supporting-pane")) {
                PaneBody(
                    title = "Goes well with it",
                    lines = listOf("Leather belt", "Silk scarf", "Canvas bag", "The supporting pane."),
                    backLabel = "Back to the order",
                    onBack = if (navigator.canNavigateBack()) {
                        { scope.launch { navigator.navigateBack() } }
                    } else {
                        null
                    },
                )
            }
        },
        modifier = Modifier.testTag("NAV-18-supporting"),
        paneExpansionDragHandle = { state -> PaneDragHandle(state) },
        paneExpansionState = rememberPaneExpansionState(anchors = PaneAnchors),
    )
}

/** What a pane shows: a title, a few lines, and the buttons that move between the panes. */
@Composable
private fun PaneBody(
    title: String,
    lines: List<String>,
    backLabel: String? = null,
    onBack: (() -> Unit)? = null,
    forwardLabel: String? = null,
    onForward: (() -> Unit)? = null,
) {
    Surface(color = MaterialTheme.colorScheme.surfaceContainerLow, modifier = Modifier.fillMaxSize()) {
        Column(
            modifier = Modifier.padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            Text(text = title, style = MaterialTheme.typography.titleLarge)
            lines.forEach { line ->
                Text(text = line, style = MaterialTheme.typography.bodyMedium)
            }
            if (onForward != null && forwardLabel != null) {
                Button(onClick = onForward, modifier = Modifier.testTag("NAV-18-forward")) {
                    Text(text = forwardLabel)
                }
            }
            if (onBack != null && backLabel != null) {
                OutlinedButton(onClick = onBack, modifier = Modifier.testTag("NAV-18-back")) {
                    Text(text = backLabel)
                }
            }
        }
    }
}
