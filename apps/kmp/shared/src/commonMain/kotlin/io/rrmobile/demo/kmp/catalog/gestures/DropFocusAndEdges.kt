package io.rrmobile.demo.kmp.catalog.gestures

import io.rrmobile.demo.kmp.resources.*
import io.rrmobile.demo.kmp.platform.BackHandler
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.draganddrop.dragAndDropSource
import androidx.compose.foundation.draganddrop.dragAndDropTarget
import androidx.compose.foundation.focusGroup
import androidx.compose.foundation.focusable
import androidx.compose.foundation.gestures.Orientation
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.gestures.draggable
import androidx.compose.foundation.gestures.rememberDraggableState
import androidx.compose.foundation.hoverable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsHoveredAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.absoluteOffset
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.systemGestures
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import io.rrmobile.demo.kmp.platform.systemGestureExclusion
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.AbsoluteAlignment
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draganddrop.DragAndDropEvent
import androidx.compose.ui.draganddrop.DragAndDropTarget
import androidx.compose.ui.draganddrop.DragAndDropTransferData
import androidx.compose.ui.draw.clip
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.focus.onFocusChanged
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.isSpecified
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.layout.layout
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.testTag
import org.jetbrains.compose.resources.painterResource
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.catalog.components.Caption
import io.rrmobile.demo.kmp.catalog.components.Element
import io.rrmobile.demo.kmp.catalog.components.TargetNotice
import io.rrmobile.demo.kmp.platform.Target
import io.rrmobile.demo.kmp.platform.currentTarget
import kotlin.math.roundToInt

private val Fruits = listOf("Apple", "Pear", "Plum")

/*
 * Drag and drop hands its data to the system, and each system has its own form for it: a ClipData
 * on Android, drag items on iOS, an AWT transferable on desktop, a DataTransfer in a browser. So
 * these three are written once per target, in DropFocusAndEdges.<target>.kt; the row is shared.
 */

/** What a dragged fruit carries: its name as plain text, in the form this target's drag and drop takes. */
internal expect fun fruitTransferData(fruit: String): DragAndDropTransferData

/** True when the drag carries plain text, which is all the basket takes. */
internal expect fun DragAndDropEvent.carriesText(): Boolean

/** The plain text a drop carries, or null when it has none that can be read at once. */
internal expect fun DragAndDropEvent.droppedText(): String?

