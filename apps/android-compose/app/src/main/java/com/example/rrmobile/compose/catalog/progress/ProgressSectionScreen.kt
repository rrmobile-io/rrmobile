package com.example.rrmobile.compose.catalog.progress

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.systemGestureExclusion
import androidx.compose.foundation.layout.width
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.CircularWavyProgressIndicator
import androidx.compose.material3.ContainedLoadingIndicator
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.LinearWavyProgressIndicator
import androidx.compose.material3.LoadingIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Slider
import androidx.compose.material3.SliderState
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.WavyProgressIndicatorDefaults
import androidx.compose.material3.rememberSliderState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.catalog.components.Caption
import com.example.rrmobile.compose.catalog.components.Element
import com.example.rrmobile.compose.catalog.components.SectionPage
import kotlin.math.roundToInt

/**
 * Catalog section PRG: progress and loading indicators. Rows PRG-01 to PRG-04.
 *
 * One slider at the top sets the value of every determinate sample, so a value can be held still
 * and compared across the indicators. One switch takes the endless samples off the page and
 * stops the waves of PRG-03: they animate for as long as they are shown, and with the switch
 * off nothing on this page moves.
 */
@Composable
fun ProgressSectionScreen(onBack: () -> Unit, onOpenSettings: () -> Unit) {
    // Steps of 5 percent.
    val slider = rememberSliderState(value = 0.4f, steps = 19)
    val progress = slider.value
    var running by rememberSaveable { mutableStateOf(true) }

    SectionPage(title = "Progress and loading", tag = "PRG", onBack = onBack, onOpenSettings = onOpenSettings) {
        Controls(slider = slider, running = running, onRunningChange = { running = it })
        HorizontalDivider()
        LinearIndicators(progress = progress, running = running)
        HorizontalDivider()
        CircularIndicators(progress = progress, running = running)
        HorizontalDivider()
        WavyIndicators(progress = progress, running = running)
        HorizontalDivider()
        LoadingIndicators(progress = progress, running = running)
    }
}

private fun percent(progress: Float): String = "${(progress * 100).roundToInt()} percent"

@Composable
private fun Controls(slider: SliderState, running: Boolean, onRunningChange: (Boolean) -> Unit) {
    Column(modifier = Modifier.padding(vertical = 16.dp)) {
        Text(
            text = "Value of the determinate samples: ${percent(slider.value)}",
            modifier = Modifier.testTag("PRG-value"),
            style = MaterialTheme.typography.bodyMedium,
        )
        Slider(
            state = slider,
            onValueChange = { slider.value = it },
            // The slider starts close to the screen edge, where a sideways drag would begin the
            // system back gesture.
            modifier = Modifier
                .systemGestureExclusion()
                .semantics { contentDescription = "Value of the determinate samples" }
                .testTag("PRG-slider"),
        )
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(
                text = "Show the endless samples",
                modifier = Modifier.weight(1f),
                style = MaterialTheme.typography.bodyMedium,
            )
            Switch(
                checked = running,
                onCheckedChange = onRunningChange,
                modifier = Modifier.testTag("PRG-running"),
            )
        }
        Caption(text = "Off: the endless samples leave the page and the waves stand still, so nothing moves")
    }
}

/** The place of an endless sample. It keeps its height when the sample is switched off. */
@Composable
private fun Endless(running: Boolean, height: Int, content: @Composable () -> Unit) {
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .height(height.dp),
        contentAlignment = Alignment.CenterStart,
    ) {
        if (running) {
            content()
        } else {
            Text(
                text = "Switched off",
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }
    }
}

@Composable
private fun LinearIndicators(progress: Float, running: Boolean) {
    Element(
        id = "PRG-01",
        title = "LinearProgressIndicator",
        note = "A track and a bar. The determinate one has a gap and a stop dot at the end of the track.",
    ) {
        Caption(text = "Determinate, at ${percent(progress)}")
        Spacer(Modifier.height(8.dp))
        LinearProgressIndicator(
            progress = { progress },
            modifier = Modifier
                .fillMaxWidth()
                .testTag("PRG-01-determinate"),
        )
        Spacer(Modifier.height(8.dp))
        Caption(text = "Indeterminate: two bars cross the track without end")
        Endless(running = running, height = 20) {
            LinearProgressIndicator(
                modifier = Modifier
                    .fillMaxWidth()
                    .testTag("PRG-01-indeterminate"),
            )
        }
    }
}

