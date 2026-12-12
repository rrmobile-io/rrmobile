package com.example.rrmobile.compose.catalog.graphics

import androidx.compose.foundation.Image
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.FlowRowScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.CutCornerShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.BlendMode
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.ColorMatrix
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.R
import com.example.rrmobile.compose.catalog.components.Caption
import com.example.rrmobile.compose.catalog.components.ChoiceChips
import com.example.rrmobile.compose.catalog.components.Element
import com.example.rrmobile.compose.catalog.components.SectionPage

/**
 * Catalog section GFX: images and graphics. Rows GFX-01 to GFX-13.
 *
 * The two bundled pictures (res/drawable-nodpi/catalog_pattern.png and catalog_pattern_b.webp)
 * were made for this app: stripes, a disc, a square and a frame, so that cropping, stretching
 * and filters are easy to see. Network images come from DemoImages, as everywhere in the app.
 *
 * The network, runtime and animated images (GFX-03 to GFX-06) are in LoadedImages.kt, the canvas
 * and the modifiers that draw (GFX-07 to GFX-09) in Drawing.kt, and backgrounds, borders, shapes
 * and surfaces (GFX-10 to GFX-13) in ShapesAndSurfaces.kt.
 */
@Composable
fun GraphicsSectionScreen(onBack: () -> Unit, onOpenSettings: () -> Unit) {
    SectionPage(title = "Images and graphics", tag = "GFX", onBack = onBack, onOpenSettings = onOpenSettings) {
        ResourceImages()
        HorizontalDivider()
        ClippedImages()
        HorizontalDivider()
        NetworkImages()
        HorizontalDivider()
        SensitiveUrlImage()
        HorizontalDivider()
        RuntimeImage()
        HorizontalDivider()
        AnimatedVectors()
        HorizontalDivider()
        CanvasDrawing()
        HorizontalDivider()
        DrawModifiers()
        HorizontalDivider()
        GraphicsLayers()
        HorizontalDivider()
        Backgrounds()
        HorizontalDivider()
        Borders()
        HorizontalDivider()
        Shapes()
        HorizontalDivider()
        ExternalSurfaces()
    }
}

