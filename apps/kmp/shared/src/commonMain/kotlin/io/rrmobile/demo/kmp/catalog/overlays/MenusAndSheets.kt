package io.rrmobile.demo.kmp.catalog.overlays

import io.rrmobile.demo.kmp.resources.*
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.material3.BottomSheet
import androidx.compose.material3.BottomSheetScaffold
import androidx.compose.material3.CheckableDropdownMenuItem
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuGroup
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.DropdownMenuPopup
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.ListItem
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.MenuAnchorPosition
import androidx.compose.material3.MenuDefaults
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Scrim
import androidx.compose.material3.SelectableDropdownMenuItem
import androidx.compose.material3.SheetValue
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.rememberBottomSheetScaffoldState
import androidx.compose.material3.rememberBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import org.jetbrains.compose.resources.DrawableResource
import org.jetbrains.compose.resources.painterResource
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.PopupProperties
import io.rrmobile.demo.kmp.catalog.components.Caption
import io.rrmobile.demo.kmp.catalog.components.DemoFrame
import io.rrmobile.demo.kmp.catalog.components.DemoRow
import io.rrmobile.demo.kmp.catalog.components.Element
import kotlinx.coroutines.launch

/** A leading or trailing icon of a menu item, at the size the menu expects. */
@Composable
private fun MenuIcon(icon: DrawableResource, leading: Boolean = true) {
    Icon(
        painter = painterResource(icon),
        contentDescription = null,
        modifier = Modifier.size(if (leading) MenuDefaults.LeadingIconSize else MenuDefaults.TrailingIconSize),
    )
}

