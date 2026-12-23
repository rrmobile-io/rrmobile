package io.rrmobile.demo.kmp.catalog.overlays

import androidx.compose.foundation.ContextMenuArea
import androidx.compose.foundation.ContextMenuItem
import androidx.compose.foundation.TooltipArea
import androidx.compose.foundation.TooltipPlacement
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.DpOffset
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.catalog.components.Block
import java.awt.FileDialog
import java.awt.Frame
import java.awt.KeyboardFocusManager

@Composable
internal actual fun SystemOverlayButtons(onResult: (String) -> Unit) {
    OutlinedButton(
        onClick = {
            // The system's own dialog for choosing a file. Showing it waits here until it closes.
            val owner = KeyboardFocusManager.getCurrentKeyboardFocusManager().activeWindow as? Frame
            val dialog = FileDialog(owner, "Choose a file", FileDialog.LOAD)
            dialog.isVisible = true
            // The file's name is the user's own, so the page says only whether there is one.
            onResult(
                if (dialog.file != null) {
                    "The file dialog closed with a file chosen"
                } else {
                    "The file dialog closed with nothing chosen"
                },
            )
            dialog.dispose()
        },
        modifier = Modifier.testTag("OVL-14-file-dialog"),
    ) {
        Text(text = "Open a file dialog")
    }
}

@Composable
internal actual fun ContextMenuAreaDemo(onResult: (String) -> Unit) {
    ContextMenuArea(
        items = {
            listOf(
                ContextMenuItem("Edit") { onResult("Edit") },
                ContextMenuItem("Share") { onResult("Share") },
                ContextMenuItem("Delete") { onResult("Delete") },
            )
        },
    ) {
        Block(
            label = "Click me with the right mouse button",
            modifier = Modifier
                .fillMaxWidth()
                .height(72.dp)
                .testTag("OVL-K01-area"),
        )
    }
}

/** What both tooltips look like: desktop's TooltipArea has no look of its own. */
@Composable
private fun TooltipBody(text: String) {
    Surface(
        shape = MaterialTheme.shapes.extraSmall,
        color = MaterialTheme.colorScheme.inverseSurface,
        contentColor = MaterialTheme.colorScheme.inverseOnSurface,
        shadowElevation = 4.dp,
    ) {
        Text(
            text = text,
            modifier = Modifier.padding(horizontal = 8.dp, vertical = 4.dp),
            style = MaterialTheme.typography.bodySmall,
        )
    }
}

@Composable
internal actual fun TooltipAreaDemo() {
    FlowRow(
        horizontalArrangement = Arrangement.spacedBy(12.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        TooltipArea(
            tooltip = { TooltipBody(text = "Free delivery over \$50") },
            modifier = Modifier.testTag("OVL-K02-at-pointer"),
            delayMillis = 400,
            tooltipPlacement = TooltipPlacement.CursorPoint(offset = DpOffset(0.dp, 16.dp)),
        ) {
            Block(label = "Tooltip at the pointer", modifier = Modifier.height(40.dp))
        }
        TooltipArea(
            tooltip = { TooltipBody(text = "Returns within 30 days") },
            modifier = Modifier.testTag("OVL-K02-under-anchor"),
            delayMillis = 400,
            tooltipPlacement = TooltipPlacement.ComponentRect(
                anchor = Alignment.BottomCenter,
                alignment = Alignment.BottomCenter,
                offset = DpOffset(0.dp, 4.dp),
            ),
        ) {
            Block(label = "Tooltip under the block", modifier = Modifier.height(40.dp), tone = 1)
        }
    }
}