/** A wrapping row of [Tile]s. */
@Composable
internal fun Tiles(modifier: Modifier = Modifier, content: @Composable FlowRowScope.() -> Unit) {
    FlowRow(
        modifier = modifier,
        horizontalArrangement = Arrangement.spacedBy(12.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
        content = content,
    )
}

/**
 * One sample of a row that compares many variants: a box for the sample and its name under it.
 *
 * @param tag the test tag of the box, when a check needs to find this sample
 */
@Composable
internal fun Tile(
    label: String,
    modifier: Modifier = Modifier,
    width: Dp = 96.dp,
    height: Dp = 96.dp,
    tag: String? = null,
    content: @Composable BoxScope.() -> Unit,
) {
    Column(modifier = modifier.width(width), horizontalAlignment = Alignment.CenterHorizontally) {
        Box(
            modifier = Modifier
                .size(width = width, height = height)
                .then(if (tag != null) Modifier.testTag(tag) else Modifier),
            contentAlignment = Alignment.Center,
            content = content,
        )
        Spacer(Modifier.height(4.dp))
        Text(
            text = label,
            style = MaterialTheme.typography.labelSmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            textAlign = TextAlign.Center,
        )
    }
}

private const val PATTERN = "Striped pattern with an orange disc and a black square"

@Composable
private fun ResourceImages() {
    Element(
        id = "GFX-01",
        title = "Image from resources",
        note = "Pictures that ship inside the app. The same PNG is used for every sample below, " +
            "so only the option under test changes.",
    ) {
        // The bitmap painter is shared by every sample. A vector painter is not: it keeps a
        // drawing of one size, so each sample that shows the vector asks for a painter of its own.
        val pattern = painterResource(R.drawable.catalog_pattern)
        val frame = Modifier.border(width = 1.dp, color = MaterialTheme.colorScheme.outlineVariant)

        Caption(text = "Three kinds of bundled image")
        Tiles {
            Tile(label = "PNG", tag = "GFX-01-png") {
                Image(painter = pattern, contentDescription = PATTERN)
            }
            Tile(label = "WebP", tag = "GFX-01-webp") {
                Image(
                    painter = painterResource(R.drawable.catalog_pattern_b),
                    contentDescription = "Striped pattern with a blue disc and a navy square",
                )
            }
            Tile(label = "Vector drawable", tag = "GFX-01-vector") {
                Image(
                    painter = painterResource(R.drawable.ic_launcher),
                    contentDescription = "Dark square with an orange disc",
                    modifier = Modifier.size(72.dp),
                )
            }
        }

        Caption(text = "Every ContentScale, in a square frame. The picture is wider than it is tall")
        val scales = listOf(
            "Fit" to ContentScale.Fit,
            "Crop" to ContentScale.Crop,
            "FillBounds" to ContentScale.FillBounds,
            "FillWidth" to ContentScale.FillWidth,
            "FillHeight" to ContentScale.FillHeight,
            "Inside" to ContentScale.Inside,
            "None" to ContentScale.None,
        )
        Tiles {
            scales.forEach { (name, scale) ->
                Tile(label = name, tag = "GFX-01-scale-${name.lowercase()}") {
                    Image(
                        painter = pattern,
                        contentDescription = null,
                        modifier = Modifier
                            .fillMaxSize()
                            .then(frame),
                        contentScale = scale,
                    )
                }
            }
        }
        Caption(text = "Inside and Fit differ only for a picture smaller than its frame: the 48 dp vector")
        Tiles {
            Tile(label = "Inside") {
                Image(
                    painter = painterResource(R.drawable.ic_launcher),
                    contentDescription = null,
                    modifier = Modifier
                        .fillMaxSize()
                        .then(frame),
                    contentScale = ContentScale.Inside,
                )
            }
            Tile(label = "Fit") {
                Image(
                    painter = painterResource(R.drawable.ic_launcher),
                    contentDescription = null,
                    modifier = Modifier
                        .fillMaxSize()
                        .then(frame),
                    contentScale = ContentScale.Fit,
                )
            }
        }

        Caption(text = "Alignment: the 48 dp vector with ContentScale.None in a wide frame")
        val alignments = listOf(
            "TopStart" to Alignment.TopStart,
            "Center" to Alignment.Center,
            "BottomEnd" to Alignment.BottomEnd,
        )
        var alignment by remember { mutableIntStateOf(0) }
        ChoiceChips(
            options = alignments.map { it.first },
            selected = alignment,
            onSelect = { alignment = it },
            tag = "GFX-01-alignment",
        )
        Spacer(Modifier.height(8.dp))
        Image(
            painter = painterResource(R.drawable.ic_launcher),
            contentDescription = null,
            modifier = Modifier
                .fillMaxWidth()
                .height(96.dp)
                .then(frame)
                .testTag("GFX-01-aligned"),
            alignment = alignments[alignment].second,
            contentScale = ContentScale.None,
        )

        Caption(text = "Alpha")
        Tiles {
            listOf(1f, 0.6f, 0.3f).forEach { alpha ->
                Tile(label = "alpha = $alpha", height = 64.dp) {
                    Image(painter = pattern, contentDescription = null, alpha = alpha)
                }
            }
        }

        Caption(text = "Color filter")
        Tiles {
            Tile(label = "Tint on a vector", height = 64.dp) {
                Image(
                    painter = painterResource(R.drawable.ic_shopping_bag),
                    contentDescription = "Bag",
                    modifier = Modifier.size(56.dp),
                    colorFilter = ColorFilter.tint(MaterialTheme.colorScheme.tertiary),
                )
            }
            Tile(label = "Tint, Multiply", height = 64.dp) {
                Image(
                    painter = pattern,
                    contentDescription = null,
                    colorFilter = ColorFilter.tint(Color(0xFF6FA8DC), BlendMode.Multiply),
                )
            }
            Tile(label = "Matrix: grayscale", height = 64.dp) {
                Image(
                    painter = pattern,
                    contentDescription = null,
                    colorFilter = ColorFilter.colorMatrix(ColorMatrix().apply { setToSaturation(0f) }),
                )
            }
            Tile(label = "Lighting", height = 64.dp) {
                Image(
                    painter = pattern,
                    contentDescription = null,
                    colorFilter = ColorFilter.lighting(multiply = Color(0xFFB0B0B0), add = Color(0xFF002040)),
                )
            }
        }
    }
}

@Composable
private fun ClippedImages() {
    Element(
        id = "GFX-02",
        title = "Image clipped",
        note = "The picture is cropped to fill a square, then cut to a shape. A border follows the same shape.",
    ) {
        val pattern = painterResource(R.drawable.catalog_pattern)
        val rounded = RoundedCornerShape(20.dp)
        val cut = CutCornerShape(20.dp)
        val borderColor = MaterialTheme.colorScheme.primary
        Tiles {
            Tile(label = "Circle", tag = "GFX-02-circle") {
                Image(
                    painter = pattern,
                    contentDescription = PATTERN,
                    modifier = Modifier
                        .size(88.dp)
                        .clip(CircleShape),
                    contentScale = ContentScale.Crop,
                )
            }
            Tile(label = "Rounded", tag = "GFX-02-rounded") {
                Image(
                    painter = pattern,
                    contentDescription = PATTERN,
                    modifier = Modifier
                        .size(88.dp)
                        .clip(rounded),
                    contentScale = ContentScale.Crop,
                )
            }
            Tile(label = "Cut corners") {
                Image(
                    painter = pattern,
                    contentDescription = PATTERN,
                    modifier = Modifier
                        .size(88.dp)
                        .clip(cut),
                    contentScale = ContentScale.Crop,
                )
            }
            Tile(label = "Circle, border", tag = "GFX-02-circle-border") {
                Image(
                    painter = pattern,
                    contentDescription = PATTERN,
                    modifier = Modifier
                        .size(88.dp)
                        .border(width = 3.dp, color = borderColor, shape = CircleShape)
                        .padding(6.dp)
                        .clip(CircleShape),
                    contentScale = ContentScale.Crop,
                )
            }
            Tile(label = "Rounded, border", tag = "GFX-02-rounded-border") {
                Image(
                    painter = pattern,
                    contentDescription = PATTERN,
                    modifier = Modifier
                        .size(88.dp)
                        .clip(rounded)
                        .border(width = 3.dp, color = borderColor, shape = rounded),
                    contentScale = ContentScale.Crop,
                )
            }
        }
    }
}