/** OVL-04: the classic menu, and the newer menu made of a popup, groups and a submenu. */
@Composable
internal fun Menus() {
    Element(
        id = "OVL-04",
        title = "DropdownMenu, DropdownMenuItem, DropdownMenuGroup, DropdownMenuPopup",
        note = "DropdownMenu is the menu in one piece. DropdownMenuPopup is only the window; " +
            "groups go inside it, and a second popup beside an item makes a submenu.",
    ) {
        var result by remember { mutableStateOf("Nothing picked yet") }

        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            Box {
                var expanded by remember { mutableStateOf(false) }
                fun pick(item: String) {
                    expanded = false
                    result = "DropdownMenu: $item"
                }
                OutlinedButton(onClick = { expanded = true }, modifier = Modifier.testTag("OVL-04-open-menu")) {
                    Text(text = "Open DropdownMenu")
                }
                DropdownMenu(expanded = expanded, onDismissRequest = { expanded = false }) {
                    DropdownMenuItem(
                        text = { Text(text = "Edit") },
                        onClick = { pick("Edit") },
                        modifier = Modifier.testTag("OVL-04-edit"),
                        leadingIcon = { MenuIcon(Res.drawable.ic_edit) },
                    )
                    DropdownMenuItem(
                        text = { Text(text = "Share") },
                        onClick = { pick("Share") },
                        leadingIcon = { MenuIcon(Res.drawable.ic_share) },
                        trailingIcon = { MenuIcon(Res.drawable.ic_chevron_right, leading = false) },
                    )
                    HorizontalDivider()
                    DropdownMenuItem(
                        text = { Text(text = "Delete") },
                        onClick = { pick("Delete") },
                        leadingIcon = { MenuIcon(Res.drawable.ic_delete) },
                    )
                    DropdownMenuItem(
                        text = { Text(text = "Archive (turned off)") },
                        onClick = {},
                        enabled = false,
                    )
                }
            }
            Box {
                var expanded by remember { mutableStateOf(false) }
                fun pick(item: String) {
                    expanded = false
                    result = "Grouped menu: $item"
                }
                OutlinedButton(onClick = { expanded = true }, modifier = Modifier.testTag("OVL-04-open-grouped")) {
                    Text(text = "Open the grouped menu")
                }
                DropdownMenuPopup(expanded = expanded, onDismissRequest = { expanded = false }) {
                    DropdownMenuGroup(shapes = MenuDefaults.groupShape(0, 2)) {
                        MenuDefaults.DropdownMenuGroupLabel { Text(text = "Order 1042") }
                        HorizontalDivider(modifier = Modifier.padding(MenuDefaults.HorizontalDividerPadding))
                        DropdownMenuItem(
                            onClick = { pick("Track") },
                            text = { Text(text = "Track") },
                            shape = MenuDefaults.leadingItemShape,
                            modifier = Modifier.testTag("OVL-04-track"),
                            leadingIcon = { MenuIcon(Res.drawable.ic_local_shipping) },
                        )
                        Box {
                            var submenu by remember { mutableStateOf(false) }
                            DropdownMenuItem(
                                onClick = { submenu = !submenu },
                                text = { Text(text = "Return") },
                                shape = MenuDefaults.trailingItemShape,
                                modifier = Modifier.testTag("OVL-04-return"),
                                leadingIcon = { MenuIcon(Res.drawable.ic_receipt) },
                                trailingContent = { MenuIcon(Res.drawable.ic_chevron_right, leading = false) },
                                supportingText = { Text(text = "Opens a submenu") },
                            )
                            DropdownMenuPopup(
                                expanded = submenu,
                                onDismissRequest = { submenu = false },
                                popupPositionProvider = MenuDefaults.rememberDropdownMenuPopupPositionProvider(
                                    MenuAnchorPosition.End,
                                ),
                                properties = PopupProperties(focusable = false),
                            ) {
                                DropdownMenuGroup(shapes = MenuDefaults.groupShape(0, 1)) {
                                    DropdownMenuItem(
                                        onClick = { pick("Return by post") },
                                        text = { Text(text = "By post") },
                                        shape = MenuDefaults.leadingItemShape,
                                        modifier = Modifier.testTag("OVL-04-by-post"),
                                    )
                                    DropdownMenuItem(
                                        onClick = { pick("Return in a store") },
                                        text = { Text(text = "In a store") },
                                        shape = MenuDefaults.trailingItemShape,
                                    )
                                }
                            }
                        }
                    }
                    Spacer(Modifier.height(MenuDefaults.GroupSpacing))
                    DropdownMenuGroup(shapes = MenuDefaults.groupShape(1, 2)) {
                        DropdownMenuItem(
                            onClick = { pick("Addresses") },
                            text = { Text(text = "Addresses") },
                            shape = MenuDefaults.leadingItemShape,
                            leadingIcon = { MenuIcon(Res.drawable.ic_location_on) },
                        )
                        DropdownMenuItem(
                            onClick = { pick("Log out") },
                            text = { Text(text = "Log out") },
                            shape = MenuDefaults.trailingItemShape,
                            leadingIcon = { MenuIcon(Res.drawable.ic_logout) },
                        )
                    }
                }
            }
        }
        ResultLine(text = result, tag = "OVL-04-result")
    }
}

