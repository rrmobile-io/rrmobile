package com.example.rrmobile.compose.catalog.sdk

import androidx.compose.animation.animateColor
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.scrollBy
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.catalog.components.DemoRow
import com.example.rrmobile.compose.catalog.components.DemoScreen
import com.example.rrmobile.compose.catalog.components.outlined
import com.example.rrmobile.compose.sdk.Recording
import com.example.rrmobile.rrBlock
import java.util.Locale
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive

private const val TILES = 12
private const val ROWS = 2_000

/**
 * SDK-07: a screen that changes on every frame, to see what recording it costs. Twelve tiles
 * turn, grow and change color, a progress bar runs without end, and a long list scrolls by
 * itself. Nothing moves until the switch is on.
 */
@Composable
fun StressTestScreen(onBack: () -> Unit, onOpenSettings: () -> Unit) {
    var running by rememberSaveable { mutableStateOf(false) }

    DemoScreen(title = "Stress test", onBack = onBack, onOpenSettings = onOpenSettings) { padding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .padding(horizontal = 24.dp)
                .testTag("SDK-07"),
        ) {
            Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.fillMaxWidth()) {
                Text(text = "Move everything", modifier = Modifier.weight(1f), style = MaterialTheme.typography.bodyLarge)
                Switch(checked = running, onCheckedChange = { running = it }, modifier = Modifier.testTag("SDK-07-run"))
            }
            Rates()
            Spacer(Modifier.height(12.dp))
            if (running) {
                LinearProgressIndicator(
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("SDK-07-progress"),
                )
                Spacer(Modifier.height(12.dp))
            }
            Tiles(running = running)
            Spacer(Modifier.height(12.dp))
            ScrollingList(running = running, modifier = Modifier.weight(1f))
        }
    }
}

/**
 * What the recorder emitted in the last second. Blocked, like the live log: it changes because
 * of events, so recording it would add events of its own.
 */
@Composable
private fun Rates() {
    var text by remember { mutableStateOf("Measuring...") }
    LaunchedEffect(Unit) {
        var events = Recording.events
        var bytes = Recording.bytes
        while (isActive) {
            delay(1_000)
            val nowEvents = Recording.events
            val nowBytes = Recording.bytes
            text = String.format(Locale.US, "%d events/s, %s/s. In total %d events, %s.", nowEvents - events, formatBytes(nowBytes - bytes), nowEvents, formatBytes(nowBytes))
            events = nowEvents
            bytes = nowBytes
        }
    }
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .outlined()
            .rrBlock()
            .padding(12.dp),
    ) {
        Text(text = text, modifier = Modifier.testTag("SDK-07-rates"), style = MaterialTheme.typography.bodySmall)
    }
}

@Composable
private fun Tiles(running: Boolean) {
    Column(verticalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.testTag("SDK-07-tiles")) {
        for (row in 0 until TILES / 4) {
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.fillMaxWidth()) {
                for (column in 0 until 4) {
                    Box(modifier = Modifier.weight(1f), contentAlignment = Alignment.Center) {
                        if (running) MovingTile(index = row * 4 + column) else StillTile()
                    }
                }
            }
        }
    }
}

@Composable
private fun StillTile() {
    Box(
        modifier = Modifier
            .size(56.dp)
            .background(MaterialTheme.colorScheme.primaryContainer, RoundedCornerShape(12.dp)),
    )
}

@Composable
private fun MovingTile(index: Int) {
    val transition = rememberInfiniteTransition(label = "tile")
    val turn by transition.animateFloat(
        initialValue = 0f,
        targetValue = 360f,
        animationSpec = infiniteRepeatable(tween(durationMillis = 1_400 + index * 90, easing = LinearEasing)),
        label = "turn",
    )
    val grow by transition.animateFloat(
        initialValue = 0.7f,
        targetValue = 1.1f,
        animationSpec = infiniteRepeatable(tween(durationMillis = 700 + index * 40), RepeatMode.Reverse),
        label = "grow",
    )
    val color by transition.animateColor(
        initialValue = MaterialTheme.colorScheme.primaryContainer,
        targetValue = MaterialTheme.colorScheme.tertiary,
        animationSpec = infiniteRepeatable(tween(durationMillis = 1_000 + index * 60), RepeatMode.Reverse),
        label = "color",
    )
    Box(
        modifier = Modifier
            .size(56.dp)
            .graphicsLayer {
                rotationZ = turn
                scaleX = grow
                scaleY = grow
            }
            .background(color, RoundedCornerShape(12.dp)),
    )
}

@Composable
private fun ScrollingList(running: Boolean, modifier: Modifier = Modifier) {
    val state = rememberLazyListState()
    LaunchedEffect(running) {
        var direction = 1f
        while (running && isActive) {
            // About 600 dp a second, and back again at either end.
            val moved = state.scrollBy(direction * 24f)
            if (moved == 0f) direction = -direction
            delay(16)
        }
    }
    LazyColumn(
        state = state,
        modifier = modifier
            .fillMaxWidth()
            .outlined()
            .testTag("SDK-07-list"),
    ) {
        items(count = ROWS, key = { it }) { index ->
            DemoRow(text = "Row ${index + 1}", tone = index % 4)
        }
    }
}
