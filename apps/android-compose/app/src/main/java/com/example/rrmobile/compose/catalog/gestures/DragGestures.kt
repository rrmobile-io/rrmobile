package com.example.rrmobile.compose.catalog.gestures

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.AnchoredDraggableState
import androidx.compose.foundation.gestures.DraggableAnchors
import androidx.compose.foundation.gestures.Orientation
import androidx.compose.foundation.gestures.anchoredDraggable
import androidx.compose.foundation.gestures.animateRotateBy
import androidx.compose.foundation.gestures.animateZoomBy
import androidx.compose.foundation.gestures.draggable
import androidx.compose.foundation.gestures.draggable2D
import androidx.compose.foundation.gestures.rememberDraggable2DState
import androidx.compose.foundation.gestures.rememberDraggableState
import androidx.compose.foundation.gestures.rememberTransformableState
import androidx.compose.foundation.gestures.transformable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.absoluteOffset
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.systemGestureExclusion
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.PointerId
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.catalog.components.Caption
import com.example.rrmobile.compose.catalog.components.DemoFrame
import com.example.rrmobile.compose.catalog.components.Element
import kotlinx.coroutines.launch
import java.util.Locale
import kotlin.math.roundToInt

@Composable
internal fun Drags() {
    Element(
        id = "GES-04",
        title = "draggable and draggable2D",
        note = "A knob that moves along one axis, and a block that moves in two.",
    ) {
        Caption(text = "draggable, sideways only")
        OneAxisDrag()
        Caption(text = "draggable2D, in any direction inside the frame")
        TwoAxisDrag()
    }
}

@Composable
private fun OneAxisDrag() {
    val density = LocalDensity.current
    val knob = 48.dp
    var moved by remember { mutableFloatStateOf(0f) }
    BoxWithConstraints(
        modifier = Modifier
            .fillMaxWidth()
            .height(knob)
            .systemGestureExclusion()
            .background(MaterialTheme.colorScheme.surfaceVariant, CircleShape),
    ) {
        val room = constraints.maxWidth - with(density) { knob.toPx() }
        val state = rememberDraggableState { delta -> moved = (moved + delta).coerceIn(0f, room) }
        Box(
            modifier = Modifier
                .offset { IntOffset(moved.roundToInt(), 0) }
                .size(knob)
                .background(MaterialTheme.colorScheme.primary, CircleShape)
                .draggable(
                    state = state,
                    orientation = Orientation.Horizontal,
                    // The knob moves towards the end of the line, which is on the left in a
                    // right-to-left layout.
                    reverseDirection = LocalLayoutDirection.current == LayoutDirection.Rtl,
                )
                .testTag("GES-04-knob"),
        )
    }
    val share = with(density) { moved.toDp().value.roundToInt() }
    Readout(text = "Knob $share dp from the start", tag = "GES-04-knob-state")
}

@Composable
private fun TwoAxisDrag() {
    val density = LocalDensity.current
    var position by remember { mutableStateOf(Offset.Zero) }
    val block = 64.dp
    DemoFrame(height = 180.dp, modifier = Modifier.systemGestureExclusion()) {
        BoxWithConstraints(modifier = Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
            val limitX = (constraints.maxWidth - with(density) { block.toPx() }) / 2
            val limitY = (constraints.maxHeight - with(density) { block.toPx() }) / 2
            val state = rememberDraggable2DState { delta ->
                position = Offset(
                    x = (position.x + delta.x).coerceIn(-limitX, limitX),
                    y = (position.y + delta.y).coerceIn(-limitY, limitY),
                )
            }
            Box(
                modifier = Modifier
                    .absoluteOffset { IntOffset(position.x.roundToInt(), position.y.roundToInt()) }
                    .size(block)
                    .background(MaterialTheme.colorScheme.tertiary, MaterialTheme.shapes.medium)
                    .draggable2D(state = state)
                    .testTag("GES-04-block"),
            )
        }
    }
    Readout(text = "Block moved ${dpText(position)} from the middle", tag = "GES-04-block-state")
}

private enum class Stop(val label: String) { Start("start"), Middle("middle"), End("end") }

