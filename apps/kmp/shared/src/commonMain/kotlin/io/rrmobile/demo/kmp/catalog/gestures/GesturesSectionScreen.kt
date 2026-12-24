package io.rrmobile.demo.kmp.catalog.gestures

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Indication
import androidx.compose.foundation.IndicationNodeFactory
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.gestures.detectTransformGestures
import androidx.compose.foundation.interaction.InteractionSource
import androidx.compose.foundation.interaction.PressInteraction
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import io.rrmobile.demo.kmp.platform.fixed
import io.rrmobile.demo.kmp.platform.systemGestureExclusion
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.ripple
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.ContentDrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.node.DelegatableNode
import androidx.compose.ui.node.DrawModifierNode
import androidx.compose.ui.Modifier.Node
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.catalog.components.Caption
import io.rrmobile.demo.kmp.catalog.components.DemoFrame
import io.rrmobile.demo.kmp.catalog.components.Element
import io.rrmobile.demo.kmp.catalog.components.SectionPage
import kotlinx.coroutines.launch
import kotlin.math.roundToInt

/**
 * Catalog section GES: gestures and input. Rows GES-01 to GES-11, as in apps/android, and
 * GES-K01, which only this app has: what a mouse does, for the desktop and web targets.
 *
 * Every row says what it caught, in a line under it, so a replay can be compared with what the
 * finger did. The frames that take sideways drags are kept out of the system's back gesture with
 * `systemGestureExclusion`, except in GES-11, which is about that gesture.
 *
 * Taps and raw pointer input (GES-01 to GES-03) are here. Drags, anchors, two-finger gestures and
 * several fingers (GES-04 to GES-07) are in DragGestures.kt. Drag and drop, focus and hover, the
 * magnifier and the system gesture areas (GES-08 to GES-11) are in DropFocusAndEdges.kt. The
 * mouse (GES-K01) is in MouseInput.kt.
 */
@Composable
fun GesturesSectionScreen(onBack: () -> Unit, onOpenSettings: () -> Unit) {
    SectionPage(title = "Gestures and input", tag = "GES", onBack = onBack, onOpenSettings = onOpenSettings) {
        ClickAndIndication()
        HorizontalDivider()
        CombinedClicks()
        HorizontalDivider()
        RawPointerInput()
        HorizontalDivider()
        Drags()
        HorizontalDivider()
        Anchors()
        HorizontalDivider()
        Transformable()
        HorizontalDivider()
        ManyFingers()
        HorizontalDivider()
        DragAndDrop()
        HorizontalDivider()
        FocusAndHover()
        HorizontalDivider()
        Magnifiers()
        HorizontalDivider()
        SystemGestureAreas()
        HorizontalDivider()
        MouseInput()
    }
}

/** A line that says what a row caught. */
@Composable
internal fun Readout(text: String, tag: String, modifier: Modifier = Modifier) {
    Text(
        text = text,
        modifier = modifier
            .padding(top = 8.dp)
            .testTag(tag),
        style = MaterialTheme.typography.bodySmall,
        color = MaterialTheme.colorScheme.onSurfaceVariant,
    )
}

/** A position in pixels, written in dp, as "x, y". */
@Composable
internal fun dpText(offset: Offset): String {
    val density = LocalDensity.current.density
    return "${(offset.x / density).roundToInt()}, ${(offset.y / density).roundToInt()} dp"
}

@Composable
private fun ClickAndIndication() {
    Element(
        id = "GES-01",
        title = "clickable and indication",
        note = "The same clickable with three indications: Material's ripple, one made for this app " +
            "that draws a thick outline while pressed, and none.",
    ) {
        var ripple by rememberSaveable { mutableIntStateOf(0) }
        var custom by rememberSaveable { mutableIntStateOf(0) }
        var none by rememberSaveable { mutableIntStateOf(0) }
        Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            TapTarget(
                label = "Ripple",
                indication = ripple(),
                onClick = { ripple++ },
                modifier = Modifier
                    .weight(1f)
                    .testTag("GES-01-ripple"),
            )
            TapTarget(
                label = "Outline",
                indication = OutlineIndication(MaterialTheme.colorScheme.primary, corner = 16.dp),
                onClick = { custom++ },
                modifier = Modifier
                    .weight(1f)
                    .testTag("GES-01-custom"),
            )
            TapTarget(
                label = "None",
                indication = null,
                onClick = { none++ },
                modifier = Modifier
                    .weight(1f)
                    .testTag("GES-01-none"),
            )
        }
        Readout(text = "Taps: ripple $ripple, outline $custom, none $none", tag = "GES-01-taps")
    }
}