/** OVL-05: menu items that keep a state. The menu stays open while they change. */
@Composable
internal fun CheckableMenus() {
    Element(
        id = "OVL-05",
        title = "CheckableDropdownMenuItem, SelectableDropdownMenuItem",
        note = "Checkable items switch on and off one by one. Selectable items are a group where " +
            "one is chosen. The menu stays open while they change.",
    ) {
        val sorts = listOf("Newest", "Price", "Rating")
        var expanded by remember { mutableStateOf(false) }
        var inStock by remember { mutableStateOf(true) }
        var onSale by remember { mutableStateOf(false) }
        var sort by remember { mutableIntStateOf(0) }

        Box {
            OutlinedButton(onClick = { expanded = true }, modifier = Modifier.testTag("OVL-05-open")) {
                Text(text = "Open the menu")
            }
            DropdownMenuPopup(expanded = expanded, onDismissRequest = { expanded = false }) {
                DropdownMenuGroup(shapes = MenuDefaults.groupShape(0, 2)) {
                    MenuDefaults.DropdownMenuGroupLabel { Text(text = "Show") }
                    CheckableDropdownMenuItem(
                        checked = inStock,
                        onCheckedChange = { inStock = it },
                        text = { Text(text = "In stock only") },
                        shapes = MenuDefaults.itemShape(0, 2),
                        modifier = Modifier.testTag("OVL-05-in-stock"),
                        checkedLeadingIcon = { MenuIcon(Res.drawable.ic_check) },
                    )
                    CheckableDropdownMenuItem(
                        checked = onSale,
                        onCheckedChange = { onSale = it },
                        text = { Text(text = "On sale") },
                        shapes = MenuDefaults.itemShape(1, 2),
                        modifier = Modifier.testTag("OVL-05-on-sale"),
                        checkedLeadingIcon = { MenuIcon(Res.drawable.ic_check) },
                    )
                }
                Spacer(Modifier.height(MenuDefaults.GroupSpacing))
                DropdownMenuGroup(shapes = MenuDefaults.groupShape(1, 2)) {
                    MenuDefaults.DropdownMenuGroupLabel { Text(text = "Sort by") }
                    sorts.forEachIndexed { index, label ->
                        SelectableDropdownMenuItem(
                            selected = sort == index,
                            onClick = { sort = index },
                            text = { Text(text = label) },
                            shapes = MenuDefaults.itemShape(index, sorts.size),
                            modifier = Modifier.testTag("OVL-05-sort-${label.lowercase()}"),
                            selectedLeadingIcon = { MenuIcon(Res.drawable.ic_check) },
                        )
                    }
                }
            }
        }
        val checked = listOfNotNull("In stock only".takeIf { inStock }, "On sale".takeIf { onSale })
        ResultLine(
            text = "Checked: ${if (checked.isEmpty()) "none" else checked.joinToString()}. Selected: ${sorts[sort]}",
            tag = "OVL-05-result",
        )
    }
}

/** OVL-06: the sheet in a window of its own. */
@Composable
internal fun ModalSheets() {
    Element(
        id = "OVL-06",
        title = "ModalBottomSheet",
        note = "A sheet in its own window, over a scrim. It follows the finger: drag it up to " +
            "full height, or down to close it.",
    ) {
        val slots = listOf("Today, 6 to 8 pm", "Tomorrow, 8 to 10 am", "Tomorrow, 2 to 4 pm", "Friday, 8 to 10 am") +
            List(16) { "Next week, slot ${it + 1}" }
        var open by remember { mutableStateOf<String?>(null) }
        var result by remember { mutableStateOf("No sheet opened yet") }

        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            OutlinedButton(onClick = { open = "half" }, modifier = Modifier.testTag("OVL-06-open-half")) {
                Text(text = "Open at half height")
            }
            OutlinedButton(onClick = { open = "full" }, modifier = Modifier.testTag("OVL-06-open-full")) {
                Text(text = "Open at full height")
            }
        }
        ResultLine(text = result, tag = "OVL-06-result")

        val kind = open
        if (kind != null) {
            // A new state for each kind: the full-height sheet has no half-height stop.
            key(kind) {
                val scope = rememberCoroutineScope()
                val sheetState = rememberBottomSheetState(
                    initialValue = SheetValue.Hidden,
                    enabledValues = if (kind == "full") {
                        setOf(SheetValue.Hidden, SheetValue.Expanded)
                    } else {
                        setOf(SheetValue.Hidden, SheetValue.PartiallyExpanded, SheetValue.Expanded)
                    },
                )
                ModalBottomSheet(
                    onDismissRequest = {
                        open = null
                        result = "Sheet closed with nothing picked"
                    },
                    sheetState = sheetState,
                ) {
                    Text(
                        text = "Pick a delivery slot",
                        modifier = Modifier.padding(horizontal = 24.dp, vertical = 8.dp),
                        style = MaterialTheme.typography.titleMedium,
                    )
                    LazyColumn(modifier = Modifier.testTag("OVL-06-list")) {
                        items(count = slots.size, key = { it }) { index ->
                            ListItem(
                                modifier = Modifier.clickable {
                                    result = "Picked: ${slots[index]}"
                                    scope.launch { sheetState.hide() }.invokeOnCompletion {
                                        if (!sheetState.isVisible) open = null
                                    }
                                },
                            ) {
                                Text(text = slots[index])
                            }
                        }
                    }
                }
            }
        }
    }
}

