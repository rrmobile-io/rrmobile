package io.rrmobile.demo.kmp.catalog.graphics

import io.rrmobile.demo.kmp.resources.*
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.FilterQuality
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.Paint
import androidx.compose.ui.graphics.Canvas as BitmapCanvas
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import org.jetbrains.compose.resources.painterResource
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.dp
import coil3.compose.AsyncImage
import coil3.compose.AsyncImagePainter
import coil3.compose.LocalPlatformContext
import coil3.compose.SubcomposeAsyncImage
import coil3.request.CachePolicy
import coil3.request.ImageRequest
import io.rrmobile.demo.kmp.catalog.components.Caption
import io.rrmobile.demo.kmp.catalog.components.Element
import io.rrmobile.demo.kmp.shop.data.DemoImages
import io.rrmobile.demo.kmp.sdk.rrImageUrl
import kotlin.random.Random

private fun AsyncImagePainter.State.label(): String = when (this) {
    is AsyncImagePainter.State.Empty -> "not started"
    is AsyncImagePainter.State.Loading -> "loading"
    is AsyncImagePainter.State.Success -> "success"
    is AsyncImagePainter.State.Error -> "error"
}

/**
 * A request for the image in [slot] that reads and writes no cache, so it goes to the network
 * every time and its loading state can be seen.
 */
@Composable
private fun rememberUncachedRequest(slot: String): ImageRequest {
    val context = LocalPlatformContext.current
    return remember(slot, context) {
        ImageRequest.Builder(context)
            .data(DemoImages.url(slot))
            .memoryCachePolicy(CachePolicy.DISABLED)
            .diskCachePolicy(CachePolicy.DISABLED)
            .build()
    }
}

/**
 * One network image with its name and the state Coil reports for it.
 *
 * @param content draws the image; it calls its argument with the name of each new state
 */
