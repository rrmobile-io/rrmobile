package io.rrmobile.demo.kmp.catalog.buttons

import io.rrmobile.demo.kmp.resources.*
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.ButtonGroup
import androidx.compose.material3.ButtonGroupDefaults
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ElevatedButton
import androidx.compose.material3.ElevatedToggleButton
import androidx.compose.material3.FilledIconButton
import androidx.compose.material3.FilledIconToggleButton
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.FilledTonalIconButton
import androidx.compose.material3.FilledTonalIconToggleButton
import androidx.compose.material3.FilledTonalToggleButton
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.IconToggleButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.MultiChoiceSegmentedButtonRow
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedIconButton
import androidx.compose.material3.OutlinedIconToggleButton
import androidx.compose.material3.OutlinedToggleButton
import androidx.compose.material3.SegmentedButton
import androidx.compose.material3.SegmentedButtonDefaults
import androidx.compose.material3.SingleChoiceSegmentedButtonRow
import androidx.compose.material3.SplitButtonDefaults
import androidx.compose.material3.SplitButtonLayout
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.ToggleButton
import androidx.compose.material3.ToggleButtonDefaults
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.runtime.toMutableStateList
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.testTag
import org.jetbrains.compose.resources.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.catalog.components.Caption
import io.rrmobile.demo.kmp.catalog.components.Element
import io.rrmobile.demo.kmp.catalog.components.SectionPage

/**
 * Catalog section BTN: every button Compose has. Rows BTN-01 to BTN-11.
 * The floating action buttons (BTN-05 to BTN-07) are in FloatingButtons.kt.
 */
@Composable
fun ButtonsSectionScreen(
    onBack: () -> Unit,
    onOpenSettings: () -> Unit,
) {
    SectionPage(title = "Buttons", tag = "BTN", onBack = onBack, onOpenSettings = onOpenSettings) {
        CommonButtons()
        HorizontalDivider()
        IconButtons()
        HorizontalDivider()
        IconToggleButtons()
        HorizontalDivider()
        ToggleButtons()
        HorizontalDivider()
        FloatingButtons()
        HorizontalDivider()
        ExtendedFloatingButtons()
        HorizontalDivider()
        FloatingButtonMenu()
        HorizontalDivider()
        ButtonGroups()
        HorizontalDivider()
        SplitButtons()
        HorizontalDivider()
        SegmentedButtons()
        HorizontalDivider()
        MinimumTouchSize()
    }
}

private enum class ButtonKind(val label: String) {
    Filled("Filled"),
    Elevated("Elevated"),
    Tonal("Tonal"),
    Outlined("Outlined"),
    Text("Text"),
}

/** One of the five common buttons, so each variant row can show all five the same way. */
@Composable
private fun KindButton(
    kind: ButtonKind,
    tag: String,
    onClick: () -> Unit,
    enabled: Boolean = true,
    withIcon: Boolean = false,
) {
    val modifier = Modifier.testTag(tag)
    val padding = when {
        kind == ButtonKind.Text && withIcon -> ButtonDefaults.TextButtonWithIconContentPadding
        kind == ButtonKind.Text -> ButtonDefaults.TextButtonContentPadding
        withIcon -> ButtonDefaults.ButtonWithIconContentPadding
        else -> ButtonDefaults.ContentPadding
    }
    val content: @Composable RowScope.() -> Unit = {
        if (withIcon) {
            Icon(
                painter = painterResource(Res.drawable.ic_add),
                contentDescription = null,
                modifier = Modifier.size(ButtonDefaults.IconSize),
            )
            Spacer(Modifier.size(ButtonDefaults.IconSpacing))
        }
        Text(text = kind.label)
    }
    when (kind) {
        ButtonKind.Filled -> Button(onClick, modifier, enabled, contentPadding = padding, content = content)
        ButtonKind.Elevated -> ElevatedButton(onClick, modifier, enabled, contentPadding = padding, content = content)
        ButtonKind.Tonal -> FilledTonalButton(onClick, modifier, enabled, contentPadding = padding, content = content)
        ButtonKind.Outlined -> OutlinedButton(onClick, modifier, enabled, contentPadding = padding, content = content)
        ButtonKind.Text -> TextButton(onClick, modifier, enabled, contentPadding = padding, content = content)
    }
}