@Composable
private fun TapTarget(label: String, indication: Indication?, onClick: () -> Unit, modifier: Modifier = Modifier) {
    Box(
        modifier = modifier
            .height(72.dp)
            .clip(MaterialTheme.shapes.medium)
            .background(MaterialTheme.colorScheme.secondaryContainer)
            .clickable(interactionSource = null, indication = indication, onClick = onClick),
        contentAlignment = Alignment.Center,
    ) {
        Text(text = label, color = MaterialTheme.colorScheme.onSecondaryContainer)
    }
}

/**
 * An indication made for this app: an outline that grows while the element is pressed.
 *
 * @param corner the corner radius of the element's shape, which the outline follows
 */
private data class OutlineIndication(val color: Color, val corner: Dp) : IndicationNodeFactory {
    override fun create(interactionSource: InteractionSource): DelegatableNode =
        OutlineIndicationNode(interactionSource, color, corner)
}

private class OutlineIndicationNode(
    private val interactionSource: InteractionSource,
    private val color: Color,
    private val corner: Dp,
) : Node(), DrawModifierNode {
    private val width = Animatable(0f)

    override fun onAttach() {
        coroutineScope.launch {
            val presses = mutableListOf<PressInteraction.Press>()
            interactionSource.interactions.collect { interaction ->
                when (interaction) {
                    is PressInteraction.Press -> presses += interaction
                    is PressInteraction.Release -> presses -= interaction.press
                    is PressInteraction.Cancel -> presses -= interaction.press
                }
                val target = if (presses.isEmpty()) 0f else 1f
                launch { width.animateTo(target, tween(durationMillis = 150)) }
            }
        }
    }

    override fun ContentDrawScope.draw() {
        drawContent()
        val fraction = width.value
        if (fraction > 0f) {
            val stroke = 6.dp.toPx() * fraction
            val radius = (corner.toPx() - stroke / 2).coerceAtLeast(0f)
            drawRoundRect(
                color = color,
                topLeft = Offset(stroke / 2, stroke / 2),
                size = size.copy(width = size.width - stroke, height = size.height - stroke),
                cornerRadius = CornerRadius(radius),
                style = Stroke(width = stroke),
            )
        }
    }
}

@Composable
private fun CombinedClicks() {
    Element(
        id = "GES-02",
        title = "combinedClickable",
        note = "One element with three gestures: a tap, a double tap and a long press.",
    ) {
        var last by rememberSaveable { mutableStateOf("nothing yet") }
        var count by rememberSaveable { mutableIntStateOf(0) }
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(72.dp)
                .clip(MaterialTheme.shapes.medium)
                .background(MaterialTheme.colorScheme.tertiaryContainer)
                .combinedClickable(
                    onLongClick = { last = "long press"; count++ },
                    onDoubleClick = { last = "double tap"; count++ },
                    onClick = { last = "tap"; count++ },
                )
                .testTag("GES-02-target"),
            contentAlignment = Alignment.Center,
        ) {
            Text(text = "Tap, double tap or hold", color = MaterialTheme.colorScheme.onTertiaryContainer)
        }
        Readout(text = "Last gesture: $last. Gestures in all: $count", tag = "GES-02-last")
    }
}

@Composable
private fun RawPointerInput() {
    Element(
        id = "GES-03",
        title = "pointerInput",
        note = "Three frames that read the pointer themselves, with the gesture detectors of Compose.",
    ) {
        Caption(text = "detectTapGestures: a dot where the finger went down")
        TapFrame()
        Caption(text = "detectDragGestures: the finger draws a line")
        DrawFrame()
        Caption(text = "detectTransformGestures: one finger moves the block, two zoom and turn it")
        TransformFrame()
    }
}