@Composable
private fun CircularIndicators(progress: Float, running: Boolean) {
    Element(
        id = "PRG-02",
        title = "CircularProgressIndicator",
        note = "An arc on a round track. The indeterminate one turns and changes its length without end.",
    ) {
        Row(horizontalArrangement = Arrangement.spacedBy(32.dp)) {
            Column {
                Caption(text = "Determinate")
                Spacer(Modifier.height(8.dp))
                CircularProgressIndicator(
                    progress = { progress },
                    modifier = Modifier.testTag("PRG-02-determinate"),
                )
            }
            Column {
                Caption(text = "Determinate, 64 dp")
                Spacer(Modifier.height(8.dp))
                CircularProgressIndicator(
                    progress = { progress },
                    modifier = Modifier
                        .size(64.dp)
                        .testTag("PRG-02-determinate-large"),
                    strokeWidth = 6.dp,
                )
            }
        }
        Caption(text = "Indeterminate")
        Endless(running = running, height = 56) {
            CircularProgressIndicator(modifier = Modifier.testTag("PRG-02-indeterminate"))
        }
    }
}

@Composable
private fun WavyIndicators(progress: Float, running: Boolean) {
    Element(
        id = "PRG-03",
        title = "LinearWavyProgressIndicator, CircularWavyProgressIndicator",
        note = "The bar is a wave, so its outline is not a rectangle or a plain arc. The wave " +
            "travels along the bar, also when the value stands still, and flattens near 0 and " +
            "100 percent.",
    ) {
        // The wave of a determinate indicator travels along the bar without end too. It stands
        // still while the endless samples are switched off, so that nothing on the page moves.
        Caption(text = "Linear, determinate, at ${percent(progress)}")
        Spacer(Modifier.height(8.dp))
        LinearWavyProgressIndicator(
            progress = { progress },
            modifier = Modifier
                .fillMaxWidth()
                .testTag("PRG-03-linear-determinate"),
            waveSpeed = if (running) WavyProgressIndicatorDefaults.LinearDeterminateWavelength else 0.dp,
        )
        Spacer(Modifier.height(8.dp))
        Caption(text = "Linear, indeterminate")
        Endless(running = running, height = 24) {
            LinearWavyProgressIndicator(
                modifier = Modifier
                    .fillMaxWidth()
                    .testTag("PRG-03-linear-indeterminate"),
            )
        }
        Row(horizontalArrangement = Arrangement.spacedBy(32.dp)) {
            Column {
                Caption(text = "Circular, determinate")
                Spacer(Modifier.height(8.dp))
                CircularWavyProgressIndicator(
                    progress = { progress },
                    modifier = Modifier.testTag("PRG-03-circular-determinate"),
                    waveSpeed = if (running) WavyProgressIndicatorDefaults.CircularWavelength else 0.dp,
                )
            }
            Column(modifier = Modifier.width(160.dp)) {
                Caption(text = "Circular, indeterminate")
                Endless(running = running, height = 56) {
                    CircularWavyProgressIndicator(modifier = Modifier.testTag("PRG-03-circular-indeterminate"))
                }
            }
        }
    }
}

@Composable
private fun LoadingIndicators(progress: Float, running: Boolean) {
    Element(
        id = "PRG-04",
        title = "LoadingIndicator, ContainedLoadingIndicator",
        note = "Experimental. One shape that turns and morphs through a list of shapes. The " +
            "contained one sits on a round container.",
    ) {
        Caption(text = "Running")
        Endless(running = running, height = 64) {
            Row(horizontalArrangement = Arrangement.spacedBy(32.dp), verticalAlignment = Alignment.CenterVertically) {
                LoadingIndicator(modifier = Modifier.testTag("PRG-04-loading"))
                ContainedLoadingIndicator(modifier = Modifier.testTag("PRG-04-contained"))
            }
        }
        Caption(text = "Held at ${percent(progress)}: the value picks a point of the morph")
        Spacer(Modifier.height(8.dp))
        Row(horizontalArrangement = Arrangement.spacedBy(32.dp), verticalAlignment = Alignment.CenterVertically) {
            LoadingIndicator(progress = { progress }, modifier = Modifier.testTag("PRG-04-loading-held"))
            ContainedLoadingIndicator(
                progress = { progress },
                modifier = Modifier.testTag("PRG-04-contained-held"),
            )
        }
    }
}
