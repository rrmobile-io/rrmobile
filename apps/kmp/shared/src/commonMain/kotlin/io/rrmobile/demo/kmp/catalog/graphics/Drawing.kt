package io.rrmobile.demo.kmp.catalog.graphics

import io.rrmobile.demo.kmp.resources.*
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.size
import io.rrmobile.demo.kmp.platform.systemGestureExclusion
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.CutCornerShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Slider
import androidx.compose.material3.Text
import androidx.compose.material3.rememberSliderState
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.blur
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.drawWithCache
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.draw.dropShadow
import androidx.compose.ui.draw.innerShadow
import androidx.compose.ui.draw.paint
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.draw.scale
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.BlendMode
import androidx.compose.ui.graphics.BlurEffect
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.shadow.Shadow
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import org.jetbrains.compose.resources.painterResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.unit.DpOffset
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.rrmobile.demo.kmp.catalog.components.Block
import io.rrmobile.demo.kmp.catalog.components.Caption
import io.rrmobile.demo.kmp.catalog.components.Element
import io.rrmobile.demo.kmp.catalog.components.outlined
import kotlin.math.roundToInt

/** GFX-07: drawing with code instead of with elements. */
@Composable
internal fun CanvasDrawing() {
    Element(
        id = "GFX-07",
        title = "Canvas",
        note = "Everything in these three frames is drawn with code. To the UI tree each frame " +
            "is one element with no children.",
    ) {
        val scheme = MaterialTheme.colorScheme
        val line = scheme.onSurface
        val accent = scheme.tertiary
        val soft = scheme.primaryContainer
        val textMeasurer = rememberTextMeasurer()
        val labelStyle = MaterialTheme.typography.labelSmall.copy(color = scheme.onSurfaceVariant)

        Caption(text = "Lines, arcs and a path")
        Canvas(
            modifier = Modifier
                .fillMaxWidth()
                .height(140.dp)
                .outlined()
                .testTag("GFX-07-shapes"),
            contentDescription = "Three lines, two arcs and a wave",
        ) {
            val pad = 16.dp.toPx()
            val third = (size.width - pad * 2) / 3f

            // Lines: thin, thick with round ends, dashed.
            val lineEnd = pad + third - pad
            drawLine(
                color = line,
                start = Offset(pad, pad * 1.5f),
                end = Offset(lineEnd, pad * 1.5f),
                strokeWidth = 1.dp.toPx(),
            )
            drawLine(
                color = accent,
                start = Offset(pad, pad * 3.5f),
                end = Offset(lineEnd, pad * 3.5f),
                strokeWidth = 8.dp.toPx(),
                cap = StrokeCap.Round,
            )
            drawLine(
                color = line,
                start = Offset(pad, pad * 5.5f),
                end = Offset(lineEnd, size.height - pad),
                strokeWidth = 3.dp.toPx(),
                pathEffect = PathEffect.dashPathEffect(floatArrayOf(10.dp.toPx(), 6.dp.toPx())),
            )

            // Arcs: an open stroke and a filled wedge.
            val arcSide = minOf(third - pad, size.height - pad * 2)
            val arcSize = Size(arcSide, arcSide)
            val arcLeft = pad + third
            drawArc(
                color = line,
                startAngle = 135f,
                sweepAngle = 270f,
                useCenter = false,
                topLeft = Offset(arcLeft, pad),
                size = arcSize,
                style = Stroke(width = 6.dp.toPx(), cap = StrokeCap.Round),
            )
            drawArc(
                color = accent,
                startAngle = -90f,
                sweepAngle = 120f,
                useCenter = true,
                topLeft = Offset(arcLeft + arcSize.width * 0.2f, pad + arcSize.height * 0.2f),
                size = Size(arcSize.width * 0.6f, arcSize.height * 0.6f),
            )

            // A path: a wave made of two curves, filled down to the bottom and outlined on top.
            val left = pad + third * 2
            val right = size.width - pad
            val middle = size.height / 2f
            val wave = Path().apply {
                moveTo(left, middle)
                val quarter = (right - left) / 4f
                cubicTo(left + quarter, pad, left + quarter, pad, left + quarter * 2, middle)
                cubicTo(left + quarter * 3, size.height - pad, left + quarter * 3, size.height - pad, right, middle)
            }
            val filled = Path().apply {
                addPath(wave)
                lineTo(right, size.height - pad)
                lineTo(left, size.height - pad)
                close()
            }
            drawPath(path = filled, color = soft)
            drawPath(path = wave, color = line, style = Stroke(width = 3.dp.toPx(), cap = StrokeCap.Round))
        }

        Caption(text = "Drawn text: it is on screen but it is not a Text element")
        Canvas(
            modifier = Modifier
                .fillMaxWidth()
                .height(88.dp)
                .outlined()
                .testTag("GFX-07-text"),
            contentDescription = "The words Drawn on a canvas, and a price tag that reads 49.00",
        ) {
            val pad = 16.dp.toPx()
            drawText(
                textMeasurer = textMeasurer,
                text = "Drawn on a canvas",
                topLeft = Offset(pad, pad),
                style = TextStyle(color = line, fontSize = 20.sp, fontWeight = FontWeight.Bold),
            )
            val price = textMeasurer.measure(
                text = "\$49.00",
                style = TextStyle(color = scheme.onTertiary, fontSize = 14.sp, fontWeight = FontWeight.Medium),
            )
            val tagPad = 8.dp.toPx()
            val tagTop = size.height - pad - price.size.height - tagPad
            drawRoundRect(
                color = accent,
                topLeft = Offset(pad, tagTop),
                size = Size(price.size.width + tagPad * 2, price.size.height + tagPad),
                cornerRadius = CornerRadius(6.dp.toPx()),
            )
            drawText(textLayoutResult = price, topLeft = Offset(pad + tagPad, tagTop + tagPad / 2))
        }

        Caption(text = "A small chart: orders on each day of one week")
        val orders = listOf(12, 24, 9, 22, 27, 31, 13)
        val days = listOf("Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun")
        Canvas(
            modifier = Modifier
                .fillMaxWidth()
                .height(180.dp)
                .outlined()
                .testTag("GFX-07-chart"),
            contentDescription = "Bar chart of orders from Monday to Sunday. Saturday is highest with 31, " +
                "Wednesday lowest with 9.",
        ) {
            val pad = 16.dp.toPx()
            val labelHeight = 20.dp.toPx()
            val chartBottom = size.height - pad - labelHeight
            val chartHeight = chartBottom - pad * 2
            val slot = (size.width - pad * 2) / orders.size
            val barWidth = slot * 0.55f
            val highest = orders.max()
            val average = orders.average().toFloat()

            // The axis and the dashed line of the average.
            drawLine(
                color = line,
                start = Offset(pad, chartBottom),
                end = Offset(size.width - pad, chartBottom),
                strokeWidth = 1.dp.toPx(),
            )
            val averageY = chartBottom - chartHeight * (average / highest)
            drawLine(
                color = accent,
                start = Offset(pad, averageY),
                end = Offset(size.width - pad, averageY),
                strokeWidth = 1.dp.toPx(),
                pathEffect = PathEffect.dashPathEffect(floatArrayOf(6.dp.toPx(), 4.dp.toPx())),
            )

            orders.forEachIndexed { index, count ->
                val barHeight = chartHeight * (count.toFloat() / highest)
                val left = pad + slot * index + (slot - barWidth) / 2
                drawRoundRect(
                    color = if (count == highest) accent else line,
                    topLeft = Offset(left, chartBottom - barHeight),
                    size = Size(barWidth, barHeight),
                    cornerRadius = CornerRadius(3.dp.toPx()),
                )
                val value = textMeasurer.measure(text = count.toString(), style = labelStyle)
                drawText(
                    textLayoutResult = value,
                    topLeft = Offset(
                        x = left + (barWidth - value.size.width) / 2,
                        y = chartBottom - barHeight - value.size.height - 2.dp.toPx(),
                    ),
                )
                val day = textMeasurer.measure(text = days[index], style = labelStyle)
                drawText(
                    textLayoutResult = day,
                    topLeft = Offset(left + (barWidth - day.size.width) / 2, chartBottom + 4.dp.toPx()),
                )
            }
        }
    }
}

