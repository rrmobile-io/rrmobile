package io.rrmobile.demo.kmp.catalog.overlays

import io.rrmobile.demo.kmp.resources.*
import androidx.compose.foundation.BasicTooltipBox
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberBasicTooltipState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.BasicAlertDialog
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.PlainTooltip
import androidx.compose.material3.RichTooltip
import androidx.compose.material3.Snackbar
import androidx.compose.material3.SnackbarDefaults
import androidx.compose.material3.SnackbarDuration
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.SnackbarResult
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TooltipAnchorPosition
import androidx.compose.material3.TooltipBox
import androidx.compose.material3.TooltipDefaults
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.rememberTooltipState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalSoftwareKeyboardController
import androidx.compose.ui.platform.testTag
import org.jetbrains.compose.resources.painterResource
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntRect
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import androidx.compose.ui.window.Popup
import androidx.compose.ui.window.PopupPositionProvider
import androidx.compose.ui.window.PopupProperties
import io.rrmobile.demo.kmp.catalog.components.Block
import io.rrmobile.demo.kmp.catalog.components.Caption
import io.rrmobile.demo.kmp.catalog.components.ChoiceChips
import io.rrmobile.demo.kmp.catalog.components.DemoFrame
import io.rrmobile.demo.kmp.catalog.components.Element
import io.rrmobile.demo.kmp.catalog.components.SectionPage
import io.rrmobile.demo.kmp.catalog.components.TargetNotice
import io.rrmobile.demo.kmp.platform.Target
import io.rrmobile.demo.kmp.platform.currentTarget
import kotlinx.coroutines.launch

/**
 * Catalog section OVL: dialogs, popups, menus, sheets, pickers, tooltips and snackbars. Rows
 * OVL-01 to OVL-14, and OVL-K01 and OVL-K02, which only desktop has. Most of them are drawn in a
 * window of their own, outside the app's main tree. Each row has a line of text in the page that says what happened last, so the result of an
 * overlay can still be read after it has closed.
 *
 * The menus and sheets (OVL-04 to OVL-07) are in MenusAndSheets.kt and the date and time pickers
 * (OVL-08 to OVL-10) in Pickers.kt. What only one target has (the system's own overlays of
 * OVL-14, and OVL-K01 and OVL-K02) is in OverlaysPlatform.kt and the files beside it.
 */
@Composable
fun OverlaysSectionScreen(onBack: () -> Unit, onOpenSettings: () -> Unit) {
    SectionPage(title = "Overlays", tag = "OVL", onBack = onBack, onOpenSettings = onOpenSettings) {
        AlertDialogs()
        HorizontalDivider()
        Dialogs()
        HorizontalDivider()
        Popups()
        HorizontalDivider()
        Menus()
        HorizontalDivider()
        CheckableMenus()
        HorizontalDivider()
        ModalSheets()
        HorizontalDivider()
        SheetsInThePage()
        HorizontalDivider()
        DatePickers()
        HorizontalDivider()
        TimePickers()
        HorizontalDivider()
        ScrollFields()
        HorizontalDivider()
        Tooltips()
        HorizontalDivider()
        BasicTooltips()
        HorizontalDivider()
        Snackbars()
        HorizontalDivider()
        SystemOverlays()
        HorizontalDivider()
        ContextMenus()
        HorizontalDivider()
        TooltipAreas()
    }
}

/** The line of a row that says what happened last. It stays in the page after the overlay closes. */
@Composable
internal fun ResultLine(text: String, tag: String, modifier: Modifier = Modifier) {
    Text(
        text = text,
        modifier = modifier
            .padding(top = 8.dp)
            .testTag(tag),
        style = MaterialTheme.typography.bodySmall,
        color = MaterialTheme.colorScheme.onSurfaceVariant,
    )
}