private val ButtonSizes: List<Pair<String, Dp>>
    get() = listOf(
        "Extra small" to ButtonDefaults.ExtraSmallContainerHeight,
        "Small" to ButtonDefaults.MinHeight,
        "Medium" to ButtonDefaults.MediumContainerHeight,
        "Large" to ButtonDefaults.LargeContainerHeight,
        "Extra large" to ButtonDefaults.ExtraLargeContainerHeight,
    )

@Composable
private fun CommonButtons() {
    Element(
        id = "BTN-01",
        title = "Button, ElevatedButton, FilledTonalButton, OutlinedButton, TextButton",
    ) {
        var taps by rememberSaveable { mutableIntStateOf(0) }
        val spacing = Arrangement.spacedBy(8.dp)

        Caption(text = "Enabled")
        FlowRow(horizontalArrangement = spacing) {
            ButtonKind.entries.forEach { kind ->
                KindButton(kind = kind, tag = "BTN-01-${kind.name.lowercase()}", onClick = { taps++ })
            }
        }
        Caption(text = "Disabled")
        FlowRow(horizontalArrangement = spacing) {
            ButtonKind.entries.forEach { kind ->
                KindButton(kind = kind, tag = "BTN-01-${kind.name.lowercase()}-disabled", onClick = {}, enabled = false)
            }
        }
        Caption(text = "With an icon")
        FlowRow(horizontalArrangement = spacing) {
            ButtonKind.entries.forEach { kind ->
                KindButton(kind = kind, tag = "BTN-01-${kind.name.lowercase()}-icon", onClick = { taps++ }, withIcon = true)
            }
        }
        Caption(text = "Taps: $taps")

        Caption(text = "The five expressive sizes")
        Column(verticalArrangement = spacing) {
            ButtonSizes.forEach { (name, height) ->
                Button(
                    onClick = { taps++ },
                    modifier = Modifier
                        .heightIn(min = height)
                        .testTag("BTN-01-size-${name.lowercase().replace(' ', '-')}"),
                    shapes = ButtonDefaults.shapesFor(height),
                    contentPadding = ButtonDefaults.contentPaddingFor(height, hasStartIcon = true),
                ) {
                    Icon(
                        painter = painterResource(Res.drawable.ic_shopping_bag),
                        contentDescription = null,
                        modifier = Modifier.size(ButtonDefaults.iconSizeFor(height)),
                    )
                    Spacer(Modifier.size(ButtonDefaults.iconSpacingFor(height)))
                    Text(text = name, style = ButtonDefaults.textStyleFor(height))
                }
            }
        }

        Caption(text = "Round and square. Hold one down: its corners change while it is pressed")
        Row(horizontalArrangement = spacing) {
            Button(
                onClick = { taps++ },
                modifier = Modifier.testTag("BTN-01-round"),
                shapes = ButtonDefaults.shapes(),
            ) { Text(text = "Round") }
            Button(
                onClick = { taps++ },
                modifier = Modifier.testTag("BTN-01-square"),
                shapes = ButtonDefaults.shapes(shape = ButtonDefaults.squareShape, pressedShape = ButtonDefaults.shape),
            ) { Text(text = "Square") }
            OutlinedButton(
                onClick = { taps++ },
                modifier = Modifier.testTag("BTN-01-square-outlined"),
                shapes = ButtonDefaults.shapes(shape = ButtonDefaults.squareShape, pressedShape = ButtonDefaults.shape),
            ) { Text(text = "Square") }
        }
    }
}

@Composable
private fun IconButtons() {
    Element(
        id = "BTN-02",
        title = "IconButton, FilledIconButton, FilledTonalIconButton, OutlinedIconButton",
        note = "Controls with an icon and no text. Each has a content description instead.",
    ) {
        var taps by rememberSaveable { mutableIntStateOf(0) }
        listOf(true, false).forEach { enabled ->
            val suffix = if (enabled) "" else "-disabled"
            Caption(text = if (enabled) "Enabled" else "Disabled")
            Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                val icon: @Composable () -> Unit = {
                    Icon(painter = painterResource(Res.drawable.ic_share), contentDescription = "Share")
                }
                IconButton(onClick = { taps++ }, modifier = Modifier.testTag("BTN-02-standard$suffix"), enabled = enabled, content = icon)
                FilledIconButton(onClick = { taps++ }, modifier = Modifier.testTag("BTN-02-filled$suffix"), enabled = enabled, content = icon)
                FilledTonalIconButton(onClick = { taps++ }, modifier = Modifier.testTag("BTN-02-tonal$suffix"), enabled = enabled, content = icon)
                OutlinedIconButton(onClick = { taps++ }, modifier = Modifier.testTag("BTN-02-outlined$suffix"), enabled = enabled, content = icon)
            }
        }
        Caption(text = "Taps: $taps")
    }
}

