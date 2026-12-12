package com.example.rrmobile.compose.catalog.sdk

import android.app.Application
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.material3.Button
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.catalog.components.Caption
import com.example.rrmobile.compose.catalog.components.ChoiceChips
import com.example.rrmobile.compose.catalog.components.DemoFrame
import com.example.rrmobile.compose.catalog.components.Element
import com.example.rrmobile.compose.catalog.components.OpenDemoButton
import com.example.rrmobile.compose.catalog.components.SectionPage
import com.example.rrmobile.compose.catalog.components.outlined
import com.example.rrmobile.compose.sdk.Recording
import com.example.rrmobile.compose.sdk.RecordingStatus
import com.example.rrmobile.rrBlock
import com.example.rrmobile.rrMask
import com.example.rrmobile.rrUnmask
import java.util.Locale

/**
 * Catalog section SDK: the controls of the SDK under test. Rows SDK-01 to SDK-07.
 *
 * The app starts recording when it starts. This page stops and starts it, tries the markers,
 * and shows what the recorder emits.
 */
@Composable
fun SdkSectionScreen(onBack: () -> Unit, onOpenSettings: () -> Unit, onOpenStressTest: () -> Unit) {
    SectionPage(title = "SDK controls", tag = "SDK", onBack = onBack, onOpenSettings = onOpenSettings) {
        SessionControl()
        HorizontalDivider()
        MarkerOnOneView()
        HorizontalDivider()
        NestedMarkers()
        HorizontalDivider()
        CustomEvents()
        HorizontalDivider()
        LiveEventLog()
        HorizontalDivider()
        ExportSession()
        HorizontalDivider()
        Element(
            id = "SDK-07",
            title = "Stress test",
            note = "A screen where everything moves at once: animations, an endless progress bar and a list " +
                "that scrolls by itself. It shows how many events and bytes the recorder emits each second.",
        ) {
            OpenDemoButton(text = "Open the stress test", tag = "SDK-07-open", onClick = onOpenStressTest)
        }
    }
}

