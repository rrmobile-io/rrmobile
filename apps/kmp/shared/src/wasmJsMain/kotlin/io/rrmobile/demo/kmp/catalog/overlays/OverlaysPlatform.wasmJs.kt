package io.rrmobile.demo.kmp.catalog.overlays

import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import kotlinx.browser.window

@Composable
internal actual fun SystemOverlayButtons(onResult: (String) -> Unit) {
    OutlinedButton(
        onClick = {
            // The browser draws the alert over the page, and the page waits until it is closed.
            window.alert("An alert from the browser")
            onResult("The browser's alert was shown and closed")
        },
        modifier = Modifier.testTag("OVL-14-alert"),
    ) {
        Text(text = "Show an alert")
    }
}

@Composable
internal actual fun ContextMenuAreaDemo(onResult: (String) -> Unit) {
}

@Composable
internal actual fun TooltipAreaDemo() {
}