@Composable
private fun IconToggleButtons() {
    Element(
        id = "BTN-03",
        title = "IconToggleButton, FilledIconToggleButton, FilledTonalIconToggleButton, OutlinedIconToggleButton",
        note = "Tap to save or unsave. Two start checked.",
    ) {
        val checked = rememberSaveable { listOf(true, false, true, false).toMutableStateList() }
        Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            val icon: @Composable (Boolean) -> Unit = { isChecked ->
                Icon(
                    painter = painterResource(if (isChecked) Res.drawable.ic_bookmark else Res.drawable.ic_bookmark_border),
                    contentDescription = if (isChecked) "Saved" else "Not saved",
                )
            }
            IconToggleButton(checked[0], { checked[0] = it }, Modifier.testTag("BTN-03-standard")) { icon(checked[0]) }
            FilledIconToggleButton(checked[1], { checked[1] = it }, Modifier.testTag("BTN-03-filled")) { icon(checked[1]) }
            FilledTonalIconToggleButton(checked[2], { checked[2] = it }, Modifier.testTag("BTN-03-tonal")) { icon(checked[2]) }
            OutlinedIconToggleButton(checked[3], { checked[3] = it }, Modifier.testTag("BTN-03-outlined")) { icon(checked[3]) }
        }
        Caption(text = "Checked: " + checked.joinToString { if (it) "yes" else "no" })
    }
}

@Composable
private fun ToggleButtons() {
    Element(
        id = "BTN-04",
        title = "ToggleButton, ElevatedToggleButton, FilledTonalToggleButton, OutlinedToggleButton",
        note = "A checked button changes both its shape and its color.",
    ) {
        val checked = rememberSaveable { listOf(true, false, true, false).toMutableStateList() }
        val icon: @Composable (Boolean) -> Unit = { isChecked ->
            Icon(
                painter = painterResource(if (isChecked) Res.drawable.ic_favorite else Res.drawable.ic_favorite_border),
                contentDescription = null,
                modifier = Modifier.size(ToggleButtonDefaults.IconSize),
            )
            Spacer(Modifier.size(ToggleButtonDefaults.IconSpacing))
        }
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            ToggleButton(checked[0], { checked[0] = it }, Modifier.testTag("BTN-04-filled")) {
                icon(checked[0])
                Text(text = "Filled")
            }
            ElevatedToggleButton(checked[1], { checked[1] = it }, Modifier.testTag("BTN-04-elevated")) {
                icon(checked[1])
                Text(text = "Elevated")
            }
            FilledTonalToggleButton(checked[2], { checked[2] = it }, Modifier.testTag("BTN-04-tonal")) {
                icon(checked[2])
                Text(text = "Tonal")
            }
            OutlinedToggleButton(checked[3], { checked[3] = it }, Modifier.testTag("BTN-04-outlined")) {
                icon(checked[3])
                Text(text = "Outlined")
            }
        }
        Caption(text = "Checked: " + checked.joinToString { if (it) "yes" else "no" })
    }
}

@Composable
private fun ButtonGroups() {
    Element(
        id = "BTN-08",
        title = "ButtonGroup",
        note = "Press a button in the first group: it grows and its neighbors shrink.",
    ) {
        var starred by rememberSaveable { mutableStateOf(false) }
        var taps by rememberSaveable { mutableIntStateOf(0) }
        Caption(text = "Standard")
        ButtonGroup(
            overflowIndicator = { menuState -> ButtonGroupDefaults.OverflowIndicator(menuState = menuState) },
            modifier = Modifier.testTag("BTN-08-standard"),
        ) {
            clickableItem(onClick = { taps++ }, label = "Reply")
            clickableItem(onClick = { taps++ }, label = "Forward")
            toggleableItem(checked = starred, label = if (starred) "Starred" else "Star", onCheckedChange = { starred = it })
        }
        Caption(text = "Taps: $taps")

        val sizes = listOf("S", "M", "L", "XL")
        var selected by rememberSaveable { mutableIntStateOf(1) }
        Caption(text = "Connected: one choice at a time")
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .testTag("BTN-08-connected"),
            horizontalArrangement = Arrangement.spacedBy(ButtonGroupDefaults.ConnectedSpaceBetween),
        ) {
            sizes.forEachIndexed { index, label ->
                ToggleButton(
                    checked = selected == index,
                    onCheckedChange = { selected = index },
                    modifier = Modifier
                        .weight(1f)
                        .semantics { role = Role.RadioButton },
                    shapes = when (index) {
                        0 -> ButtonGroupDefaults.connectedLeadingButtonShapes()
                        sizes.lastIndex -> ButtonGroupDefaults.connectedTrailingButtonShapes()
                        else -> ButtonGroupDefaults.connectedMiddleButtonShapes()
                    },
                ) { Text(text = label) }
            }
        }
        Caption(text = "Selected size: ${sizes[selected]}")
    }
}

