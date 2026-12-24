package io.rrmobile.demo.kmp.ui.components

import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import io.rrmobile.demo.kmp.sdk.DemoMode

/**
 * The website's demo, for the app's root (sdk/DemoMode.kt): it stops the recording when the demo's
 * time is up, and then says so once, over whatever screen is in front. The replay is on the
 * website, and the visitor can go on using the app. It shows nothing without a demo.
 */
@Composable
fun DemoNotice() {
    if (!DemoMode.active) return
    LaunchedEffect(Unit) { DemoMode.stopWhenTimeIsUp() }

    var closed by rememberSaveable { mutableStateOf(false) }
    if (!DemoMode.ended || closed) return
    AlertDialog(
        onDismissRequest = { closed = true },
        modifier = Modifier.testTag("demo-ended-dialog"),
        title = { Text(text = "Time's up") },
        text = { Text(text = "Your replay is on www.rrmobile.io.") },
        confirmButton = {
            TextButton(onClick = { closed = true }, modifier = Modifier.testTag("demo-ended-ok")) { Text(text = "OK") }
        },
    )
}
