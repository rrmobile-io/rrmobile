package com.example.rrmobile.compose.catalog.animation

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.SharedTransitionLayout
import androidx.compose.animation.animateBounds
import androidx.compose.animation.animateColor
import androidx.compose.animation.animateContentSize
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateDp
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.animation.core.updateTransition
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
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
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.LookaheadScope
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.catalog.components.Block
import com.example.rrmobile.compose.catalog.components.Caption
import com.example.rrmobile.compose.catalog.components.DemoFrame
import com.example.rrmobile.compose.catalog.components.Element

/** ANI-05: an element whose size, or whose place among its neighbors, changes over time. */
@Composable
internal fun SizeAndBounds() {
    Element(
        id = "ANI-05",
        title = "Modifier.animateContentSize, Modifier.animateBounds",
        note = "animateContentSize animates an element's own size when its content changes. " +
            "animateBounds also animates its place, so neighbors glide when the layout moves them.",
    ) {
        Caption(text = "animateContentSize: tap the card to show the whole text")
        var expanded by remember { mutableStateOf(false) }
        Surface(
            modifier = Modifier
                .fillMaxWidth()
                .testTag("ANI-05-card"),
            shape = MaterialTheme.shapes.medium,
            color = MaterialTheme.colorScheme.surfaceContainerHigh,
            onClick = { expanded = !expanded },
        ) {
            Column(
                modifier = Modifier
                    .animateContentSize(animationSpec = tween(SLOW))
                    .padding(16.dp),
            ) {
                Text(text = "Care and materials", style = MaterialTheme.typography.titleMedium)
                Spacer(Modifier.height(4.dp))
                Text(
                    text = "Woven from pure linen that softens with every wash. Wash cold with " +
                        "like colors, reshape while damp and dry flat in the shade. Iron on the " +
                        "reverse while the fabric is still slightly damp. Do not bleach or tumble dry.",
                    maxLines = if (expanded) Int.MAX_VALUE else 2,
                    overflow = TextOverflow.Ellipsis,
                    style = MaterialTheme.typography.bodyMedium,
                )
            }
        }
        StateLine(text = if (expanded) "The card is expanded" else "The card is folded", tag = "ANI-05-card-state")

        Caption(text = "animateBounds: a wider first block pushes the others to new places")
        var wide by remember { mutableStateOf(false) }
        OutlinedButton(onClick = { wide = !wide }, modifier = Modifier.testTag("ANI-05-toggle")) {
            Text(text = if (wide) "Make the first block narrow" else "Make the first block wide")
        }
        Spacer(Modifier.height(8.dp))
        LookaheadScope {
            FlowRow(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(120.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                verticalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                repeat(4) { index ->
                    Block(
                        label = "Block ${index + 1}",
                        modifier = Modifier
                            .animateBounds(
                                lookaheadScope = this@LookaheadScope,
                                boundsTransform = { _, _ -> tween(SLOW) },
                            )
                            .size(width = if (index == 0 && wide) 232.dp else 72.dp, height = 56.dp)
                            .testTag("ANI-05-block-${index + 1}"),
                        tone = index,
                    )
                }
            }
        }
    }
}

/** ANI-06: several values driven together, and an animation with no end. */
@Composable
internal fun Transitions() {
    Element(
        id = "ANI-06",
        title = "updateTransition, rememberInfiniteTransition",
        note = "A transition runs several values together from one state to the next. An " +
            "infinite transition never reaches an end state.",
    ) {
        Caption(text = "updateTransition: width, color, corners and tilt change as one. Tap the block")
        var selected by remember { mutableStateOf(false) }
        val scheme = MaterialTheme.colorScheme
        val transition = updateTransition(targetState = selected, label = "selection")
        val width by transition.animateDp(transitionSpec = { tween(SLOW) }, label = "width") { if (it) 220.dp else 120.dp }
        val corner by transition.animateDp(transitionSpec = { tween(SLOW) }, label = "corner") { if (it) 28.dp else 8.dp }
        val tilt by transition.animateFloat(transitionSpec = { tween(SLOW) }, label = "tilt") { if (it) -4f else 0f }
        val color by transition.animateColor(transitionSpec = { tween(SLOW) }, label = "color") {
            if (it) scheme.tertiary else scheme.secondary
        }
        Box(
            modifier = Modifier
                .height(80.dp)
                .fillMaxWidth(),
            contentAlignment = Alignment.CenterStart,
        ) {
            Box(
                modifier = Modifier
                    .size(width = width, height = 56.dp)
                    .graphicsLayer { rotationZ = tilt }
                    .background(color = color, shape = RoundedCornerShape(corner))
                    .clickable { selected = !selected }
                    .testTag("ANI-06-block"),
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    text = if (selected) "Selected" else "Not selected",
                    color = scheme.onSecondary,
                    style = MaterialTheme.typography.labelLarge,
                )
            }
        }
        StateLine(
            text = when {
                transition.isRunning -> "The transition is running"
                selected -> "At rest: selected"
                else -> "At rest: not selected"
            },
            tag = "ANI-06-state",
        )

        Caption(text = "rememberInfiniteTransition: a dot that pulses for as long as it is shown")
        var pulsing by remember { mutableStateOf(false) }
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(text = "Show the pulsing dot", modifier = Modifier.weight(1f), style = MaterialTheme.typography.bodyMedium)
            Switch(checked = pulsing, onCheckedChange = { pulsing = it }, modifier = Modifier.testTag("ANI-06-pulsing"))
        }
        Box(
            modifier = Modifier
                .height(64.dp)
                .fillMaxWidth(),
            contentAlignment = Alignment.CenterStart,
        ) {
            if (pulsing) {
                PulsingDot()
            } else {
                Text(
                    text = "Switched off",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }
        }
    }
}

