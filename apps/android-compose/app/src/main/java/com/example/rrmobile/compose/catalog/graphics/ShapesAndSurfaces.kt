package com.example.rrmobile.compose.catalog.graphics

import android.graphics.Paint
import android.view.Surface
import androidx.compose.foundation.AndroidEmbeddedExternalSurface
import androidx.compose.foundation.AndroidExternalSurface
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.CutCornerShape
import androidx.compose.foundation.shape.GenericShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialShapes
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.toShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.snapshotFlow
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.draw.paint
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.RectangleShape
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.R
import com.example.rrmobile.compose.catalog.components.Caption
import com.example.rrmobile.compose.catalog.components.Element
import kotlinx.coroutines.flow.first

// Fixed colors, so the gradients look the same in the light and the dark theme.
private val Orange = Color(0xFFFF4B1F)
private val Navy = Color(0xFF1F2A44)
private val Cream = Color(0xFFF4E9D8)
private val Blue = Color(0xFF3D6FB6)

/** GFX-10: what can fill the area behind an element. */
@Composable
internal fun Backgrounds() {
    Element(
        id = "GFX-10",
        title = "Modifier.background",
        note = "A solid color or a gradient, as a rectangle or in a shape.",
    ) {
        val rounded = RoundedCornerShape(20.dp)
        val box = Modifier.size(72.dp)
        Tiles {
            Tile(label = "Solid", tag = "GFX-10-solid") {
                Box(modifier = box.background(Orange))
            }
            Tile(label = "Linear, across", tag = "GFX-10-linear") {
                Box(modifier = box.background(Brush.horizontalGradient(listOf(Orange, Cream))))
            }
            Tile(label = "Linear, corner to corner") {
                Box(
                    modifier = box.background(
                        Brush.linearGradient(colors = listOf(Navy, Blue, Cream), start = Offset.Zero, end = Offset.Infinite),
                    ),
                )
            }
            Tile(label = "Linear, with stops") {
                Box(
                    modifier = box.background(
                        Brush.verticalGradient(0f to Navy, 0.2f to Blue, 0.8f to Blue, 1f to Cream),
                    ),
                )
            }
            Tile(label = "Radial", tag = "GFX-10-radial") {
                Box(modifier = box.background(Brush.radialGradient(listOf(Cream, Orange, Navy))))
            }
            Tile(label = "Sweep", tag = "GFX-10-sweep") {
                Box(modifier = box.background(Brush.sweepGradient(listOf(Orange, Cream, Blue, Navy, Orange))))
            }
            Tile(label = "Solid, rounded", tag = "GFX-10-solid-shape") {
                Box(modifier = box.background(color = Blue, shape = rounded))
            }
            Tile(label = "Gradient, circle", tag = "GFX-10-gradient-shape") {
                Box(modifier = box.background(brush = Brush.verticalGradient(listOf(Orange, Navy)), shape = CircleShape))
            }
            Tile(label = "Half clear, over a picture") {
                Box(
                    modifier = box
                        .clipToBounds()
                        .paint(painterResource(R.drawable.catalog_pattern), contentScale = ContentScale.Crop)
                        .padding(12.dp)
                        .background(color = Navy.copy(alpha = 0.6f), shape = rounded),
                )
            }
        }
    }
}