@Composable
private fun SplitButtons() {
    Element(
        id = "BTN-09",
        title = "SplitButtonLayout",
        note = "Two tap targets in one control: the main action, and an arrow that opens a menu.",
    ) {
        var lastAction by rememberSaveable { mutableStateOf("None yet") }

        Caption(text = "Filled")
        var filledOpen by rememberSaveable { mutableStateOf(false) }
        Box {
            SplitButtonLayout(
                leadingButton = {
                    SplitButtonDefaults.LeadingButton(
                        onClick = { lastAction = "Add to bag" },
                        modifier = Modifier.testTag("BTN-09-filled-leading"),
                    ) {
                        Icon(
                            painter = painterResource(Res.drawable.ic_shopping_bag),
                            contentDescription = null,
                            modifier = Modifier.size(SplitButtonDefaults.LeadingIconSize),
                        )
                        Spacer(Modifier.size(ButtonDefaults.IconSpacing))
                        Text(text = "Add to bag")
                    }
                },
                trailingButton = {
                    SplitButtonDefaults.TrailingButton(
                        checked = filledOpen,
                        onCheckedChange = { filledOpen = it },
                        modifier = Modifier
                            .testTag("BTN-09-filled-trailing")
                            .semantics {
                                stateDescription = if (filledOpen) "Expanded" else "Collapsed"
                                contentDescription = "More ways to add"
                            },
                    ) { MenuArrow(open = filledOpen) }
                },
            )
            DropdownMenu(expanded = filledOpen, onDismissRequest = { filledOpen = false }) {
                listOf("Add to wishlist", "Add as a gift").forEach { action ->
                    DropdownMenuItem(
                        text = { Text(text = action) },
                        onClick = {
                            lastAction = action
                            filledOpen = false
                        },
                    )
                }
            }
        }

        Caption(text = "Outlined")
        var outlinedOpen by rememberSaveable { mutableStateOf(false) }
        Box {
            SplitButtonLayout(
                leadingButton = {
                    SplitButtonDefaults.OutlinedLeadingButton(
                        onClick = { lastAction = "Send" },
                        modifier = Modifier.testTag("BTN-09-outlined-leading"),
                    ) { Text(text = "Send") }
                },
                trailingButton = {
                    SplitButtonDefaults.OutlinedTrailingButton(
                        checked = outlinedOpen,
                        onCheckedChange = { outlinedOpen = it },
                        modifier = Modifier
                            .testTag("BTN-09-outlined-trailing")
                            .semantics {
                                stateDescription = if (outlinedOpen) "Expanded" else "Collapsed"
                                contentDescription = "More ways to send"
                            },
                    ) { MenuArrow(open = outlinedOpen) }
                },
            )
            DropdownMenu(expanded = outlinedOpen, onDismissRequest = { outlinedOpen = false }) {
                listOf("Send later", "Save as draft").forEach { action ->
                    DropdownMenuItem(
                        text = { Text(text = action) },
                        onClick = {
                            lastAction = action
                            outlinedOpen = false
                        },
                    )
                }
            }
        }
        Caption(text = "Last action: $lastAction")
    }
}

/** The arrow of a split button. It turns over while the menu is open. */
@Composable
private fun MenuArrow(open: Boolean) {
    val rotation by animateFloatAsState(targetValue = if (open) 180f else 0f, label = "menu arrow")
    Icon(
        painter = painterResource(Res.drawable.ic_keyboard_arrow_down),
        contentDescription = null,
        modifier = Modifier
            .size(SplitButtonDefaults.TrailingIconSize)
            .graphicsLayer { rotationZ = rotation },
    )
}

