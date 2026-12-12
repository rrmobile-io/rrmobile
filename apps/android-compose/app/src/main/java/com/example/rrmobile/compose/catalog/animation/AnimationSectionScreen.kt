package com.example.rrmobile.compose.catalog.animation

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.Crossfade
import androidx.compose.animation.EnterTransition
import androidx.compose.animation.ExitTransition
import androidx.compose.animation.SizeTransform
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.scaleOut
import androidx.compose.animation.shrinkVertically
import androidx.compose.animation.slideInHorizontally
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutHorizontally
import androidx.compose.animation.slideOutVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.FilledTonalIconButton
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.R
import com.example.rrmobile.compose.catalog.components.Block
import com.example.rrmobile.compose.catalog.components.Caption
import com.example.rrmobile.compose.catalog.components.ChoiceChips
import com.example.rrmobile.compose.catalog.components.DemoFrame
import com.example.rrmobile.compose.catalog.components.DemoRow
import com.example.rrmobile.compose.catalog.components.Element
import com.example.rrmobile.compose.catalog.components.SectionPage
import com.example.rrmobile.compose.catalog.components.outlined

/**
 * Catalog section ANI: animation. Rows ANI-01 to ANI-10.
 *
 * Nothing here moves until it is asked to, except the pulsing dot of ANI-06, which has a switch.
 * The animations are slower than an app would make them (about half a second), so that the
 * frames between the start and the end can be seen.
 *
 * Size, bounds, transitions and shared elements (ANI-05 to ANI-07) are in Transitions.kt. The
 * deferred and captured animations, the dragged card and the row about animations turned off
 * (ANI-08 to ANI-10) are in DeferredAndGestures.kt.
 */
@Composable
fun AnimationSectionScreen(onBack: () -> Unit, onOpenSettings: () -> Unit) {
    SectionPage(title = "Animation", tag = "ANI", onBack = onBack, onOpenSettings = onOpenSettings) {
        Visibility()
        HorizontalDivider()
        Content()
        HorizontalDivider()
        Crossfades()
        HorizontalDivider()
        AnimatedValues()
        HorizontalDivider()
        SizeAndBounds()
        HorizontalDivider()
        Transitions()
        HorizontalDivider()
        SharedElements()
        HorizontalDivider()
        DeferredAndCaptured()
        HorizontalDivider()
        DraggedCard()
        HorizontalDivider()
        AnimationsTurnedOff()
    }
}

/** How long most animations of this section take, in milliseconds. */
internal const val SLOW = 600

/** A line that says which state a row is in. It stays readable while the row animates. */
@Composable
internal fun StateLine(text: String, tag: String, modifier: Modifier = Modifier) {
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
private fun Visibility() {
    Element(
        id = "ANI-01",
        title = "AnimatedVisibility",
        note = "One button shows and hides four blocks, each with another pair of enter and exit " +
            "transitions. A block that is leaving stays in the tree until its exit has finished.",
    ) {
        var visible by remember { mutableStateOf(true) }
        OutlinedButton(onClick = { visible = !visible }, modifier = Modifier.testTag("ANI-01-toggle")) {
            Text(text = if (visible) "Hide the blocks" else "Show the blocks")
        }
        Spacer(Modifier.height(12.dp))

        @Composable
        fun Sample(label: String, enter: EnterTransition, exit: ExitTransition) {
            // The frame keeps its place when its block is hidden, and cuts off a sliding block.
            Box(
                modifier = Modifier
                    .size(width = 80.dp, height = 72.dp)
                    .outlined()
                    .clipToBounds(),
                contentAlignment = Alignment.Center,
            ) {
                // The full name picks the plain AnimatedVisibility. The short name would pick the
                // variant of the Column this row sits in, which cannot be called from inside a Box.
                androidx.compose.animation.AnimatedVisibility(visible = visible, enter = enter, exit = exit) {
                    Block(
                        label = label,
                        modifier = Modifier
                            .size(width = 68.dp, height = 56.dp)
                            .testTag("ANI-01-${label.lowercase()}"),
                        tone = 1,
                    )
                }
            }
        }

        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Sample(label = "Fade", enter = fadeIn(tween(SLOW)), exit = fadeOut(tween(SLOW)))
            Sample(
                label = "Slide",
                enter = slideInHorizontally(tween(SLOW)) { -it * 2 },
                exit = slideOutHorizontally(tween(SLOW)) { it * 2 },
            )
            Sample(
                label = "Expand",
                enter = expandVertically(tween(SLOW)),
                exit = shrinkVertically(tween(SLOW)),
            )
            Sample(label = "Scale", enter = scaleIn(tween(SLOW)), exit = scaleOut(tween(SLOW)))
        }
        StateLine(text = if (visible) "The blocks are shown" else "The blocks are hidden", tag = "ANI-01-state")
    }
}