/** The plain block most modifier samples start from. */
@Composable
private fun Sample(modifier: Modifier = Modifier, label: String = "Aa") {
    Block(label = label, modifier = modifier.size(56.dp), tone = 1)
}

/** GFX-08: the modifiers that change how an ordinary element is drawn. */
@Composable
internal fun DrawModifiers() {
    Element(
        id = "GFX-08",
        title = "Draw modifiers",
        note = "Each sample is an ordinary element with one modifier that changes how it is " +
            "drawn. Its place in the layout stays the same.",
    ) {
        val scheme = MaterialTheme.colorScheme
        val pattern = painterResource(Res.drawable.catalog_pattern)
        val rounded = RoundedCornerShape(12.dp)
        val shadowColor = scheme.onSurface

        Tiles {
            Tile(label = "alpha(0.4)", tag = "GFX-08-alpha") {
                Sample(modifier = Modifier.alpha(0.4f))
            }
            Tile(label = "blur(4 dp)", tag = "GFX-08-blur") {
                Image(
                    painter = pattern,
                    contentDescription = null,
                    modifier = Modifier
                        .size(72.dp)
                        .blur(4.dp),
                    contentScale = ContentScale.Crop,
                )
            }
            Tile(label = "clip(cut corners)", tag = "GFX-08-clip") {
                Image(
                    painter = pattern,
                    contentDescription = null,
                    modifier = Modifier
                        .size(72.dp)
                        .clip(CutCornerShape(18.dp)),
                    contentScale = ContentScale.Crop,
                )
            }
            Tile(label = "clipToBounds", tag = "GFX-08-clip-to-bounds") {
                // The inner block is moved half out of the frame. The frame cuts off what leaves it.
                Box(
                    modifier = Modifier
                        .size(72.dp)
                        .outlined()
                        .clipToBounds(),
                ) {
                    Sample(modifier = Modifier.offset(x = 36.dp, y = 36.dp))
                }
            }
            Tile(label = "drawBehind", tag = "GFX-08-draw-behind") {
                Text(
                    text = "Sale",
                    modifier = Modifier.drawBehind {
                        drawCircle(color = scheme.tertiaryContainer, radius = size.maxDimension * 0.8f)
                    },
                    color = scheme.onTertiaryContainer,
                    style = MaterialTheme.typography.titleMedium,
                )
            }
            Tile(label = "drawWithCache", tag = "GFX-08-draw-with-cache") {
                Box(
                    modifier = Modifier
                        .size(72.dp)
                        .drawWithCache {
                            // The brush and the path are built once for this size and reused on every draw.
                            val brush = Brush.linearGradient(listOf(scheme.tertiary, scheme.primary))
                            val diamond = Path().apply {
                                moveTo(size.width / 2, 0f)
                                lineTo(size.width, size.height / 2)
                                lineTo(size.width / 2, size.height)
                                lineTo(0f, size.height / 2)
                                close()
                            }
                            onDrawBehind { drawPath(path = diamond, brush = brush) }
                        },
                )
            }
            Tile(label = "drawWithContent", tag = "GFX-08-draw-with-content") {
                // Draws the element first, then a line across it.
                Sample(
                    modifier = Modifier.drawWithContent {
                        drawContent()
                        drawLine(
                            color = scheme.error,
                            start = Offset(0f, size.height),
                            end = Offset(size.width, 0f),
                            strokeWidth = 4.dp.toPx(),
                        )
                    },
                )
            }
            Tile(label = "dropShadow", tag = "GFX-08-drop-shadow") {
                Box(
                    modifier = Modifier
                        .size(56.dp)
                        .dropShadow(
                            shape = rounded,
                            shadow = Shadow(
                                radius = 8.dp,
                                color = shadowColor,
                                offset = DpOffset(4.dp, 6.dp),
                                alpha = 0.5f,
                            ),
                        )
                        // Not the page's own color: in the dark theme the block would not show.
                        .background(scheme.surfaceContainerHighest, rounded),
                )
            }
            Tile(label = "innerShadow", tag = "GFX-08-inner-shadow") {
                Box(
                    modifier = Modifier
                        .size(56.dp)
                        .background(scheme.primaryContainer, rounded)
                        .innerShadow(
                            shape = rounded,
                            shadow = Shadow(
                                radius = 8.dp,
                                color = shadowColor,
                                offset = DpOffset(3.dp, 3.dp),
                                alpha = 0.6f,
                            ),
                        ),
                )
            }
            Tile(label = "paint", tag = "GFX-08-paint") {
                // No Image element: the modifier draws the picture as this box's own content.
                // It does not clip, so a cropped picture needs clipToBounds as well.
                Box(
                    modifier = Modifier
                        .size(72.dp)
                        .clipToBounds()
                        .paint(painter = pattern, contentScale = ContentScale.Crop),
                )
            }
            Tile(label = "rotate(20)", tag = "GFX-08-rotate") {
                Sample(modifier = Modifier.rotate(20f))
            }
            Tile(label = "scale(1.4, 0.7)", tag = "GFX-08-scale") {
                Sample(modifier = Modifier.scale(scaleX = 1.4f, scaleY = 0.7f))
            }
            Tile(label = "shadow(8 dp)", tag = "GFX-08-shadow") {
                Box(
                    modifier = Modifier
                        .size(56.dp)
                        .shadow(elevation = 8.dp, shape = rounded)
                        .background(scheme.surfaceContainerHighest, rounded),
                )
            }
        }
        androidWithoutRenderEffects?.let { release ->
            Caption(
                text = "Android $release cannot blur: the blur sample is drawn sharp. " +
                    "It needs Android 12 or later.",
            )
        }
    }
}