/** OVL-07: the two sheets that live in the main tree. */
@Composable
internal fun SheetsInThePage() {
    Element(
        id = "OVL-07",
        title = "BottomSheetScaffold, BottomSheet",
        note = "Both sheets are part of the main tree, not a window. BottomSheetScaffold keeps " +
            "its sheet peeking under the content. BottomSheet (experimental) is the bare sheet.",
    ) {
        Caption(text = "BottomSheetScaffold: the sheet peeks; drag it up or use the button")
        DemoFrame(height = 360.dp) {
            val scope = rememberCoroutineScope()
            val scaffoldState = rememberBottomSheetScaffoldState()
            val expanded = scaffoldState.bottomSheetState.targetValue == SheetValue.Expanded
            BottomSheetScaffold(
                sheetContent = {
                    Column(modifier = Modifier.fillMaxWidth()) {
                        Text(
                            text = "3 stores near you",
                            modifier = Modifier.padding(horizontal = 16.dp),
                            style = MaterialTheme.typography.titleSmall,
                        )
                        Spacer(Modifier.height(16.dp))
                        repeat(3) { DemoRow(text = "Store ${it + 1}", tone = it) }
                        Spacer(Modifier.height(16.dp))
                    }
                },
                modifier = Modifier.testTag("OVL-07-scaffold"),
                scaffoldState = scaffoldState,
                sheetPeekHeight = 80.dp,
            ) { padding ->
                Column(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(padding)
                        .padding(16.dp),
                ) {
                    Text(
                        text = if (expanded) "The sheet is expanded" else "The sheet is peeking",
                        modifier = Modifier.testTag("OVL-07-scaffold-state"),
                        style = MaterialTheme.typography.bodyMedium,
                    )
                    Spacer(Modifier.height(8.dp))
                    OutlinedButton(
                        onClick = {
                            scope.launch {
                                if (expanded) {
                                    scaffoldState.bottomSheetState.partialExpand()
                                } else {
                                    scaffoldState.bottomSheetState.expand()
                                }
                            }
                        },
                        modifier = Modifier.testTag("OVL-07-scaffold-toggle"),
                    ) {
                        Text(text = if (expanded) "Fold the sheet" else "Expand the sheet")
                    }
                }
            }
        }

        Caption(text = "BottomSheet: shown over a scrim that this app adds itself")
        DemoFrame(height = 320.dp) {
            var show by remember { mutableStateOf(false) }
            val sheetState = rememberBottomSheetState(
                initialValue = SheetValue.Hidden,
                enabledValues = setOf(SheetValue.Hidden, SheetValue.Expanded),
            )
            Column(modifier = Modifier.padding(16.dp)) {
                Text(
                    text = if (show) "The sheet is shown" else "The sheet is hidden",
                    modifier = Modifier.testTag("OVL-07-sheet-state"),
                    style = MaterialTheme.typography.bodyMedium,
                )
                Spacer(Modifier.height(8.dp))
                OutlinedButton(onClick = { show = true }, modifier = Modifier.testTag("OVL-07-sheet-show")) {
                    Text(text = "Show the sheet")
                }
            }
            if (show) {
                Scrim(contentDescription = "Close the sheet", onClick = { show = false })
                // No alignment: the sheet places itself at the bottom of the frame.
                BottomSheet(
                    modifier = Modifier.testTag("OVL-07-sheet"),
                    state = sheetState,
                    onDismissRequest = { show = false },
                ) {
                    Column(modifier = Modifier.padding(horizontal = 24.dp)) {
                        Text(text = "Size guide", style = MaterialTheme.typography.titleMedium)
                        Spacer(Modifier.height(8.dp))
                        Text(
                            text = "Drag the sheet down, tap the scrim or use the button to close it.",
                            style = MaterialTheme.typography.bodyMedium,
                        )
                        TextButton(
                            onClick = { show = false },
                            modifier = Modifier
                                .align(Alignment.End)
                                .testTag("OVL-07-sheet-close"),
                        ) {
                            Text(text = "Close")
                        }
                        Spacer(Modifier.height(16.dp))
                    }
                }
            }
            LaunchedEffect(show) {
                if (show) sheetState.show() else sheetState.hide()
            }
        }
    }
}