/** GFX-11: lines around an element. */
@Composable
internal fun Borders() {
    Element(
        id = "GFX-11",
        title = "Modifier.border",
        note = "A border has a width, a color or a gradient, and a shape. It is drawn inside the element's edge.",
    ) {
        val scheme = MaterialTheme.colorScheme
        val rounded = RoundedCornerShape(16.dp)
        val box = Modifier.size(72.dp)
        Tiles {
            Tile(label = "1 dp", tag = "GFX-11-thin") {
                Box(modifier = box.border(width = 1.dp, color = scheme.onSurface))
            }
            Tile(label = "4 dp, rounded", tag = "GFX-11-rounded") {
                Box(modifier = box.border(width = 4.dp, color = Orange, shape = rounded))
            }
            Tile(label = "Gradient, circle", tag = "GFX-11-gradient") {
                Box(
                    modifier = box.border(
                        width = 6.dp,
                        brush = Brush.sweepGradient(listOf(Orange, Cream, Blue, Navy, Orange)),
                        shape = CircleShape,
                    ),
                )
            }
            Tile(label = "BorderStroke, cut corners") {
                Box(modifier = box.border(border = BorderStroke(3.dp, Blue), shape = CutCornerShape(16.dp)))
            }
            Tile(label = "Two borders") {
                Box(
                    modifier = box
                        .border(width = 2.dp, color = scheme.onSurface, shape = rounded)
                        .padding(6.dp)
                        .border(width = 2.dp, color = Orange, shape = RoundedCornerShape(10.dp)),
                )
            }
            Tile(label = "On a background", tag = "GFX-11-on-background") {
                Box(
                    modifier = box
                        .background(color = Cream, shape = rounded)
                        .border(width = 3.dp, color = Navy, shape = rounded),
                )
            }
        }
    }
}

/** A flat triangle that points up. */
private val Triangle = GenericShape { size, _ ->
    moveTo(size.width / 2f, 0f)
    lineTo(size.width, size.height)
    lineTo(0f, size.height)
    close()
}

/** A price tag with its point at the end of the line, so it turns around in right-to-left. */
private val Tag = GenericShape { size, direction ->
    val point = size.width * 0.3f
    if (direction == LayoutDirection.Ltr) {
        moveTo(0f, 0f)
        lineTo(size.width - point, 0f)
        lineTo(size.width, size.height / 2f)
        lineTo(size.width - point, size.height)
        lineTo(0f, size.height)
    } else {
        moveTo(size.width, 0f)
        lineTo(point, 0f)
        lineTo(0f, size.height / 2f)
        lineTo(point, size.height)
        lineTo(size.width, size.height)
    }
    close()
}

/** GFX-12: the shapes an element can take. */
@Composable
internal fun Shapes() {
    Element(
        id = "GFX-12",
        title = "Shapes",
        note = "Each block is a background in a shape. Only the first three can be described " +
            "as a rectangle with a corner radius.",
    ) {
        val fill = MaterialTheme.colorScheme.primary

        @Composable
        fun ShapeTile(label: String, shape: Shape, wide: Boolean = false) {
            Tile(label = label, tag = "GFX-12-${label.lowercase().replace(' ', '-').replace(",", "")}") {
                Box(
                    modifier = Modifier
                        .size(width = if (wide) 88.dp else 72.dp, height = if (wide) 48.dp else 72.dp)
                        .background(color = fill, shape = shape),
                )
            }
        }

        Tiles {
            ShapeTile(label = "Rectangle", shape = RectangleShape)
            ShapeTile(label = "Rounded, 16 dp", shape = RoundedCornerShape(16.dp))
            ShapeTile(label = "Rounded, 50 percent", shape = RoundedCornerShape(percent = 50), wide = true)
            ShapeTile(label = "Two corners", shape = RoundedCornerShape(topStart = 32.dp, bottomEnd = 32.dp))
            ShapeTile(label = "Cut corners", shape = CutCornerShape(18.dp))
            ShapeTile(label = "Circle", shape = CircleShape)
            ShapeTile(label = "GenericShape triangle", shape = Triangle)
            ShapeTile(label = "GenericShape tag", shape = Tag, wide = true)
        }

        Caption(text = "MaterialShapes with toShape (experimental): 12 of the 35")
        val polygons = listOf(
            "Cookie9Sided" to MaterialShapes.Cookie9Sided,
            "Sunny" to MaterialShapes.Sunny,
            "Clover4Leaf" to MaterialShapes.Clover4Leaf,
            "Heart" to MaterialShapes.Heart,
            "Pentagon" to MaterialShapes.Pentagon,
            "Arrow" to MaterialShapes.Arrow,
            "Burst" to MaterialShapes.Burst,
            "Gem" to MaterialShapes.Gem,
            "PixelCircle" to MaterialShapes.PixelCircle,
            "Flower" to MaterialShapes.Flower,
            "Ghostish" to MaterialShapes.Ghostish,
            "Pill" to MaterialShapes.Pill,
        )
        Tiles {
            polygons.forEach { (name, polygon) ->
                Tile(label = name, width = 76.dp, height = 64.dp, tag = "GFX-12-material-${name.lowercase()}") {
                    Box(
                        modifier = Modifier
                            .size(56.dp)
                            .background(color = Orange, shape = polygon.toShape()),
                    )
                }
            }
        }
    }
}