@Composable
private fun PulsingDot() {
    val infinite = rememberInfiniteTransition(label = "pulse")
    val scale by infinite.animateFloat(
        initialValue = 0.6f,
        targetValue = 1.3f,
        animationSpec = infiniteRepeatable(animation = tween(800), repeatMode = RepeatMode.Reverse),
        label = "scale",
    )
    val alpha by infinite.animateFloat(
        initialValue = 1f,
        targetValue = 0.35f,
        animationSpec = infiniteRepeatable(animation = tween(800), repeatMode = RepeatMode.Reverse),
        label = "alpha",
    )
    Row(verticalAlignment = Alignment.CenterVertically) {
        Spacer(Modifier.width(12.dp))
        Box(
            modifier = Modifier
                .size(28.dp)
                .graphicsLayer {
                    scaleX = scale
                    scaleY = scale
                    this.alpha = alpha
                }
                .background(color = MaterialTheme.colorScheme.error, shape = CircleShape)
                .testTag("ANI-06-dot"),
        )
        Spacer(Modifier.width(20.dp))
        Text(text = "Live: 3 people are looking at this", style = MaterialTheme.typography.bodyMedium)
    }
}

private val SharedItems = listOf("Linen shirt", "Tote bag", "Sunglasses")

/** ANI-07: one element that travels from a list screen to a detail screen. */
@Composable
internal fun SharedElements() {
    Element(
        id = "ANI-07",
        title = "SharedTransitionLayout",
        note = "Tap a row. Its colored square and its name fly from the list to the detail " +
            "screen. While they move they are drawn in a layer above both screens.",
    ) {
        var opened by remember { mutableStateOf<Int?>(null) }
        DemoFrame(height = 300.dp) {
            SharedTransitionLayout(modifier = Modifier.fillMaxSize()) {
                AnimatedContent(
                    targetState = opened,
                    transitionSpec = { fadeIn(tween(SLOW)) togetherWith fadeOut(tween(SLOW)) },
                    label = "list and detail",
                ) { item ->
                    if (item == null) {
                        Column(
                            modifier = Modifier
                                .fillMaxSize()
                                .testTag("ANI-07-list"),
                        ) {
                            SharedItems.forEachIndexed { index, name ->
                                Row(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .clickable { opened = index }
                                        .padding(horizontal = 16.dp, vertical = 12.dp)
                                        .testTag("ANI-07-row-${index + 1}"),
                                    verticalAlignment = Alignment.CenterVertically,
                                ) {
                                    Block(
                                        label = "${index + 1}",
                                        modifier = Modifier
                                            .sharedElement(
                                                sharedContentState = rememberSharedContentState(key = "square-$index"),
                                                animatedVisibilityScope = this@AnimatedContent,
                                                boundsTransform = { _, _ -> tween(SLOW) },
                                            )
                                            .size(48.dp),
                                        tone = index + 1,
                                    )
                                    Spacer(Modifier.width(16.dp))
                                    Text(
                                        text = name,
                                        modifier = Modifier.sharedBounds(
                                            sharedContentState = rememberSharedContentState(key = "name-$index"),
                                            animatedVisibilityScope = this@AnimatedContent,
                                            boundsTransform = { _, _ -> tween(SLOW) },
                                        ),
                                        style = MaterialTheme.typography.titleMedium,
                                    )
                                }
                            }
                        }
                    } else {
                        Column(
                            modifier = Modifier
                                .fillMaxSize()
                                .padding(16.dp)
                                .testTag("ANI-07-detail"),
                        ) {
                            Block(
                                label = "${item + 1}",
                                modifier = Modifier
                                    .sharedElement(
                                        sharedContentState = rememberSharedContentState(key = "square-$item"),
                                        animatedVisibilityScope = this@AnimatedContent,
                                        boundsTransform = { _, _ -> tween(SLOW) },
                                    )
                                    .fillMaxWidth()
                                    .height(132.dp),
                                tone = item + 1,
                            )
                            Spacer(Modifier.height(12.dp))
                            Text(
                                text = SharedItems[item],
                                modifier = Modifier.sharedBounds(
                                    sharedContentState = rememberSharedContentState(key = "name-$item"),
                                    animatedVisibilityScope = this@AnimatedContent,
                                    boundsTransform = { _, _ -> tween(SLOW) },
                                ),
                                style = MaterialTheme.typography.headlineSmall,
                            )
                            Text(
                                text = "The detail screen of this product.",
                                style = MaterialTheme.typography.bodyMedium,
                            )
                            TextButton(onClick = { opened = null }, modifier = Modifier.testTag("ANI-07-back")) {
                                Text(text = "Back to the list")
                            }
                        }
                    }
                }
            }
        }
        StateLine(
            text = opened?.let { "Detail screen: ${SharedItems[it]}" } ?: "List screen",
            tag = "ANI-07-state",
        )
    }
}