@Composable
private fun Content() {
    Element(
        id = "ANI-02",
        title = "AnimatedContent",
        note = "When the state changes, the old content leaves while the new content enters. " +
            "For a moment both are in the tree and on screen.",
    ) {
        Caption(text = "Counter: a higher number comes up from below, a lower one comes down from above")
        var count by remember { mutableIntStateOf(1) }
        Row(verticalAlignment = Alignment.CenterVertically) {
            FilledTonalIconButton(
                onClick = { if (count > 0) count-- },
                modifier = Modifier.testTag("ANI-02-minus"),
                enabled = count > 0,
            ) {
                Icon(painter = painterResource(R.drawable.ic_remove), contentDescription = "One less")
            }
            AnimatedContent(
                targetState = count,
                // Clipped, so that a number on its way in or out does not cross the captions.
                modifier = Modifier
                    .width(72.dp)
                    .clipToBounds(),
                transitionSpec = {
                    val up = targetState > initialState
                    val enter = slideInVertically(tween(SLOW)) { if (up) it else -it } + fadeIn(tween(SLOW))
                    val exit = slideOutVertically(tween(SLOW)) { if (up) -it else it } + fadeOut(tween(SLOW))
                    enter togetherWith exit using SizeTransform(clip = false)
                },
                contentAlignment = Alignment.Center,
                label = "counter",
            ) { number ->
                Text(
                    text = number.toString(),
                    modifier = Modifier.testTag("ANI-02-count"),
                    style = MaterialTheme.typography.displaySmall,
                )
            }
            FilledTonalIconButton(onClick = { count++ }, modifier = Modifier.testTag("ANI-02-plus")) {
                Icon(painter = painterResource(R.drawable.ic_add), contentDescription = "One more")
            }
        }

        Caption(text = "Content swap: a short and a long version of one card. Tap the card")
        var long by remember { mutableStateOf(false) }
        Surface(
            modifier = Modifier
                .fillMaxWidth()
                .testTag("ANI-02-card"),
            shape = MaterialTheme.shapes.medium,
            color = MaterialTheme.colorScheme.surfaceContainerHigh,
            onClick = { long = !long },
        ) {
            AnimatedContent(
                targetState = long,
                transitionSpec = {
                    // The new text fades in after the old one has gone, while the card changes its height.
                    fadeIn(tween(SLOW / 2, delayMillis = SLOW / 2)) togetherWith
                        fadeOut(tween(SLOW / 2)) using SizeTransform(clip = true) { _, _ -> tween(SLOW) }
                },
                label = "card",
            ) { showLong ->
                Column(modifier = Modifier.padding(16.dp)) {
                    Text(text = "Order 1042", style = MaterialTheme.typography.titleMedium)
                    if (showLong) {
                        Spacer(Modifier.height(8.dp))
                        Text(
                            text = "Three items: a linen shirt, a pair of sunglasses and a tote bag.\n" +
                                "Paid with the card ending in 4242.\nArrives on Friday.",
                            style = MaterialTheme.typography.bodyMedium,
                        )
                    } else {
                        Text(text = "Three items, arrives on Friday", style = MaterialTheme.typography.bodyMedium)
                    }
                }
            }
        }
        StateLine(text = if (long) "The card shows the long version" else "The card shows the short version", tag = "ANI-02-state")
    }
}

@Composable
private fun Crossfades() {
    Element(
        id = "ANI-03",
        title = "Crossfade",
        note = "Two whole layouts drawn on top of each other while one fades out and the other fades in.",
    ) {
        var layout by remember { mutableIntStateOf(0) }
        ChoiceChips(
            options = listOf("List", "Grid"),
            selected = layout,
            onSelect = { layout = it },
            tag = "ANI-03-layout",
        )
        Spacer(Modifier.height(8.dp))
        DemoFrame(height = 176.dp) {
            Crossfade(targetState = layout, animationSpec = tween(SLOW), label = "layout") { shown ->
                if (shown == 0) {
                    Column(modifier = Modifier.fillMaxSize()) {
                        repeat(3) { DemoRow(text = "Row ${it + 1}", tone = it) }
                    }
                } else {
                    Column(
                        modifier = Modifier
                            .fillMaxSize()
                            .padding(12.dp),
                        verticalArrangement = Arrangement.spacedBy(8.dp),
                    ) {
                        repeat(2) { row ->
                            Row(modifier = Modifier.weight(1f), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                repeat(2) { column ->
                                    Block(
                                        label = "Cell ${row * 2 + column + 1}",
                                        modifier = Modifier
                                            .weight(1f)
                                            .fillMaxSize(),
                                        tone = row * 2 + column,
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun AnimatedValues() {
    Element(
        id = "ANI-04",
        title = "animate*AsState, animateColorAsState",
        note = "Tap the block. Its size, place, color, corners and angle each run to a new value " +
            "on every frame. Nothing is added to the tree or taken from it.",
    ) {
        var moved by remember { mutableStateOf(false) }
        val scheme = MaterialTheme.colorScheme
        val size by animateDpAsState(if (moved) 104.dp else 64.dp, tween(SLOW), label = "size")
        val shift by animateDpAsState(if (moved) 150.dp else 0.dp, tween(SLOW), label = "shift")
        val corner by animateDpAsState(if (moved) 32.dp else 8.dp, tween(SLOW), label = "corner")
        val angle by animateFloatAsState(if (moved) 90f else 0f, tween(SLOW), label = "angle")
        val color by animateColorAsState(if (moved) scheme.tertiary else scheme.primary, tween(SLOW), label = "color")

        DemoFrame(height = 152.dp, contentAlignment = Alignment.CenterStart) {
            Box(
                modifier = Modifier
                    .padding(start = 24.dp)
                    .offset(x = shift)
                    .size(size)
                    .graphicsLayer { rotationZ = angle }
                    .background(color = color, shape = RoundedCornerShape(corner))
                    .clickable { moved = !moved }
                    .testTag("ANI-04-block"),
            )
        }
        StateLine(text = if (moved) "The block is at its second state" else "The block is at its first state", tag = "ANI-04-state")
    }
}
