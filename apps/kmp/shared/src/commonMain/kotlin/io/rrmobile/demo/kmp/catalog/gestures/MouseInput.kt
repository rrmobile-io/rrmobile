package io.rrmobile.demo.kmp.catalog.gestures

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.input.pointer.PointerEventType
import androidx.compose.ui.input.pointer.PointerType
import androidx.compose.ui.input.pointer.isSecondaryPressed
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.catalog.components.Caption
import io.rrmobile.demo.kmp.catalog.components.Element
import io.rrmobile.demo.kmp.platform.Target
import io.rrmobile.demo.kmp.platform.currentTarget
import io.rrmobile.demo.kmp.platform.fixed

/**
 * GES-K01: the pointer input that only a mouse makes. A finger cannot hover, has no second
 * button and no wheel, so apps/android has no such row; the desktop and web targets live on it.
 *
 * The area listens on every target. A phone or tablet can have a mouse attached, and then the
 * same events arrive there.
 */
@Composable
internal fun MouseInput() {
    Element(
        id = "GES-K01",
        title = "Mouse: hover, right click, scroll wheel",
        note = "Three things a finger cannot do. Move the pointer over the area without pressing, " +
            "press the right button, and turn the wheel. The wheel still scrolls the page: the area " +
            "only watches it.",
    ) {
        val touchTarget = currentTarget == Target.Android || currentTarget == Target.Ios
        var seen by remember { mutableStateOf(false) }
        var inside by remember { mutableStateOf(false) }
        var position by remember { mutableStateOf(Offset.Zero) }
        var enters by remember { mutableIntStateOf(0) }
        var rightClicks by remember { mutableIntStateOf(0) }
        var wheelSteps by remember { mutableIntStateOf(0) }
        var lastWheel by remember { mutableStateOf(Offset.Zero) }
        var totalWheel by remember { mutableStateOf(Offset.Zero) }

        if (touchTarget && !seen) {
            Caption(text = "Needs a mouse. ${currentTarget.label} has none of its own; attach one, and this row follows it")
        }
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(120.dp)
                .background(
                    if (inside) MaterialTheme.colorScheme.tertiaryContainer else MaterialTheme.colorScheme.surfaceVariant,
                    MaterialTheme.shapes.medium,
                )
                .then(
                    if (inside) {
                        Modifier.border(2.dp, MaterialTheme.colorScheme.tertiary, MaterialTheme.shapes.medium)
                    } else {
                        Modifier
                    },
                )
                .pointerInput(Unit) {
                    awaitPointerEventScope {
                        while (true) {
                            val event = awaitPointerEvent()
                            val change = event.changes.firstOrNull() ?: continue
                            // Fingers and pens reach this area too; the row is about the mouse alone.
                            if (change.type != PointerType.Mouse) continue
                            seen = true
                            when (event.type) {
                                PointerEventType.Enter -> {
                                    inside = true
                                    enters++
                                    position = change.position
                                }
                                PointerEventType.Exit -> inside = false
                                PointerEventType.Move -> {
                                    inside = true
                                    position = change.position
                                }
                                PointerEventType.Press -> if (event.buttons.isSecondaryPressed) rightClicks++
                                // Not consumed, so the page under the area scrolls as it would anywhere.
                                PointerEventType.Scroll -> {
                                    wheelSteps++
                                    lastWheel = change.scrollDelta
                                    totalWheel += change.scrollDelta
                                }
                            }
                        }
                    }
                }
                .testTag("GES-K01-area"),
            contentAlignment = Alignment.Center,
        ) {
            Text(
                text = if (inside) "The pointer is over this area" else "Move a mouse pointer over this area",
                modifier = Modifier.padding(horizontal = 16.dp),
                textAlign = TextAlign.Center,
            )
        }
        Readout(
            text = if (inside) {
                "Hover: inside at ${dpText(position)}, entered $enters times"
            } else {
                "Hover: outside, entered $enters times"
            },
            tag = "GES-K01-hover",
        )
        Readout(text = "Right button presses: $rightClicks", tag = "GES-K01-right")
        Readout(
            text = if (wheelSteps == 0) {
                "Scroll wheel: not turned yet"
            } else {
                "Scroll wheel: $wheelSteps steps, last ${wheelText(lastWheel)}, in all ${wheelText(totalWheel)}"
            },
            tag = "GES-K01-wheel",
        )
    }
}

/** A wheel step as "x, y", in the unit the target gives it in, which is not the same on all of them. */
private fun wheelText(delta: Offset): String = "${delta.x.fixed(1)}, ${delta.y.fixed(1)}"