@Composable
private fun LoadTile(label: String, tag: String, content: @Composable BoxScope.(report: (String) -> Unit) -> Unit) {
    var state by remember { mutableStateOf("not started") }
    Column(modifier = Modifier.width(160.dp)) {
        Box(
            modifier = Modifier
                .size(width = 160.dp, height = 120.dp)
                .clip(MaterialTheme.shapes.medium)
                .background(MaterialTheme.colorScheme.surfaceContainerHigh)
                .testTag(tag),
            contentAlignment = Alignment.Center,
        ) {
            content { state = it }
        }
        Spacer(Modifier.height(4.dp))
        Text(text = label, style = MaterialTheme.typography.labelMedium)
        Text(
            text = "State: $state",
            modifier = Modifier.testTag("$tag-state"),
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
    }
}

/** GFX-03: the four things a network image can show. */
@Composable
internal fun NetworkImages() {
    Element(
        id = "GFX-03",
        title = "Network image",
        note = "Coil's AsyncImage and SubcomposeAsyncImage. The two slow samples ask for a picture " +
            "the server holds back for 3 seconds, with Coil's caches off, so their loading state " +
            "shows every time.",
    ) {
        var attempt by remember { mutableIntStateOf(1) }
        OutlinedButton(onClick = { attempt++ }, modifier = Modifier.testTag("GFX-03-reload")) {
            Text(text = "Load all four again")
        }
        Spacer(Modifier.height(12.dp))
        // A new attempt throws the four samples away and builds them again, which starts new loads.
        key(attempt) {
            Tiles {
                LoadTile(label = "Success", tag = "GFX-03-success") { report ->
                    AsyncImage(
                        model = DemoImages.url("catalog-photo-01"),
                        contentDescription = "White backpack",
                        modifier = Modifier
                            .fillMaxSize()
                            .padding(8.dp)
                            .rrImageUrl(DemoImages.url("catalog-photo-01")),
                        onState = { report(it.label()) },
                    )
                }
                LoadTile(label = "Loading: a spinner in the loading slot", tag = "GFX-03-loading") { report ->
                    SubcomposeAsyncImage(
                        model = rememberUncachedRequest("catalog-slow-01"),
                        contentDescription = "Grey picture with the words Slow image",
                        modifier = Modifier.fillMaxSize().rrImageUrl(DemoImages.url("catalog-slow-01")),
                        loading = {
                            Box(contentAlignment = Alignment.Center) { CircularProgressIndicator() }
                        },
                        onLoading = { report(it.label()) },
                        onSuccess = { report(it.label()) },
                        onError = { report(it.label()) },
                        contentScale = ContentScale.Crop,
                    )
                }
                LoadTile(label = "Placeholder: a bundled picture until it arrives", tag = "GFX-03-placeholder") { report ->
                    AsyncImage(
                        model = rememberUncachedRequest("catalog-slow-01"),
                        contentDescription = "Grey picture with the words Slow image",
                        modifier = Modifier.fillMaxSize().rrImageUrl(DemoImages.url("catalog-slow-01")),
                        placeholder = painterResource(Res.drawable.catalog_pattern),
                        onLoading = { report(it.label()) },
                        onSuccess = { report(it.label()) },
                        onError = { report(it.label()) },
                        contentScale = ContentScale.Crop,
                    )
                }
                LoadTile(label = "Error: the address does not exist", tag = "GFX-03-error") { report ->
                    SubcomposeAsyncImage(
                        model = rememberUncachedRequest("catalog-missing-01"),
                        contentDescription = "A picture that cannot be loaded",
                        modifier = Modifier.fillMaxSize().rrImageUrl(DemoImages.url("catalog-missing-01")),
                        error = {
                            Column(
                                horizontalAlignment = Alignment.CenterHorizontally,
                                verticalArrangement = Arrangement.Center,
                            ) {
                                Icon(
                                    painter = painterResource(Res.drawable.ic_error),
                                    contentDescription = null,
                                    tint = MaterialTheme.colorScheme.error,
                                )
                                Text(text = "Could not load", style = MaterialTheme.typography.labelMedium)
                            }
                        },
                        onLoading = { report(it.label()) },
                        onSuccess = { report(it.label()) },
                        onError = { report(it.label()) },
                    )
                }
            }
        }
    }
}

/** GFX-04: a picture whose address is itself something to protect. */
@Composable
internal fun SensitiveUrlImage() {
    Element(
        id = "GFX-04",
        title = "Network image with a sensitive URL",
        note = "The address of this picture carries a token and a user name in its query string, " +
            "as signed image addresses do. Both are made up, and the server ignores them. " +
            "The app's transformImageUrlFn cuts the query string off before the address is recorded. " +
            "The text below is ordinary text and is recorded as it is.",
    ) {
        val url = DemoImages.url("catalog-token-01")
        Box(
            modifier = Modifier
                .size(width = 160.dp, height = 120.dp)
                .clip(MaterialTheme.shapes.medium)
                .background(MaterialTheme.colorScheme.surfaceContainerHigh),
        ) {
            AsyncImage(
                model = url,
                contentDescription = "White backpack, second view",
                modifier = Modifier
                    .fillMaxSize()
                    .padding(8.dp)
                    .rrImageUrl(url)
                    .testTag("GFX-04-image"),
            )
        }
        Caption(text = "The address it is loaded from")
        SelectionContainer {
            Text(
                text = url,
                modifier = Modifier.testTag("GFX-04-url"),
                style = MaterialTheme.typography.bodySmall.copy(fontFamily = FontFamily.Monospace),
            )
        }
    }
}

private const val CODE_MODULES = 25
private const val CODE_MARGIN = 2

/**
 * A bitmap that looks like a QR code: three corner marks and a field of dots picked from [seed].
 * It encodes nothing. One pixel is one dot; the screen scales it up.
 */
private fun fakeCode(seed: Int): ImageBitmap {
    val size = CODE_MODULES + CODE_MARGIN * 2
    // Drawn with Compose's own canvas, which every target has: each dot is a square of one
    // pixel, with no smoothing, so the bitmap holds only pure white and pure black.
    val bitmap = ImageBitmap(size, size)
    val canvas = BitmapCanvas(bitmap)
    val paint = Paint().apply { isAntiAlias = false }
    paint.color = Color.White
    canvas.drawRect(0f, 0f, size.toFloat(), size.toFloat(), paint)
    paint.color = Color.Black
    fun dot(x: Int, y: Int) {
        val left = (x + CODE_MARGIN).toFloat()
        val top = (y + CODE_MARGIN).toFloat()
        canvas.drawRect(left, top, left + 1f, top + 1f, paint)
    }
    val last = CODE_MODULES - 8
    fun inCornerMark(x: Int, y: Int) = (x < 8 && y < 8) || (x >= last && y < 8) || (x < 8 && y >= last)

    val random = Random(seed)
    for (y in 0 until CODE_MODULES) {
        for (x in 0 until CODE_MODULES) {
            if (!inCornerMark(x, y) && random.nextBoolean()) dot(x, y)
        }
    }
    fun cornerMark(left: Int, top: Int) {
        for (dy in 0..6) {
            for (dx in 0..6) {
                val ring = dx == 0 || dx == 6 || dy == 0 || dy == 6
                val core = dx in 2..4 && dy in 2..4
                if (ring || core) dot(left + dx, top + dy)
            }
        }
    }
    cornerMark(0, 0)
    cornerMark(CODE_MODULES - 7, 0)
    cornerMark(0, CODE_MODULES - 7)
    return bitmap
}

/** GFX-05: a picture that exists only in memory. */
@Composable
internal fun RuntimeImage() {
    Element(
        id = "GFX-05",
        title = "Runtime image",
        note = "A bitmap the app draws in memory while it runs. It has no file and no address. " +
            "This one looks like a QR code and encodes nothing.",
    ) {
        var seed by remember { mutableIntStateOf(1) }
        val code = remember(seed) { fakeCode(seed) }
        Row(verticalAlignment = Alignment.CenterVertically) {
            Image(
                bitmap = code,
                contentDescription = "A generated pattern that looks like a QR code",
                modifier = Modifier
                    .size(160.dp)
                    .testTag("GFX-05-image"),
                // Keeps the dots sharp when the small bitmap is scaled up.
                filterQuality = FilterQuality.None,
            )
            Spacer(Modifier.width(16.dp))
            Column {
                Text(
                    text = "Pattern $seed\n${code.width} by ${code.height} pixels, shown at 160 dp",
                    modifier = Modifier.testTag("GFX-05-info"),
                    style = MaterialTheme.typography.bodySmall,
                )
                Spacer(Modifier.height(8.dp))
                OutlinedButton(onClick = { seed++ }, modifier = Modifier.testTag("GFX-05-next")) {
                    Text(text = "Make another")
                }
            }
        }
    }
}

/** GFX-06: icons whose drawing animates between two states. */
@Composable
internal fun AnimatedVectors() {
    Element(
        id = "GFX-06",
        title = "Animated vector drawable",
        note = "Two animated vectors from res/drawable. Tap one to play it to its other state, " +
            "or let both play back and forth without end.",
    ) {
        AnimatedVectorSamples()
    }
}

/**
 * The two animated vectors of GFX-06 and their switch. An animated vector drawable is an Android
 * resource, read by Android's Compose only; the other targets show a notice in its place.
 */
@Composable
internal expect fun AnimatedVectorSamples()