/** The status line and the buttons that fit it. The settings sheet shows the same thing. */
@Composable
fun RecordingControls(modifier: Modifier = Modifier) {
    val application = LocalContext.current.applicationContext as Application
    val status = Recording.status
    Column(modifier = modifier) {
        Text(
            text = status.label,
            modifier = Modifier.testTag("SDK-01-status"),
            style = MaterialTheme.typography.titleMedium,
        )
        Text(
            text = when (status) {
                RecordingStatus.Recording -> "Recording ${Recording.recordingId}"
                RecordingStatus.Paused -> "Recording ${Recording.recordingId} is paused. Resume carries on with it."
                RecordingStatus.Stopped -> "Nothing is recorded. Start begins a new recording."
            },
            modifier = Modifier.testTag("SDK-01-recording"),
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
        Recording.lastError?.let { error ->
            Text(
                text = "Last SDK error: $error",
                modifier = Modifier.testTag("SDK-01-error"),
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.error,
            )
        }
        Spacer(Modifier.height(8.dp))
        FlowRow(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            when (status) {
                RecordingStatus.Recording -> {
                    Button(onClick = { Recording.pause() }, modifier = Modifier.testTag("SDK-01-pause")) { Text(text = "Pause") }
                    OutlinedButton(onClick = { Recording.stop() }, modifier = Modifier.testTag("SDK-01-stop")) { Text(text = "Stop") }
                }
                RecordingStatus.Paused -> {
                    Button(onClick = { Recording.start(application) }, modifier = Modifier.testTag("SDK-01-resume")) { Text(text = "Resume") }
                    OutlinedButton(onClick = { Recording.stop() }, modifier = Modifier.testTag("SDK-01-stop")) { Text(text = "Stop") }
                }
                RecordingStatus.Stopped -> {
                    Button(onClick = { Recording.start(application) }, modifier = Modifier.testTag("SDK-01-start")) { Text(text = "Start recording") }
                }
            }
        }
    }
}

@Composable
private fun SessionControl() {
    Element(
        id = "SDK-01",
        title = "Start, pause, resume, stop",
        note = "Pause is the uploader's stop(false): the recording is closed for now, and Resume carries on " +
            "under the same recording ID. Stop is stop(true): the next Start begins a new recording.",
    ) {
        RecordingControls()
        Caption(text = "Recordings are sent to")
        SelectionContainer {
            Text(
                text = Recording.serverUrl,
                modifier = Modifier.testTag("SDK-01-server"),
                style = MaterialTheme.typography.bodySmall.copy(fontFamily = FontFamily.Monospace),
            )
        }
    }
}

@Composable
private fun MarkerOnOneView() {
    var choice by rememberSaveable { mutableIntStateOf(0) }
    var note by rememberSaveable { mutableStateOf("Leave it with the neighbor at number 12") }
    Element(
        id = "SDK-02",
        title = "Mask this view, unmask this view",
        note = "With no marker, the text is recorded as it is and the typed value is masked. " +
            "rrMask masks both. rrUnmask records both as they are.",
    ) {
        ChoiceChips(
            options = listOf("No marker", "rrMask", "rrUnmask"),
            selected = choice,
            onSelect = { choice = it },
            tag = "SDK-02-marker",
        )
        Spacer(Modifier.height(12.dp))
        val marker = when (choice) {
            1 -> Modifier.rrMask()
            2 -> Modifier.rrUnmask()
            else -> Modifier
        }
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .outlined()
                .then(marker)
                .padding(16.dp)
                .testTag("SDK-02-view"),
        ) {
            Text(text = "Order 1042 is on its way.", modifier = Modifier.testTag("SDK-02-text"))
            Spacer(Modifier.height(8.dp))
            OutlinedTextField(
                value = note,
                onValueChange = { note = it },
                label = { Text(text = "Note for the driver") },
                modifier = Modifier
                    .fillMaxWidth()
                    .testTag("SDK-02-note"),
            )
        }
    }
}

@Composable
private fun NestedMarkers() {
    var inMasked by rememberSaveable { mutableStateOf("Blue, size M") }
    var inUnmasked by rememberSaveable { mutableStateOf("Gift wrap, please") }
    Element(
        id = "SDK-03",
        title = "Nested overrides",
        note = "A marker holds for everything inside its view, until a view inside carries the other marker.",
    ) {
        Caption(text = "rrMask outside, rrUnmask inside")
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .outlined()
                .rrMask()
                .padding(16.dp)
                .testTag("SDK-03-masked"),
        ) {
            Text(text = "Masked: this line is recorded as stars.")
            Spacer(Modifier.height(8.dp))
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .outlined()
                    .rrUnmask()
                    .padding(12.dp)
                    .testTag("SDK-03-masked-unmasked"),
            ) {
                Text(text = "Unmasked inside: this line is recorded as it is.")
                OutlinedTextField(
                    value = inMasked,
                    onValueChange = { inMasked = it },
                    label = { Text(text = "Unmasked input") },
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("SDK-03-unmasked-input"),
                )
            }
        }
        Caption(text = "rrUnmask outside, rrMask inside")
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .outlined()
                .rrUnmask()
                .padding(16.dp)
                .testTag("SDK-03-unmasked"),
        ) {
            Text(text = "Unmasked: this line is recorded as it is.")
            OutlinedTextField(
                value = inUnmasked,
                onValueChange = { inUnmasked = it },
                label = { Text(text = "Unmasked input") },
                modifier = Modifier
                    .fillMaxWidth()
                    .testTag("SDK-03-outer-input"),
            )
            Spacer(Modifier.height(8.dp))
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .outlined()
                    .rrMask()
                    .padding(12.dp)
                    .testTag("SDK-03-unmasked-masked"),
            ) {
                Text(text = "Masked inside: this line is recorded as stars.")
            }
        }
    }
}