@Composable
internal fun DragAndDrop() {
    Element(
        id = "GES-08",
        title = "Drag and drop",
        note = "Hold a fruit, then drag it into the basket. While it moves, the dragged copy is drawn " +
            "by the system above every window, not by the app.",
    ) {
        var basket by rememberSaveable { mutableStateOf(listOf<String>()) }
        var over by remember { mutableStateOf(false) }
        // The fruit of a drag that started in this row. The text the drop carries is read first;
        // this is for a target whose drop cannot give its text back at once.
        var dragged by remember { mutableStateOf<String?>(null) }
        val target = remember {
            object : DragAndDropTarget {
                override fun onDrop(event: DragAndDropEvent): Boolean {
                    val fruit = event.droppedText() ?: dragged ?: return false
                    basket = basket + fruit
                    return true
                }

                override fun onEntered(event: DragAndDropEvent) {
                    over = true
                }

                override fun onExited(event: DragAndDropEvent) {
                    over = false
                }

                override fun onEnded(event: DragAndDropEvent) {
                    over = false
                    dragged = null
                }
            }
        }
        Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            Fruits.forEach { fruit ->
                val ownCopy = fruit == "Plum"
                val copyColor = MaterialTheme.colorScheme.tertiary
                val transfer = { _: Offset ->
                    dragged = fruit
                    fruitTransferData(fruit)
                }
                Box(
                    modifier = Modifier
                        .weight(1f)
                        .height(56.dp)
                        .clip(MaterialTheme.shapes.medium)
                        .background(MaterialTheme.colorScheme.secondaryContainer)
                        .then(
                            if (ownCopy) {
                                Modifier.dragAndDropSource(
                                    drawDragDecoration = { drawCircle(color = copyColor) },
                                    transferData = transfer,
                                )
                            } else {
                                Modifier.dragAndDropSource(transferData = transfer)
                            },
                        )
                        .testTag("GES-08-${fruit.lowercase()}"),
                    contentAlignment = Alignment.Center,
                ) {
                    Text(text = fruit, color = MaterialTheme.colorScheme.onSecondaryContainer)
                }
            }
        }
        Caption(text = "The plum draws its own dragged copy, a plain circle; the others are copied as they look")
        Box(
            modifier = Modifier
                .padding(top = 8.dp)
                .fillMaxWidth()
                .height(96.dp)
                .clip(MaterialTheme.shapes.medium)
                .background(MaterialTheme.colorScheme.surfaceVariant)
                .then(
                    if (over) {
                        Modifier.border(3.dp, MaterialTheme.colorScheme.primary, MaterialTheme.shapes.medium)
                    } else {
                        Modifier
                    },
                )
                .dragAndDropTarget(
                    shouldStartDragAndDrop = { it.carriesText() || dragged != null },
                    target = target,
                )
                .testTag("GES-08-basket"),
            contentAlignment = Alignment.Center,
        ) {
            Text(
                text = when {
                    over -> "Let go to drop it here"
                    basket.isEmpty() -> "Basket"
                    else -> "Basket: " + basket.joinToString(", ")
                },
                modifier = Modifier.padding(horizontal = 16.dp),
            )
        }
        Row(verticalAlignment = Alignment.CenterVertically) {
            Readout(
                text = "Fruits in the basket: ${basket.size}",
                tag = "GES-08-count",
                modifier = Modifier.weight(1f),
            )
            if (basket.isNotEmpty()) {
                TextButton(onClick = { basket = emptyList() }, modifier = Modifier.testTag("GES-08-empty")) {
                    Text(text = "Empty the basket")
                }
            }
        }
    }
}

@Composable
internal fun FocusAndHover() {
    Element(
        id = "GES-09",
        title = "focusable, focusGroup and hoverable",
        note = "Six boxes that take the focus, in two groups. With a hardware keyboard, Tab moves " +
            "through them and the arrow keys move inside a group. The last box answers a mouse pointer.",
    ) {
        var focused by remember { mutableStateOf<String?>(null) }
        val first = remember { FocusRequester() }
        listOf("A", "B").forEach { group ->
            Row(
                modifier = Modifier
                    .focusGroup()
                    .padding(vertical = 4.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                (1..3).forEach { number ->
                    val name = "$group$number"
                    FocusBox(
                        name = name,
                        onFocusChange = { isFocused ->
                            if (isFocused) focused = name else if (focused == name) focused = null
                        },
                        modifier = Modifier
                            .weight(1f)
                            .then(if (name == "A1") Modifier.focusRequester(first) else Modifier),
                    )
                }
            }
        }
        Row(verticalAlignment = Alignment.CenterVertically) {
            Readout(
                text = "Focused: ${focused ?: "none"}",
                tag = "GES-09-focused",
                modifier = Modifier.weight(1f),
            )
            OutlinedButton(onClick = { first.requestFocus() }, modifier = Modifier.testTag("GES-09-focus-first")) {
                Text(text = "Focus A1")
            }
        }
        Caption(text = "hoverable")
        val source = remember { MutableInteractionSource() }
        val hovered by source.collectIsHoveredAsState()
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(64.dp)
                .hoverable(interactionSource = source)
                .background(
                    if (hovered) MaterialTheme.colorScheme.tertiaryContainer else MaterialTheme.colorScheme.surfaceVariant,
                    MaterialTheme.shapes.medium,
                )
                .testTag("GES-09-hover"),
            contentAlignment = Alignment.Center,
        ) {
            Text(text = if (hovered) "A pointer is over this box" else "Move a mouse pointer over this box")
        }
    }
}