@Composable
private fun AlertDialogs() {
    Element(
        id = "OVL-01",
        title = "AlertDialog, BasicAlertDialog",
        note = "A dialog is a second window, with a scrim over the page behind it.",
    ) {
        var open by remember { mutableStateOf<String?>(null) }
        var result by remember { mutableStateOf("No dialog opened yet") }
        fun close(with: String) {
            open = null
            result = with
        }

        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            OutlinedButton(onClick = { open = "alert" }, modifier = Modifier.testTag("OVL-01-open-alert")) {
                Text(text = "Open AlertDialog")
            }
            OutlinedButton(onClick = { open = "basic" }, modifier = Modifier.testTag("OVL-01-open-basic")) {
                Text(text = "Open BasicAlertDialog")
            }
        }
        ResultLine(text = result, tag = "OVL-01-result")

        when (open) {
            "alert" -> AlertDialog(
                onDismissRequest = { close("AlertDialog: closed without an answer") },
                icon = { Icon(painter = painterResource(Res.drawable.ic_delete), contentDescription = null) },
                title = { Text(text = "Remove this item?") },
                text = { Text(text = "The linen shirt leaves your bag. You can add it again from the shop.") },
                confirmButton = {
                    TextButton(
                        onClick = { close("AlertDialog: Remove") },
                        modifier = Modifier.testTag("OVL-01-confirm"),
                    ) {
                        Text(text = "Remove")
                    }
                },
                dismissButton = {
                    TextButton(
                        onClick = { close("AlertDialog: Keep") },
                        modifier = Modifier.testTag("OVL-01-dismiss"),
                    ) {
                        Text(text = "Keep")
                    }
                },
            )

            "basic" -> BasicAlertDialog(onDismissRequest = { close("BasicAlertDialog: closed without an answer") }) {
                // Only the window comes from the library. The surface and what is on it are the app's.
                Surface(
                    shape = MaterialTheme.shapes.extraLarge,
                    color = MaterialTheme.colorScheme.surfaceContainerHigh,
                ) {
                    Column(modifier = Modifier.padding(24.dp)) {
                        Text(text = "BasicAlertDialog", style = MaterialTheme.typography.titleLarge)
                        Spacer(Modifier.height(12.dp))
                        Text(
                            text = "The library gives the window and its place on screen. This surface, " +
                                "the text and the button are the app's own.",
                            style = MaterialTheme.typography.bodyMedium,
                        )
                        Spacer(Modifier.height(16.dp))
                        TextButton(
                            onClick = { close("BasicAlertDialog: Got it") },
                            modifier = Modifier
                                .align(Alignment.End)
                                .testTag("OVL-01-basic-ok"),
                        ) {
                            Text(text = "Got it")
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun Dialogs() {
    Element(
        id = "OVL-02",
        title = "Dialog",
        note = "The plain dialog window with the app's own content: once as a card, once as a " +
            "dialog that fills the screen.",
    ) {
        var open by remember { mutableStateOf<String?>(null) }
        var result by remember { mutableStateOf("No dialog opened yet") }
        var gift by remember { mutableStateOf(false) }

        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            OutlinedButton(onClick = { open = "card" }, modifier = Modifier.testTag("OVL-02-open-card")) {
                Text(text = "Open Dialog")
            }
            OutlinedButton(onClick = { open = "full" }, modifier = Modifier.testTag("OVL-02-open-full")) {
                Text(text = "Open the full-screen dialog")
            }
        }
        ResultLine(text = result, tag = "OVL-02-result")

        when (open) {
            "card" -> Dialog(
                onDismissRequest = {
                    open = null
                    result = "Dialog: closed. Gift wrap is ${if (gift) "on" else "off"}"
                },
            ) {
                Surface(shape = MaterialTheme.shapes.large, color = MaterialTheme.colorScheme.surfaceContainerHigh) {
                    Column(modifier = Modifier.padding(20.dp)) {
                        Text(text = "Delivery options", style = MaterialTheme.typography.titleMedium)
                        Spacer(Modifier.height(8.dp))
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Text(text = "Gift wrap", modifier = Modifier.weight(1f))
                            Switch(
                                checked = gift,
                                onCheckedChange = { gift = it },
                                modifier = Modifier.testTag("OVL-02-gift"),
                            )
                        }
                        Spacer(Modifier.height(8.dp))
                        TextButton(
                            onClick = {
                                open = null
                                result = "Dialog: Done. Gift wrap is ${if (gift) "on" else "off"}"
                            },
                            modifier = Modifier
                                .align(Alignment.End)
                                .testTag("OVL-02-done"),
                        ) {
                            Text(text = "Done")
                        }
                    }
                }
            }

            "full" -> Dialog(
                onDismissRequest = {
                    open = null
                    result = "Full-screen dialog: closed with back"
                },
                properties = DialogProperties(usePlatformDefaultWidth = false),
            ) {
                Surface(modifier = Modifier.fillMaxSize(), color = MaterialTheme.colorScheme.background) {
                    Column {
                        TopAppBar(
                            title = { Text(text = "Write a review") },
                            navigationIcon = {
                                IconButton(
                                    onClick = {
                                        open = null
                                        result = "Full-screen dialog: closed with its close button"
                                    },
                                    modifier = Modifier.testTag("OVL-02-full-close"),
                                ) {
                                    Icon(
                                        painter = painterResource(Res.drawable.ic_close),
                                        contentDescription = "Close the dialog",
                                    )
                                }
                            },
                            actions = {
                                TextButton(
                                    onClick = {
                                        open = null
                                        result = "Full-screen dialog: Save"
                                    },
                                    modifier = Modifier.testTag("OVL-02-full-save"),
                                ) {
                                    Text(text = "Save")
                                }
                            },
                        )
                        Text(
                            text = "This dialog fills the window. It is still a second window: the " +
                                "page is behind it and the system back gesture closes it.",
                            modifier = Modifier.padding(24.dp),
                            style = MaterialTheme.typography.bodyLarge,
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun Popups() {
    Element(
        id = "OVL-03",
        title = "Popup",
        note = "A small window placed against its anchor. A tap outside it or the back gesture closes it.",
    ) {
        var shown by remember { mutableStateOf(false) }
        var place by remember { mutableIntStateOf(0) }
        val density = LocalDensity.current

        ChoiceChips(
            options = listOf("Below the button", "Above the button"),
            selected = place,
            onSelect = { place = it },
            tag = "OVL-03-place",
        )
        // Room above the button, so that a popup placed above it does not cover the chips.
        Spacer(Modifier.height(if (place == 1) 64.dp else 8.dp))
        Box {
            OutlinedButton(onClick = { shown = !shown }, modifier = Modifier.testTag("OVL-03-toggle")) {
                Text(text = "Show the popup")
            }
            if (shown) {
                val offset = with(density) {
                    if (place == 0) IntOffset(0, 52.dp.roundToPx()) else IntOffset(0, (-60).dp.roundToPx())
                }
                Popup(
                    alignment = Alignment.TopStart,
                    offset = offset,
                    onDismissRequest = { shown = false },
                    properties = PopupProperties(focusable = true),
                ) {
                    Surface(
                        modifier = Modifier.testTag("OVL-03-popup"),
                        shape = MaterialTheme.shapes.medium,
                        color = MaterialTheme.colorScheme.inverseSurface,
                        contentColor = MaterialTheme.colorScheme.inverseOnSurface,
                        shadowElevation = 6.dp,
                    ) {
                        Text(
                            text = "A popup anchored to its button",
                            modifier = Modifier
                                .widthIn(max = 240.dp)
                                .padding(horizontal = 16.dp, vertical = 12.dp),
                            style = MaterialTheme.typography.bodyMedium,
                        )
                    }
                }
            }
        }
        // Keeps the place a popup below the button opens into free of other content.
        Spacer(Modifier.height(if (place == 0) 56.dp else 0.dp))
        ResultLine(text = if (shown) "The popup is open" else "The popup is closed", tag = "OVL-03-result")
    }
}

@Composable
private fun Tooltips() {
    Element(
        id = "OVL-11",
        title = "TooltipBox, PlainTooltip, RichTooltip",
        note = "Long-press an icon to see its tooltip, or use the button beside it. The plain " +
            "tooltip leaves by itself; the rich one stays until it is dismissed.",
    ) {
        val scope = rememberCoroutineScope()
        val plainState = rememberTooltipState()
        val richState = rememberTooltipState(isPersistent = true)

        Row(verticalAlignment = Alignment.CenterVertically) {
            TooltipBox(
                positionProvider = TooltipDefaults.rememberTooltipPositionProvider(TooltipAnchorPosition.Above),
                tooltip = { PlainTooltip { Text(text = "Add to favorites") } },
                state = plainState,
            ) {
                IconButton(onClick = {}, modifier = Modifier.testTag("OVL-11-plain-anchor")) {
                    Icon(
                        painter = painterResource(Res.drawable.ic_favorite_border),
                        contentDescription = "Add to favorites",
                    )
                }
            }
            Spacer(Modifier.width(8.dp))
            OutlinedButton(
                onClick = { scope.launch { plainState.show() } },
                modifier = Modifier.testTag("OVL-11-plain-show"),
            ) {
                Text(text = "Show the plain tooltip")
            }
        }
        Spacer(Modifier.height(8.dp))
        Row(verticalAlignment = Alignment.CenterVertically) {
            TooltipBox(
                positionProvider = TooltipDefaults.rememberTooltipPositionProvider(TooltipAnchorPosition.Above),
                tooltip = {
                    RichTooltip(
                        title = { Text(text = "Size guide") },
                        action = {
                            TextButton(
                                onClick = { richState.dismiss() },
                                modifier = Modifier.testTag("OVL-11-rich-action"),
                            ) {
                                Text(text = "Got it")
                            }
                        },
                    ) {
                        Text(text = "Sizes follow the EU scale. Between two sizes, take the larger one.")
                    }
                },
                state = richState,
                hasAction = true,
            ) {
                IconButton(onClick = {}, modifier = Modifier.testTag("OVL-11-rich-anchor")) {
                    Icon(painter = painterResource(Res.drawable.ic_straighten), contentDescription = "Size guide")
                }
            }
            Spacer(Modifier.width(8.dp))
            OutlinedButton(
                onClick = { scope.launch { richState.show() } },
                modifier = Modifier.testTag("OVL-11-rich-show"),
            ) {
                Text(text = "Show the rich tooltip")
            }
        }
        ResultLine(
            text = "Plain tooltip: ${if (plainState.isVisible) "showing" else "hidden"}. " +
                "Rich tooltip: ${if (richState.isVisible) "showing" else "hidden"}",
            tag = "OVL-11-result",
        )
    }
}

/**
 * Places a tooltip above its anchor with their start edges in line, or below the anchor when
 * there is no room above.
 */
private class AboveAnchor(private val gap: Int) : PopupPositionProvider {
    override fun calculatePosition(
        anchorBounds: IntRect,
        windowSize: IntSize,
        layoutDirection: LayoutDirection,
        popupContentSize: IntSize,
    ): IntOffset {
        val x = if (layoutDirection == LayoutDirection.Ltr) {
            anchorBounds.left
        } else {
            anchorBounds.right - popupContentSize.width
        }
        val above = anchorBounds.top - popupContentSize.height - gap
        return IntOffset(
            x = x.coerceIn(0, (windowSize.width - popupContentSize.width).coerceAtLeast(0)),
            y = if (above >= 0) above else anchorBounds.bottom + gap,
        )
    }
}

@Composable
private fun BasicTooltips() {
    Element(
        id = "OVL-12",
        title = "BasicTooltipBox",
        note = "The tooltip from the foundation library. It has no Material look: its content " +
            "and its position are the app's own.",
    ) {
        val scope = rememberCoroutineScope()
        val state = rememberBasicTooltipState(isPersistent = false)
        val gap = with(LocalDensity.current) { 8.dp.roundToPx() }

        Row(verticalAlignment = Alignment.CenterVertically) {
            BasicTooltipBox(
                positionProvider = remember(gap) { AboveAnchor(gap) },
                tooltip = {
                    Box(
                        modifier = Modifier
                            .background(MaterialTheme.colorScheme.tertiary, RoundedCornerShape(4.dp))
                            .padding(horizontal = 12.dp, vertical = 8.dp),
                    ) {
                        Text(
                            text = "Free delivery over \$50",
                            color = MaterialTheme.colorScheme.onTertiary,
                            style = MaterialTheme.typography.labelLarge,
                        )
                    }
                },
                state = state,
            ) {
                Block(
                    label = "Long-press me",
                    modifier = Modifier
                        .height(40.dp)
                        .testTag("OVL-12-anchor"),
                    tone = 1,
                )
            }
            Spacer(Modifier.width(12.dp))
            OutlinedButton(
                onClick = { scope.launch { state.show() } },
                modifier = Modifier.testTag("OVL-12-show"),
            ) {
                Text(text = "Show the tooltip")
            }
        }
        ResultLine(text = "Tooltip: ${if (state.isVisible) "showing" else "hidden"}", tag = "OVL-12-result")
    }
}

@Composable
private fun Snackbars() {
    Element(
        id = "OVL-13",
        title = "Snackbar, SnackbarHost",
        note = "A snackbar is part of the main tree, drawn over the content for a short time. " +
            "A host shows one at a time; the others wait in a queue.",
    ) {
        val scope = rememberCoroutineScope()
        val host = remember { SnackbarHostState() }
        var result by remember { mutableStateOf("No snackbar shown yet") }
        fun show(message: String, action: String? = null, duration: SnackbarDuration = SnackbarDuration.Short) {
            scope.launch {
                val answer = host.showSnackbar(
                    message = message,
                    actionLabel = action,
                    withDismissAction = duration == SnackbarDuration.Indefinite,
                    duration = duration,
                )
                result = when (answer) {
                    SnackbarResult.ActionPerformed -> "$message: its action was tapped"
                    SnackbarResult.Dismissed -> "$message: dismissed"
                }
            }
        }

        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            OutlinedButton(onClick = { show("Added to your bag") }, modifier = Modifier.testTag("OVL-13-short")) {
                Text(text = "Short message")
            }
            OutlinedButton(
                onClick = { show("Removed from your bag", action = "Undo") },
                modifier = Modifier.testTag("OVL-13-action"),
            ) {
                Text(text = "With an action")
            }
            OutlinedButton(
                onClick = { show("You are offline", action = "Retry", duration = SnackbarDuration.Indefinite) },
                modifier = Modifier.testTag("OVL-13-indefinite"),
            ) {
                Text(text = "Until dismissed")
            }
            OutlinedButton(
                onClick = {
                    show("First of three")
                    show("Second of three")
                    show("Third of three")
                },
                modifier = Modifier.testTag("OVL-13-queue"),
            ) {
                Text(text = "Queue three")
            }
        }
        Spacer(Modifier.height(8.dp))
        DemoFrame(height = 180.dp) {
            Text(
                text = "Snackbars from the buttons above show at the bottom of this frame.",
                modifier = Modifier.padding(16.dp),
                style = MaterialTheme.typography.bodyMedium,
            )
            SnackbarHost(
                hostState = host,
                modifier = Modifier
                    .align(Alignment.BottomCenter)
                    .testTag("OVL-13-host"),
            )
        }
        ResultLine(text = result, tag = "OVL-13-result")

        Caption(text = "Snackbar drawn in place, with no host: plain, and with both actions on a new line")
        Snackbar(modifier = Modifier.testTag("OVL-13-static-plain")) {
            Text(text = "Your order is on its way")
        }
        Spacer(Modifier.height(8.dp))
        Snackbar(
            modifier = Modifier.testTag("OVL-13-static-actions"),
            // A TextButton has the theme's primary color, which is close to the snackbar's own
            // color. The host's snackbar gives its action this color instead.
            action = {
                TextButton(
                    onClick = {},
                    colors = ButtonDefaults.textButtonColors(contentColor = SnackbarDefaults.actionContentColor),
                ) {
                    Text(text = "Track")
                }
            },
            dismissAction = {
                IconButton(onClick = {}) {
                    Icon(painter = painterResource(Res.drawable.ic_close), contentDescription = "Dismiss")
                }
            },
            actionOnNewLine = true,
        ) {
            Text(text = "Order 1042 left the warehouse this morning and arrives on Friday")
        }
    }
}

@Composable
private fun SystemOverlays() {
    Element(
        id = "OVL-14",
        title = "System overlays",
        note = "These windows belong to the system, not to Compose and not to this app: " +
            when (currentTarget) {
                Target.Android -> "a toast, a permission dialog, the share sheet and the keyboard."
                Target.Ios -> "an alert, the share sheet and the keyboard."
                Target.Desktop -> "the system's dialog for choosing a file."
                Target.Web -> "the browser's alert, and the keyboard of a phone or a tablet."
            },
    ) {
        val keyboard = LocalSoftwareKeyboardController.current
        val focus = remember { FocusRequester() }
        var result by remember { mutableStateOf("Nothing opened yet") }
        var note by remember { mutableStateOf("") }
        // A desktop has no keyboard on its screen to ask for.
        val hasKeyboard = currentTarget != Target.Desktop

        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            // The overlays this target has: see OverlaysPlatform.kt.
            SystemOverlayButtons(onResult = { result = it })
            if (hasKeyboard) {
                OutlinedButton(
                    onClick = {
                        focus.requestFocus()
                        keyboard?.show()
                        result = "The keyboard was asked for"
                    },
                    modifier = Modifier.testTag("OVL-14-keyboard"),
                ) {
                    Text(text = "Show the keyboard")
                }
            }
        }
        ResultLine(text = result, tag = "OVL-14-result")
        if (currentTarget == Target.Android) {
            Caption(
                text = "The system asks for the camera only while the permission is neither granted " +
                    "nor refused for good. On Android 11 and later a second refusal is for good. After " +
                    "that the answer comes back at once, with no dialog.",
            )
        }
        if (hasKeyboard) {
            Spacer(Modifier.height(8.dp))
            OutlinedTextField(
                value = note,
                onValueChange = { note = it },
                modifier = Modifier
                    .fillMaxWidth()
                    .focusRequester(focus)
                    .testTag("OVL-14-field"),
                label = { Text(text = "A field for the keyboard") },
                singleLine = true,
            )
        }
    }
}

@Composable
private fun ContextMenus() {
    Element(
        id = "OVL-K01",
        title = "ContextMenuArea",
        note = "Desktop's menu for the right mouse button. It opens at the pointer, in a window of its own.",
    ) {
        if (currentTarget == Target.Desktop) {
            var result by remember { mutableStateOf("Nothing picked yet") }
            ContextMenuAreaDemo(onResult = { result = "Picked: $it" })
            ResultLine(text = result, tag = "OVL-K01-result")
        } else {
            TargetNotice(what = "ContextMenuArea", why = "is in Compose for desktop only")
        }
    }
}

@Composable
private fun TooltipAreas() {
    Element(
        id = "OVL-K02",
        title = "TooltipArea",
        note = "Desktop's tooltip: it shows while the mouse pointer rests on the area, at the pointer " +
            "or at a place beside the area. It has no look of its own; the content is the app's.",
    ) {
        if (currentTarget == Target.Desktop) {
            TooltipAreaDemo()
        } else {
            TargetNotice(what = "TooltipArea", why = "is in Compose for desktop only")
        }
    }
}