@Composable
private fun TapFrame() {
    var mark by remember { mutableStateOf<Offset?>(null) }
    var kind by remember { mutableStateOf("Tap, double tap or hold anywhere in the frame") }
    val dot = 24.dp
    val dotPx = with(LocalDensity.current) { dot.toPx() }
    DemoFrame(
        height = 140.dp,
        modifier = Modifier
            .pointerInput(Unit) {
                detectTapGestures(
                    onDoubleTap = { mark = it; kind = "Double tap" },
                    onLongPress = { mark = it; kind = "Long press" },
                    onTap = { mark = it; kind = "Tap" },
                )
            }
            .testTag("GES-03-taps"),
    ) {
        mark?.let { at ->
            Box(
                modifier = Modifier
                    .offset { IntOffset((at.x - dotPx / 2).roundToInt(), (at.y - dotPx / 2).roundToInt()) }
                    .size(dot)
                    .background(MaterialTheme.colorScheme.primary, CircleShape),
            )
        }
    }
    Readout(
        text = mark?.let { "$kind at ${dpText(it)}" } ?: kind,
        tag = "GES-03-taps-last",
    )
}

@Composable
private fun DrawFrame() {
    val lines = remember { mutableStateListOf<List<Offset>>() }
    val current = remember { mutableStateListOf<Offset>() }
    val color = MaterialTheme.colorScheme.primary
    DemoFrame(
        height = 180.dp,
        modifier = Modifier
            .systemGestureExclusion()
            .pointerInput(Unit) {
                detectDragGestures(
                    onDragStart = { current.clear(); current += it },
                    onDragEnd = {
                        // Twenty lines at most, so the frame never holds an endless drawing.
                        if (lines.size == 20) lines.removeAt(0)
                        lines += current.toList()
                        current.clear()
                    },
                    onDragCancel = { current.clear() },
                ) { change, _ ->
                    change.consume()
                    current += change.position
                }
            }
            .testTag("GES-03-draw"),
    ) {
        Canvas(modifier = Modifier.fillMaxSize()) {
            val stroke = Stroke(width = 4.dp.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round)
            (lines + listOf(current.toList())).forEach { points ->
                if (points.isEmpty()) return@forEach
                val path = Path().apply {
                    moveTo(points[0].x, points[0].y)
                    points.drop(1).forEach { lineTo(it.x, it.y) }
                }
                drawPath(path = path, color = color, style = stroke)
            }
        }
        if (lines.isNotEmpty()) {
            TextButton(
                onClick = { lines.clear() },
                modifier = Modifier
                    .align(Alignment.TopEnd)
                    .testTag("GES-03-clear"),
            ) {
                Text(text = "Clear")
            }
        }
    }
    Readout(text = "Lines drawn: ${lines.size}", tag = "GES-03-lines")
}

@Composable
private fun TransformFrame() {
    var zoom by remember { mutableFloatStateOf(1f) }
    var turn by remember { mutableFloatStateOf(0f) }
    var move by remember { mutableStateOf(Offset.Zero) }
    DemoFrame(
        height = 200.dp,
        contentAlignment = Alignment.Center,
        modifier = Modifier
            .systemGestureExclusion()
            .pointerInput(Unit) {
                detectTransformGestures { _, pan, gestureZoom, rotation ->
                    zoom = (zoom * gestureZoom).coerceIn(0.5f, 3f)
                    turn += rotation
                    move += pan
                }
            }
            .testTag("GES-03-transform"),
    ) {
        Box(
            modifier = Modifier
                .graphicsLayer {
                    scaleX = zoom
                    scaleY = zoom
                    rotationZ = turn
                    translationX = move.x
                    translationY = move.y
                }
                .size(width = 120.dp, height = 72.dp)
                .background(MaterialTheme.colorScheme.tertiary, MaterialTheme.shapes.medium),
            contentAlignment = Alignment.Center,
        ) {
            Text(text = "Block", color = MaterialTheme.colorScheme.onTertiary)
        }
        TextButton(
            onClick = { zoom = 1f; turn = 0f; move = Offset.Zero },
            modifier = Modifier
                .align(Alignment.TopEnd)
                .testTag("GES-03-reset"),
        ) {
            Text(text = "Reset")
        }
    }
    Readout(
        text = "Zoom ${zoom.fixed(2)}x, turned ${turn.roundToInt()} degrees, moved ${dpText(move)}",
        tag = "GES-03-transform-state",
    )
    Spacer(Modifier.height(4.dp))
}