@Composable
internal fun Anchors() {
    Element(
        id = "GES-05",
        title = "anchoredDraggable",
        note = "A knob with three resting places. Let go between two and it slides to the nearer one, " +
            "or to the next one after a quick flick.",
    ) {
        val density = LocalDensity.current
        val knob = 56.dp
        val state = rememberSaveable(saver = AnchoredDraggableState.Saver()) {
            AnchoredDraggableState(initialValue = Stop.Start)
        }
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(knob)
                .systemGestureExclusion()
                .background(MaterialTheme.colorScheme.surfaceVariant, CircleShape)
                .onSizeChanged { size ->
                    val room = size.width - with(density) { knob.toPx() }
                    state.updateAnchors(
                        DraggableAnchors {
                            Stop.Start at 0f
                            Stop.Middle at room / 2
                            Stop.End at room
                        },
                    )
                },
        ) {
            Row(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(horizontal = 16.dp),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Stop.entries.forEach { stop ->
                    Box(
                        modifier = Modifier
                            .size(8.dp)
                            .background(MaterialTheme.colorScheme.outline, CircleShape),
                    )
                }
            }
            Box(
                modifier = Modifier
                    .offset { IntOffset(state.offset.takeUnless { it.isNaN() }?.roundToInt() ?: 0, 0) }
                    .size(knob)
                    .background(MaterialTheme.colorScheme.primary, CircleShape)
                    .anchoredDraggable(
                        state = state,
                        reverseDirection = LocalLayoutDirection.current == LayoutDirection.Rtl,
                        orientation = Orientation.Horizontal,
                    )
                    .testTag("GES-05-knob"),
            )
        }
        Readout(
            text = "Resting at the ${state.settledValue.label}; heading for the ${state.targetValue.label}",
            tag = "GES-05-state",
        )
    }
}

@Composable
internal fun Transformable() {
    Element(
        id = "GES-06",
        title = "transformable",
        note = "Two fingers zoom, turn and move the card; one finger moves it. The buttons do the " +
            "same through the state, for when no second finger is at hand.",
    ) {
        val scope = rememberCoroutineScope()
        var zoom by remember { mutableFloatStateOf(1f) }
        var turn by remember { mutableFloatStateOf(0f) }
        var move by remember { mutableStateOf(Offset.Zero) }
        val state = rememberTransformableState { _, zoomChange, panChange, rotationChange ->
            zoom = (zoom * zoomChange).coerceIn(0.5f, 3f)
            turn += rotationChange
            move += panChange
        }
        DemoFrame(height = 240.dp, contentAlignment = Alignment.Center, modifier = Modifier.systemGestureExclusion()) {
            Box(
                modifier = Modifier
                    .graphicsLayer {
                        scaleX = zoom
                        scaleY = zoom
                        rotationZ = turn
                        translationX = move.x
                        translationY = move.y
                    }
                    .transformable(state = state)
                    .size(width = 160.dp, height = 100.dp)
                    .background(MaterialTheme.colorScheme.secondary, MaterialTheme.shapes.large)
                    .testTag("GES-06-card"),
                contentAlignment = Alignment.Center,
            ) {
                Text(text = "Pinch me", color = MaterialTheme.colorScheme.onSecondary)
            }
        }
        Row(
            modifier = Modifier.padding(top = 8.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            OutlinedButton(
                onClick = { scope.launch { state.animateZoomBy(1.5f) } },
                modifier = Modifier.testTag("GES-06-zoom"),
            ) {
                Text(text = "Zoom")
            }
            OutlinedButton(
                onClick = { scope.launch { state.animateRotateBy(45f) } },
                modifier = Modifier.testTag("GES-06-turn"),
            ) {
                Text(text = "Turn")
            }
            OutlinedButton(
                onClick = { zoom = 1f; turn = 0f; move = Offset.Zero },
                modifier = Modifier.testTag("GES-06-reset"),
            ) {
                Text(text = "Reset")
            }
        }
        Readout(
            text = "Zoom ${String.format(Locale.US, "%.2f", zoom)}x, turned ${turn.roundToInt()} degrees, " +
                "moved ${dpText(move)}",
            tag = "GES-06-state",
        )
    }
}

@Composable
internal fun ManyFingers() {
    Element(
        id = "GES-07",
        title = "Several fingers",
        note = "Each finger on the frame gets a circle of its own color, drawn on a Canvas.",
    ) {
        val fingers = remember { mutableStateMapOf<PointerId, Offset>() }
        var most by remember { mutableIntStateOf(0) }
        val colors = with(MaterialTheme.colorScheme) { listOf(primary, tertiary, secondary, error, outline) }
        DemoFrame(
            height = 240.dp,
            modifier = Modifier
                .systemGestureExclusion()
                .pointerInput(Unit) {
                    awaitPointerEventScope {
                        while (true) {
                            val event = awaitPointerEvent()
                            event.changes.forEach { change ->
                                if (change.pressed) fingers[change.id] = change.position else fingers.remove(change.id)
                                change.consume()
                            }
                            if (fingers.size > most) most = fingers.size
                        }
                    }
                }
                .testTag("GES-07-canvas"),
        ) {
            Canvas(modifier = Modifier.fillMaxSize()) {
                fingers.forEach { (id, position) ->
                    drawCircle(
                        color = colors[(id.value % colors.size).toInt()],
                        radius = 36.dp.toPx(),
                        center = position,
                    )
                }
            }
            if (fingers.isEmpty()) {
                Text(
                    text = "Put three fingers or more here",
                    modifier = Modifier
                        .align(Alignment.Center)
                        .width(200.dp),
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }
        }
        Readout(text = "Fingers down: ${fingers.size}. Most at once: $most", tag = "GES-07-count")
    }
}