@Composable
private fun SegmentedButtons() {
    Element(
        id = "BTN-10",
        title = "SingleChoiceSegmentedButtonRow, MultiChoiceSegmentedButtonRow, SegmentedButton",
    ) {
        val views = listOf("Day", "Week", "Month")
        var view by rememberSaveable { mutableIntStateOf(0) }
        Caption(text = "One choice, no icons")
        SingleChoiceSegmentedButtonRow(
            modifier = Modifier
                .fillMaxWidth()
                .testTag("BTN-10-single"),
        ) {
            views.forEachIndexed { index, label ->
                SegmentedButton(
                    selected = view == index,
                    onClick = { view = index },
                    shape = SegmentedButtonDefaults.itemShape(index = index, count = views.size),
                    icon = {},
                ) { Text(text = label) }
            }
        }

        var sort by rememberSaveable { mutableIntStateOf(1) }
        val sorts = listOf("Newest", "Price", "Rating")
        Caption(text = "One choice, with the check icon")
        SingleChoiceSegmentedButtonRow(
            modifier = Modifier
                .fillMaxWidth()
                .testTag("BTN-10-single-icon"),
        ) {
            sorts.forEachIndexed { index, label ->
                SegmentedButton(
                    selected = sort == index,
                    onClick = { sort = index },
                    shape = SegmentedButtonDefaults.itemShape(index = index, count = sorts.size),
                ) { Text(text = label) }
            }
        }

        val filters = listOf("Sale", "New", "In stock")
        val filterIcons = listOf(Res.drawable.ic_local_offer, Res.drawable.ic_star, Res.drawable.ic_store)
        val chosen = rememberSaveable { listOf(true, false, true).toMutableStateList() }
        Caption(text = "Several choices, with icons")
        MultiChoiceSegmentedButtonRow(
            modifier = Modifier
                .fillMaxWidth()
                .testTag("BTN-10-multi"),
        ) {
            filters.forEachIndexed { index, label ->
                SegmentedButton(
                    checked = chosen[index],
                    onCheckedChange = { chosen[index] = it },
                    shape = SegmentedButtonDefaults.itemShape(index = index, count = filters.size),
                    icon = {
                        SegmentedButtonDefaults.Icon(active = chosen[index]) {
                            Icon(
                                painter = painterResource(filterIcons[index]),
                                contentDescription = null,
                                modifier = Modifier.size(SegmentedButtonDefaults.IconSize),
                            )
                        }
                    },
                ) { Text(text = label) }
            }
        }
        Caption(
            text = "View: ${views[view]} · Sort: ${sorts[sort]} · Filters: " +
                filters.filterIndexed { index, _ -> chosen[index] }.joinToString().ifEmpty { "none" },
        )
    }
}

@Composable
private fun MinimumTouchSize() {
    Element(
        id = "BTN-11",
        title = "minimumInteractiveComponentSize",
        note = "Both icons are drawn 20 dp wide, and both accept a tap up to 14 dp outside the icon. " +
            "The outline shows the room each takes in the layout: the first takes 20 dp, and Compose " +
            "widens its touch area only when nothing else is under the finger. The second takes the " +
            "full 48 dp.",
    ) {
        var smallTaps by rememberSaveable { mutableIntStateOf(0) }
        var largeTaps by rememberSaveable { mutableIntStateOf(0) }
        val outline = MaterialTheme.colorScheme.outline
        Row(verticalAlignment = Alignment.CenterVertically) {
            Icon(
                painter = painterResource(Res.drawable.ic_close),
                contentDescription = "Dismiss, small touch area",
                modifier = Modifier
                    .testTag("BTN-11-small")
                    .border(width = 1.dp, color = outline)
                    .clickable { smallTaps++ }
                    .size(20.dp),
            )
            Spacer(Modifier.width(12.dp))
            Text(text = "20 dp in the layout. Taps: $smallTaps", modifier = Modifier.weight(1f))
        }
        Spacer(Modifier.size(8.dp))
        Row(verticalAlignment = Alignment.CenterVertically) {
            Icon(
                painter = painterResource(Res.drawable.ic_close),
                contentDescription = "Dismiss, large touch area",
                modifier = Modifier
                    .testTag("BTN-11-large")
                    .border(width = 1.dp, color = outline)
                    .clickable { largeTaps++ }
                    // The modifier grows the layout to the minimum touch size; the 20 dp size
                    // after it keeps the icon small inside that area.
                    .minimumInteractiveComponentSize()
                    .size(20.dp),
            )
            Spacer(Modifier.width(12.dp))
            Text(text = "48 dp in the layout. Taps: $largeTaps", modifier = Modifier.weight(1f))
        }
    }
}