/**
 * The Android release this runs on when it is older than Android 12, which cannot blur or apply
 * a render effect, such as "11". Null on a newer Android and on every other target: they all can.
 */
internal expect val androidWithoutRenderEffects: String?

/** GFX-09: one modifier that moves, turns, scales and blends a whole element. */
@Composable
internal fun GraphicsLayers() {
    Element(
        id = "GFX-09",
        title = "Modifier.graphicsLayer",
        note = "The element is drawn into a layer and the layer is transformed. The outline " +
            "shows where the layout still thinks the element is.",
    ) {
        val scheme = MaterialTheme.colorScheme
        val pattern = painterResource(Res.drawable.catalog_pattern)

        Tiles {
            Tile(label = "translation", tag = "GFX-09-translation") {
                Box(modifier = Modifier.outlined()) {
                    Sample(
                        modifier = Modifier.graphicsLayer {
                            translationX = 14.dp.toPx()
                            translationY = -10.dp.toPx()
                        },
                    )
                }
            }
            Tile(label = "rotationZ = 30", tag = "GFX-09-rotation-z") {
                Box(modifier = Modifier.outlined()) {
                    Sample(modifier = Modifier.graphicsLayer { rotationZ = 30f })
                }
            }
            Tile(label = "rotationX = 55", tag = "GFX-09-rotation-x") {
                Box(modifier = Modifier.outlined()) {
                    Sample(
                        modifier = Modifier.graphicsLayer {
                            rotationX = 55f
                            cameraDistance = 6f * density
                        },
                    )
                }
            }
            Tile(label = "rotationY = 55", tag = "GFX-09-rotation-y") {
                Box(modifier = Modifier.outlined()) {
                    Sample(
                        modifier = Modifier.graphicsLayer {
                            rotationY = 55f
                            cameraDistance = 6f * density
                        },
                    )
                }
            }
            Tile(label = "scale, from a corner", tag = "GFX-09-scale") {
                Box(modifier = Modifier.outlined()) {
                    Sample(
                        modifier = Modifier.graphicsLayer {
                            scaleX = 1.5f
                            scaleY = 0.6f
                            transformOrigin = TransformOrigin(0f, 0f)
                        },
                    )
                }
            }
            Tile(label = "alpha = 0.4", tag = "GFX-09-alpha") {
                Box(modifier = Modifier.outlined()) {
                    Sample(modifier = Modifier.graphicsLayer { alpha = 0.4f })
                }
            }
            Tile(label = "clip to a shape", tag = "GFX-09-clip") {
                Image(
                    painter = pattern,
                    contentDescription = null,
                    modifier = Modifier
                        .size(72.dp)
                        .graphicsLayer {
                            shape = CircleShape
                            clip = true
                        },
                    contentScale = ContentScale.Crop,
                )
            }
            Tile(label = "render effect: blur", tag = "GFX-09-render-effect") {
                Image(
                    painter = pattern,
                    contentDescription = null,
                    modifier = Modifier
                        .size(72.dp)
                        .graphicsLayer { renderEffect = BlurEffect(radiusX = 12f, radiusY = 12f) },
                    contentScale = ContentScale.Crop,
                )
            }
            Tile(label = "blend mode: Difference", tag = "GFX-09-blend-mode") {
                // The disc's layer is mixed with the picture under it instead of covering it.
                Box(modifier = Modifier.size(72.dp)) {
                    Image(
                        painter = pattern,
                        contentDescription = null,
                        modifier = Modifier.fillMaxSize(),
                        contentScale = ContentScale.Crop,
                    )
                    Box(
                        modifier = Modifier
                            .fillMaxSize()
                            .graphicsLayer { blendMode = BlendMode.Difference }
                            .background(Color.White, CircleShape),
                    )
                }
            }
        }
        androidWithoutRenderEffects?.let { release ->
            Caption(
                text = "Android $release has no render effects: that sample is drawn " +
                    "sharp. They need Android 12 or later.",
            )
        }

        val turn = rememberSliderState(value = 0f, trackRange = 0f..360f)
        Caption(text = "Turn the block: rotationZ = ${turn.value.roundToInt()} degrees")
        Slider(
            state = turn,
            onValueChange = { turn.value = it },
            // The slider starts close to the screen edge, where a sideways drag would begin the
            // system back gesture.
            modifier = Modifier
                .systemGestureExclusion()
                .semantics { contentDescription = "Rotation of the block" }
                .testTag("GFX-09-turn"),
        )
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(104.dp),
            contentAlignment = Alignment.Center,
        ) {
            Box(modifier = Modifier.outlined()) {
                Block(
                    label = "Turning",
                    modifier = Modifier
                        .size(width = 96.dp, height = 56.dp)
                        .graphicsLayer { rotationZ = turn.value }
                        .testTag("GFX-09-turning"),
                    tone = 1,
                )
            }
        }
        Spacer(Modifier.height(4.dp))
    }
}