@Composable
private fun FocusBox(name: String, onFocusChange: (Boolean) -> Unit, modifier: Modifier = Modifier) {
    var isFocused by remember { mutableStateOf(false) }
    val color = if (isFocused) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.outlineVariant
    Box(
        modifier = modifier
            .height(56.dp)
            .onFocusChanged {
                isFocused = it.isFocused
                onFocusChange(it.isFocused)
            }
            .focusable()
            .border(width = if (isFocused) 3.dp else 1.dp, color = color, shape = MaterialTheme.shapes.small)
            .testTag("GES-09-$name"),
        contentAlignment = Alignment.Center,
    ) {
        Text(text = name)
    }
}

/**
 * The picture of GES-10 with [Modifier.magnifier][androidx.compose.foundation.magnifier] over
 * [sourceCenter], where this target's Compose has that modifier. Null where it has none: as of
 * Compose Multiplatform 1.13 only Android does.
 */
internal expect fun Modifier.pictureMagnifier(sourceCenter: () -> Offset): Modifier?

@Composable
internal fun Magnifiers() {
    Element(
        id = "GES-10",
        title = "Magnifier",
        note = when (currentTarget) {
            Target.Android -> "The platform's magnifier shows an enlarged copy of the screen in a window of its own, " +
                "above the app. Android 9 or newer; older versions show none."
            Target.Ios -> "The platform's magnifier shows an enlarged copy of the screen above the app. iOS " +
                "shows its own while a text selection is dragged."
            Target.Desktop, Target.Web -> "A magnifier shows an enlarged copy of the screen under a finger. " +
                "A pointer hides nothing, so this target has none."
        },
    ) {
        Caption(text = "Text selection: hold a word, then drag one of the handles")
        SelectionContainer {
            Text(
                text = "Session replay records the screen as structure: each text, box and picture with " +
                    "its place and size. A magnifier is a copy of pixels, so it is never part of that structure.",
                modifier = Modifier.testTag("GES-10-text"),
                style = MaterialTheme.typography.bodyLarge,
            )
        }
        Caption(text = "Modifier.magnifier: hold the picture and move the finger")
        var center by remember { mutableStateOf(Offset.Unspecified) }
        val magnifier = Modifier.pictureMagnifier { center }
        if (magnifier == null) {
            TargetNotice(what = "Modifier.magnifier", why = "is in Compose for Android only")
            return@Element
        }
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(160.dp)
                .clip(MaterialTheme.shapes.medium)
                .systemGestureExclusion()
                .pointerInput(Unit) {
                    detectDragGestures(
                        onDragStart = { center = it },
                        onDragEnd = { center = Offset.Unspecified },
                        onDragCancel = { center = Offset.Unspecified },
                    ) { change, _ ->
                        change.consume()
                        center = change.position
                    }
                }
                .then(magnifier)
                .testTag("GES-10-picture"),
        ) {
            Image(
                painter = painterResource(Res.drawable.catalog_pattern),
                contentDescription = null,
                modifier = Modifier.fillMaxSize(),
                contentScale = ContentScale.Crop,
            )
        }
        Readout(
            text = if (center.isSpecified) "Magnifying around ${dpText(center)}" else "Not magnifying",
            tag = "GES-10-state",
        )
    }
}

