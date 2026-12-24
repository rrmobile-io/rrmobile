package io.rrmobile.demo.kmp.catalog.unstructured

import androidx.compose.foundation.layout.height
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.awt.SwingPanel
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.unit.dp
import java.awt.Graphics
import java.awt.Graphics2D
import java.awt.RenderingHints
import java.awt.event.MouseAdapter
import java.awt.event.MouseEvent
import javax.swing.JComponent
import javax.swing.JLabel

internal actual val nativeViewNames = NativeViewNames(
    api = "SwingPanel",
    text = "JLabel",
    custom = "A custom JComponent",
    toolkit = "Swing",
)

@Composable
internal actual fun NativeText(text: String, color: Color, modifier: Modifier) {
    val page = MaterialTheme.colorScheme.background
    SwingPanel(
        // Swing paints the component's whole box, so it gets the color of the page behind it.
        factory = { JLabel().apply { isOpaque = true } },
        update = {
            // A JLabel breaks lines only when its text is HTML.
            it.text = "<html>$text</html>"
            it.foreground = color.toAwt()
            it.background = page.toAwt()
        },
        // A SwingPanel does not ask the component how tall it wants to be.
        modifier = modifier.height(40.dp),
    )
}

@Composable
internal actual fun NativeCircles(colors: List<Color>, modifier: Modifier) {
    val page = MaterialTheme.colorScheme.background
    SwingPanel(
        factory = { CirclesComponent().apply { isOpaque = true } },
        update = {
            it.colors = colors.map { color -> color.toAwt() }
            it.background = page.toAwt()
        },
        modifier = modifier,
    )
}

private fun Color.toAwt() = java.awt.Color(toArgb(), true)

/** A component that paints five circles itself. A click moves their colors one place along. */
private class CirclesComponent : JComponent() {
    private var shift = 0

    var colors: List<java.awt.Color> = listOf(java.awt.Color(0x3F51B5))
        set(value) {
            if (value != field) {
                field = value
                repaint()
            }
        }

    init {
        addMouseListener(
            object : MouseAdapter() {
                override fun mouseClicked(event: MouseEvent) {
                    shift += 1
                    repaint()
                }
            },
        )
    }

    override fun paintComponent(graphics: Graphics) {
        // A JComponent does not fill its own background.
        graphics.color = background
        graphics.fillRect(0, 0, width, height)
        (graphics as Graphics2D).setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON)
        val count = 5
        val step = width / count.toFloat()
        val radius = minOf(step, height.toFloat()) * 0.4f
        for (index in 0 until count) {
            graphics.color = colors[(index + shift) % colors.size]
            val left = step * index + step / 2 - radius
            val top = height / 2f - radius
            graphics.fillOval(left.toInt(), top.toInt(), (radius * 2).toInt(), (radius * 2).toInt())
        }
    }
}

/** Desktop has no SwiftUI. The row shows a notice and never calls this. */
@Composable
internal actual fun SwiftUiCard(modifier: Modifier) {
}