/**
 * Draws into [surface] on every frame for as long as the caller's coroutine lives: a background
 * whose color goes around the color wheel every four seconds, and a bar that crosses it.
 * While [running] gives false it draws nothing and waits.
 */
private suspend fun drawFrames(surface: Surface, running: () -> Boolean) {
    val paint = Paint()
    val hsv = FloatArray(3)
    var drawn = false
    while (true) {
        // One frame is always drawn, so a paused surface is not left empty.
        if (drawn && !running()) snapshotFlow(running).first { it }
        withFrameNanos { nanos ->
            if (!surface.isValid) return@withFrameNanos
            val canvas = runCatching { surface.lockCanvas(null) }.getOrNull() ?: return@withFrameNanos
            val phase = (nanos / 1_000_000L % 4_000L) / 4_000f
            hsv[0] = phase * 360f
            hsv[1] = 0.3f
            hsv[2] = 0.92f
            canvas.drawColor(android.graphics.Color.HSVToColor(hsv))
            hsv[0] = (phase * 360f + 180f) % 360f
            hsv[1] = 0.7f
            hsv[2] = 0.45f
            paint.color = android.graphics.Color.HSVToColor(hsv)
            val barWidth = canvas.width / 6f
            val left = (canvas.width + barWidth) * phase - barWidth
            canvas.drawRect(left, 0f, left + barWidth, canvas.height.toFloat(), paint)
            runCatching { surface.unlockCanvasAndPost(canvas) }
            drawn = true
        }
    }
}

/** GFX-13: areas that something outside Compose draws into. */
@Composable
internal fun ExternalSurfaces() {
    Element(
        id = "GFX-13",
        title = "AndroidExternalSurface, AndroidEmbeddedExternalSurface",
        note = "Compose gives a surface and its place on screen; other code fills it, as a video " +
            "player or a camera preview does. Here a loop paints a color and a moving bar.",
    ) {
        var running by remember { mutableStateOf(true) }
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(
                text = "Keep drawing",
                modifier = Modifier.weight(1f),
                style = MaterialTheme.typography.bodyMedium,
            )
            Switch(checked = running, onCheckedChange = { running = it }, modifier = Modifier.testTag("GFX-13-running"))
        }

        Caption(text = "AndroidExternalSurface: a SurfaceView, in a layer of its own under the window")
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(96.dp)
                // This clip is needed on older Android (seen on Android 10). A SurfaceView
                // clears the window where it sits, so that its own layer shows through, and
                // the view that holds it in Compose does not clip its children. Without the
                // clip the clear takes the whole page with it: everything drawn before the
                // surface is gone, at any scroll position.
                .clipToBounds()
                .testTag("GFX-13-external"),
        ) {
            AndroidExternalSurface(modifier = Modifier.fillMaxSize()) {
                onSurface { surface, _, _ -> drawFrames(surface) { running } }
            }
        }
        Spacer(Modifier.height(4.dp))
        Caption(text = "AndroidEmbeddedExternalSurface: a TextureView, drawn in the window like any element")
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(96.dp)
                .testTag("GFX-13-embedded"),
        ) {
            AndroidEmbeddedExternalSurface(modifier = Modifier.fillMaxSize()) {
                onSurface { surface, _, _ -> drawFrames(surface) { running } }
            }
        }
    }
}