@Composable
internal fun SystemGestureAreas() {
    Element(
        id = "GES-11",
        title = "System gesture areas",
        note = "With gesture navigation, a swipe that starts at the left or right edge of the screen is " +
            "the system's back gesture, and the app never receives it. Both tracks reach the screen " +
            "edges; only the second takes its edges back with systemGestureExclusion. Android grants " +
            "at most 200 dp of each edge.",
    ) {
        if (currentTarget != Target.Android) {
            // The row is about Android's back gesture from the edges and the modifier that holds it off.
            TargetNotice(what = "systemGestureExclusion", why = "holds off Android's back gesture from the screen edges")
            return@Element
        }
        val density = LocalDensity.current
        val direction = LocalLayoutDirection.current
        val gestures = WindowInsets.systemGestures
        val left = with(density) { gestures.getLeft(density, direction).toDp() }
        val right = with(density) { gestures.getRight(density, direction).toDp() }
        Readout(
            text = if (left == 0.dp && right == 0.dp) {
                "No edge areas: the phone uses navigation buttons"
            } else {
                "Edge areas of the back gesture: left ${left.value.roundToInt()} dp, right ${right.value.roundToInt()} dp"
            },
            tag = "GES-11-areas",
        )
        Caption(text = "No exclusion: a swipe from the edge goes back")
        EdgeTrack(excluded = false, leftArea = left, rightArea = right, tag = "GES-11-plain")
        Caption(text = "systemGestureExclusion: the knob moves from the very edge")
        EdgeTrack(excluded = true, leftArea = left, rightArea = right, tag = "GES-11-excluded")

        var catchBack by rememberSaveable { mutableStateOf(false) }
        var caught by rememberSaveable { mutableIntStateOf(0) }
        BackHandler(enabled = catchBack) { caught++ }
        Row(
            modifier = Modifier.padding(top = 12.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                text = "Catch back on this page",
                modifier = Modifier.weight(1f),
                style = MaterialTheme.typography.bodyMedium,
            )
            Switch(checked = catchBack, onCheckedChange = { catchBack = it }, modifier = Modifier.testTag("GES-11-catch"))
        }
        Caption(text = "On: Back stays on this page and is counted. The arrow at the top still leaves.")
        Readout(text = "Back gestures and presses caught: $caught", tag = "GES-11-caught")
    }
}

/**
 * A track with a knob that starts at the left edge of the screen. The system's edge areas are
 * tinted. Positions are physical, not mirrored in right-to-left, because the edges are.
 */
@Composable
private fun EdgeTrack(excluded: Boolean, leftArea: Dp, rightArea: Dp, tag: String) {
    val density = LocalDensity.current
    val knob = 48.dp
    var moved by remember { mutableFloatStateOf(0f) }
    var drags by remember { mutableIntStateOf(0) }
    BoxWithConstraints(
        modifier = Modifier
            .bleed(PageMargin)
            .height(knob)
            .then(if (excluded) Modifier.systemGestureExclusion() else Modifier)
            .background(MaterialTheme.colorScheme.surfaceVariant),
    ) {
        val room = constraints.maxWidth - with(density) { knob.toPx() }
        val area = MaterialTheme.colorScheme.error.copy(alpha = 0.2f)
        Box(
            modifier = Modifier
                .align(AbsoluteAlignment.CenterLeft)
                .width(leftArea)
                .fillMaxHeight()
                .background(area),
        )
        Box(
            modifier = Modifier
                .align(AbsoluteAlignment.CenterRight)
                .width(rightArea)
                .fillMaxHeight()
                .background(area),
        )
        val state = rememberDraggableState { delta -> moved = (moved + delta).coerceIn(0f, room) }
        Box(
            modifier = Modifier
                .align(AbsoluteAlignment.CenterLeft)
                .absoluteOffset { IntOffset(moved.roundToInt(), 0) }
                .size(knob)
                .background(MaterialTheme.colorScheme.primary, CircleShape)
                .draggable(
                    state = state,
                    orientation = Orientation.Horizontal,
                    onDragStarted = { drags++ },
                )
                .testTag(tag),
        )
    }
    Readout(text = "Drags that reached the knob: $drags", tag = "$tag-drags")
}

/** The side margin of a section page, which [SectionPage][io.rrmobile.demo.kmp.catalog.components.SectionPage] sets. */
private val PageMargin = 24.dp

/** Widens an element past the page's side margins, so it reaches the screen edges in portrait. */
private fun Modifier.bleed(margin: Dp): Modifier = layout { measurable, constraints ->
    val extra = margin.roundToPx()
    val width = constraints.maxWidth + 2 * extra
    val placeable = measurable.measure(constraints.copy(minWidth = width, maxWidth = width))
    layout(constraints.maxWidth, placeable.height) { placeable.place(-extra, 0) }
}
