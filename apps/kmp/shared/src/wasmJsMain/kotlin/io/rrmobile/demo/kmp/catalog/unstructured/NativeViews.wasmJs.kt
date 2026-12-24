package io.rrmobile.demo.kmp.catalog.unstructured

import androidx.compose.foundation.layout.height
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.HtmlElementView
import kotlinx.browser.document
import org.w3c.dom.HTMLElement
import kotlin.math.roundToInt

internal actual val nativeViewNames = NativeViewNames(
    api = "HtmlElementView",
    text = "<p> element",
    custom = "A <div> of round <div> elements",
    toolkit = "the browser",
)

@Composable
internal actual fun NativeText(text: String, color: Color, modifier: Modifier) {
    HtmlElementView(
        factory = {
            (document.createElement("p") as HTMLElement).apply {
                style.margin = "0"
                style.font = "16px sans-serif"
            }
        },
        update = {
            it.textContent = text
            it.style.color = color.toCss()
        },
        // The element takes the box Compose gives it; Compose is not told how tall the text is.
        modifier = modifier.height(40.dp),
    )
}

/**
 * Five round `<div>` elements, laid out and painted by the browser. A click moves their colors
 * one place along.
 */
@Composable
internal actual fun NativeCircles(colors: List<Color>, modifier: Modifier) {
    val circles = remember { Circles() }
    HtmlElementView(
        factory = {
            (document.createElement("div") as HTMLElement).apply {
                style.display = "flex"
                style.cursor = "pointer"
                repeat(5) {
                    // Each circle sits in the middle of a fifth of the row.
                    val cell = (document.createElement("div") as HTMLElement).apply {
                        style.setProperty("flex", "1")
                        style.display = "flex"
                        style.alignItems = "center"
                        style.justifyContent = "center"
                    }
                    val circle = (document.createElement("div") as HTMLElement).apply {
                        style.height = "80%"
                        style.maxWidth = "80%"
                        style.setProperty("aspect-ratio", "1")
                        style.borderRadius = "50%"
                    }
                    cell.appendChild(circle)
                    appendChild(cell)
                    circles.elements += circle
                }
                addEventListener("click") {
                    circles.shift += 1
                    circles.paint()
                }
            }
        },
        update = {
            circles.colors = colors.map { color -> color.toCss() }
            circles.paint()
        },
        modifier = modifier,
    )
}

/** The five circles of one row, and whose turn each color is. */
private class Circles {
    val elements = mutableListOf<HTMLElement>()
    var colors: List<String> = listOf("#3F51B5")
    var shift = 0

    fun paint() {
        elements.forEachIndexed { index, element ->
            element.style.backgroundColor = colors[(index + shift) % colors.size]
        }
    }
}

private fun Color.toCss(): String =
    "rgba(${(red * 255).roundToInt()}, ${(green * 255).roundToInt()}, ${(blue * 255).roundToInt()}, $alpha)"

/** A browser has no SwiftUI. The row shows a notice and never calls this. */
@Composable
internal actual fun SwiftUiCard(modifier: Modifier) {
}