@Composable
private fun CustomEvents() {
    var result by rememberSaveable { mutableStateOf("Nothing sent yet") }
    Element(
        id = "SDK-04",
        title = "Send custom event",
        note = "A custom event carries a tag and a payload of the app's own. A timeline marker is an " +
            "annotation, which a player shows on its timeline. A full snapshot can be asked for at any time.",
    ) {
        FlowRow(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            Button(
                onClick = { result = "Custom event demo-event, count ${Recording.sendDemoEvent()}" },
                modifier = Modifier.testTag("SDK-04-custom-event"),
            ) { Text(text = "Custom event") }
            OutlinedButton(
                onClick = { result = "Timeline marker ${Recording.addMarker()}" },
                modifier = Modifier.testTag("SDK-04-marker"),
            ) { Text(text = "Timeline marker") }
            OutlinedButton(
                onClick = {
                    Recording.takeFullSnapshot()
                    result = "Full snapshot asked for"
                },
                modifier = Modifier.testTag("SDK-04-snapshot"),
            ) { Text(text = "Full snapshot") }
        }
        Text(
            text = result,
            modifier = Modifier
                .padding(top = 8.dp)
                .testTag("SDK-04-result"),
            style = MaterialTheme.typography.bodySmall,
        )
    }
}

@Composable
private fun LiveEventLog() {
    Element(
        id = "SDK-05",
        title = "Live event log",
        note = "The newest events the recorder emitted, newest first. The log carries rrBlock, so it is " +
            "recorded as a placeholder. Without that, every new line would be a change to record, " +
            "and the log would record itself without end.",
    ) {
        DemoFrame(height = 260.dp, modifier = Modifier.rrBlock()) {
            EventLog(modifier = Modifier.padding(12.dp))
        }
    }
}

/** The counters and the newest events. Put it inside a blocked view. */
@Composable
fun EventLog(modifier: Modifier = Modifier, lines: Int = 12) {
    val log = Recording.log
    Column(modifier = modifier.testTag("SDK-05-log")) {
        Text(
            text = "${Recording.events} events, ${formatBytes(Recording.bytes)}",
            modifier = Modifier.testTag("SDK-05-total"),
            style = MaterialTheme.typography.labelLarge,
        )
        Spacer(Modifier.height(6.dp))
        if (log.isEmpty()) {
            Text(text = "No events yet.", style = MaterialTheme.typography.bodySmall)
        }
        for (line in log.asReversed().take(lines)) {
            Text(
                text = String.format(Locale.US, "%5s  %7.1f s  %s  %s", line.sequenceId?.toString() ?: "-", line.millis / 1000.0, line.kind, formatBytes(line.bytes.toLong())),
                style = MaterialTheme.typography.bodySmall.copy(fontFamily = FontFamily.Monospace),
                maxLines = 1,
            )
        }
    }
}

internal fun formatBytes(bytes: Long): String = when {
    bytes < 1024 -> "$bytes B"
    bytes < 1024 * 1024 -> String.format(Locale.US, "%.1f KB", bytes / 1024.0)
    else -> String.format(Locale.US, "%.2f MB", bytes / (1024.0 * 1024.0))
}

@Composable
private fun ExportSession() {
    val context = LocalContext.current
    var result by rememberSaveable { mutableStateOf("Not exported yet") }
    Element(
        id = "SDK-06",
        title = "Export session",
        note = "Writes the events of the current recording to a file, one wireframe-format event per line. " +
            "That is what the converter reads. Fetch the file with adb pull.",
    ) {
        Button(
            onClick = {
                val file = Recording.export(context)
                result = if (file == null) "Nothing to export" else "${file.absolutePath} (${formatBytes(file.length())})"
            },
            modifier = Modifier.testTag("SDK-06-export"),
        ) { Text(text = "Export") }
        SelectionContainer {
            Text(
                text = result,
                modifier = Modifier
                    .padding(top = 8.dp)
                    .testTag("SDK-06-result"),
                style = MaterialTheme.typography.bodySmall.copy(fontFamily = FontFamily.Monospace),
            )
        }
    }
}
