package io.rrmobile.demo.kmp.catalog.unstructured

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.luminance
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LifecycleEventEffect
import com.patrykandpatrick.vico.compose.cartesian.CartesianChartHost
import com.patrykandpatrick.vico.compose.cartesian.axis.HorizontalAxis
import com.patrykandpatrick.vico.compose.cartesian.axis.VerticalAxis
import com.patrykandpatrick.vico.compose.cartesian.data.CartesianChartModelProducer
import com.patrykandpatrick.vico.compose.cartesian.data.columnModel
import com.patrykandpatrick.vico.compose.cartesian.layer.rememberColumnCartesianLayer
import com.patrykandpatrick.vico.compose.cartesian.rememberCartesianChart
import com.patrykandpatrick.vico.compose.common.ProvideVicoTheme
import com.patrykandpatrick.vico.compose.m3.common.rememberM3VicoTheme
import io.github.alexzhirkevich.compottie.Compottie
import io.github.alexzhirkevich.compottie.ExperimentalCompottieApi
import io.github.alexzhirkevich.compottie.LottieCompositionSpec
import io.github.alexzhirkevich.compottie.dynamic.rememberLottieDynamicProperties
import io.github.alexzhirkevich.compottie.rememberLottieAnimatable
import io.github.alexzhirkevich.compottie.rememberLottieComposition
import io.github.alexzhirkevich.compottie.rememberLottiePainter
import io.rrmobile.demo.kmp.catalog.components.Caption
import io.rrmobile.demo.kmp.catalog.components.ChoiceChips
import io.rrmobile.demo.kmp.catalog.components.Element
import io.rrmobile.demo.kmp.catalog.components.outlined
import io.rrmobile.demo.kmp.platform.Target
import io.rrmobile.demo.kmp.platform.currentTarget
import io.rrmobile.demo.kmp.platform.embedded.BundledPages
import io.rrmobile.demo.kmp.platform.embedded.CameraAccess
import io.rrmobile.demo.kmp.platform.embedded.CameraNotice
import io.rrmobile.demo.kmp.platform.embedded.MapNotice
import io.rrmobile.demo.kmp.platform.embedded.MapPin
import io.rrmobile.demo.kmp.platform.embedded.MapSupport
import io.rrmobile.demo.kmp.platform.embedded.PlatformCameraPreview
import io.rrmobile.demo.kmp.platform.embedded.PlatformMap
import io.rrmobile.demo.kmp.platform.embedded.PlatformVideo
import io.rrmobile.demo.kmp.platform.embedded.PlatformWebView
import io.rrmobile.demo.kmp.platform.embedded.VideoNotice
import io.rrmobile.demo.kmp.platform.embedded.VideoState
import io.rrmobile.demo.kmp.platform.embedded.WebViewNotice
import io.rrmobile.demo.kmp.platform.embedded.WebViewState
import io.rrmobile.demo.kmp.platform.embedded.cameraOnTarget
import io.rrmobile.demo.kmp.platform.embedded.cameraPreviewName
import io.rrmobile.demo.kmp.platform.embedded.mapName
import io.rrmobile.demo.kmp.platform.embedded.mapSupport
import io.rrmobile.demo.kmp.platform.embedded.rememberBundledPages
import io.rrmobile.demo.kmp.platform.embedded.rememberCameraPermission
import io.rrmobile.demo.kmp.platform.embedded.videoOnTarget
import io.rrmobile.demo.kmp.platform.embedded.videoPlayerName
import io.rrmobile.demo.kmp.platform.embedded.webViewName
import io.rrmobile.demo.kmp.platform.embedded.webViewOnTarget
import io.rrmobile.demo.kmp.resources.Res
import io.rrmobile.demo.kmp.resources.ic_map
import io.rrmobile.demo.kmp.sdk.RecordedWebView
import io.rrmobile.demo.kmp.shop.data.ShopAccount
import org.jetbrains.compose.resources.painterResource

/** The origins whose pages are recorded: the bundled page's and its frame's. */
private val PageOrigins = setOf(BundledPages.PAGE_ORIGIN, BundledPages.FRAME_ORIGIN)

@Composable
internal fun WebPage() {
    Element(
        id = "PLC-03",
        title = webViewName,
        note = "A bundled HTML page that the SDK records with rrweb, inside the page: a heading, a list, " +
            "two text fields, a part that opens and a frame from a second origin. The page has no script " +
            "of its own; the SDK's script loads rrweb from rrweb's CDN." +
            if (currentTarget == Target.Ios) {
                " On iOS the page has an address of the app's own, which is no website a recording " +
                    "can name, so there the recording shows the web placeholder."
            } else {
                ""
            },
    ) {
        if (!webViewOnTarget) {
            WebViewNotice()
            return@Element
        }
        val dark = MaterialTheme.colorScheme.background.luminance() < 0.5f
        // The page is read again when the theme flips, and shown in the other colors.
        // rrweb will run in the page, so the page needs JavaScript.
        val pages = rememberBundledPages("catalog_page.html", dark = dark, javaScript = true, "catalog_frame.html")
        val modifier = Modifier
            .fillMaxWidth()
            .height(340.dp)
            .outlined()
            .testTag("PLC-03-web-view")
        if (pages == null) {
            Box(modifier)
            return@Element
        }
        key(pages) {
            val webView = remember { WebViewState() }
            // The SDK finds the web view inside the wrapper and is told before the page loads.
            RecordedWebView(origins = PageOrigins, onReady = { webView.load(pages.address) }) {
                PlatformWebView(content = pages, modifier = modifier, state = webView, loadFirstPage = false)
            }
        }
    }
}

@Composable
internal fun MapWithPins() {
    Element(
        id = "PLC-04",
        title = mapName,
        note = "The shop's stores as pins on a map. The map is a view of the target's own that " +
            "draws its own tiles.",
    ) {
        when (mapSupport()) {
            MapSupport.Shown -> {
                val pins = remember { ShopAccount.stores.map { MapPin(it.id, it.name, it.street, it.latitude, it.longitude) } }
                PlatformMap(
                    pins = pins,
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(260.dp)
                        .clip(MaterialTheme.shapes.medium)
                        .testTag("PLC-04-map"),
                )
            }
            MapSupport.NoKey -> NoMapKey()
            MapSupport.NotOnTarget -> MapNotice()
        }
    }
}

/** What stands in for the map when the Android build has no key. */
@Composable
private fun NoMapKey() {
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        modifier = Modifier
            .fillMaxWidth()
            .clip(MaterialTheme.shapes.medium)
            .background(MaterialTheme.colorScheme.surfaceContainerHigh)
            .padding(24.dp)
            .testTag("PLC-04-no-map-key"),
    ) {
        Icon(
            painter = painterResource(Res.drawable.ic_map),
            contentDescription = null,
            tint = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier.size(40.dp),
        )
        Spacer(Modifier.height(8.dp))
        Text(text = "No map key", style = MaterialTheme.typography.titleMedium)
        Spacer(Modifier.height(4.dp))
        Text(
            text = "This build has no Google Maps key, so the map is not shown. " +
                "Put MAPS_API_KEY in local.properties and build again to see it.",
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            textAlign = TextAlign.Center,
        )
    }
}

private val Surfaces = listOf("TextureView", "SurfaceView")

@Composable
internal fun Video() {
    Element(
        id = "PLC-05",
        title = videoPlayerName,
        note = "The shop's bundled clip: eight seconds, silent, looping. " + when (currentTarget) {
            Target.Android -> "PlayerSurface draws it on a TextureView, inside the window, or on a " +
                "SurfaceView, in a layer of its own behind it."
            Target.Ios -> "An AVPlayerLayer draws it, inside a UIView."
            Target.Web -> "The browser draws it, in an element that lies over the app's canvas."
            Target.Desktop -> "Each target plays it with its own player."
        },
    ) {
        if (!videoOnTarget) {
            VideoNotice()
            return@Element
        }
        var surface by rememberSaveable { mutableIntStateOf(0) }
        val video = remember { VideoState() }
        LifecycleEventEffect(Lifecycle.Event.ON_PAUSE) { video.pause() }

        // Only Android has two kinds of surface to choose from.
        if (currentTarget == Target.Android) {
            ChoiceChips(options = Surfaces, selected = surface, onSelect = { surface = it }, tag = "PLC-05-surface")
        }
        Box(
            modifier = Modifier
                .padding(top = 8.dp)
                .fillMaxWidth()
                .aspectRatio(16f / 9f)
                .clip(MaterialTheme.shapes.medium)
                .background(Color.Black)
                .testTag("PLC-05-video"),
        ) {
            PlatformVideo(state = video, modifier = Modifier.fillMaxSize(), ownLayer = surface == 1)
        }
        Row(
            modifier = Modifier.padding(top = 8.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            FilledTonalButton(
                onClick = { video.toggle() },
                modifier = Modifier.testTag("PLC-05-play"),
            ) {
                Text(text = if (video.playing) "Pause" else "Play")
            }
            Text(
                text = if (video.playing) "Playing" else "Paused",
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.testTag("PLC-05-state"),
            )
        }
    }
}

@Composable
internal fun Camera() {
    Element(
        id = "PLC-06",
        title = cameraPreviewName,
        note = "The camera's live picture, drawn by the target on a surface of its own. It starts " +
            "only when asked and stops when the page goes. No picture is taken or kept.",
    ) {
        if (!cameraOnTarget) {
            CameraNotice()
            return@Element
        }
        val permission = rememberCameraPermission()
        var on by remember { mutableStateOf(false) }
        var problem by remember { mutableStateOf<String?>(null) }
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(240.dp)
                .clip(MaterialTheme.shapes.medium)
                .background(Color.Black)
                .testTag("PLC-06-camera"),
            contentAlignment = Alignment.Center,
        ) {
            when {
                on -> PlatformCameraPreview(
                    onError = {
                        problem = it
                        on = false
                    },
                    modifier = Modifier
                        .fillMaxSize()
                        .testTag("PLC-06-viewfinder"),
                )
                else -> Text(
                    text = problem ?: "The camera is off",
                    color = Color.White,
                    textAlign = TextAlign.Center,
                    modifier = Modifier.padding(24.dp),
                )
            }
        }
        FilledTonalButton(
            onClick = {
                problem = null
                when {
                    on -> on = false
                    permission.access == CameraAccess.Granted -> on = true
                    else -> permission.request { granted ->
                        if (granted) on = true else problem = "The app may not use the camera. It can be allowed in the system settings."
                    }
                }
            },
            modifier = Modifier
                .padding(top = 8.dp)
                .testTag("PLC-06-toggle"),
        ) {
            Text(text = if (on) "Stop the camera" else "Start the camera")
        }
    }
}

// Compottie marks changing a file's colors as experimental.
@OptIn(ExperimentalCompottieApi::class)
@Composable
internal fun Lottie() {
    Element(
        id = "PLC-07",
        title = "Lottie",
        note = "The shop's order confirmation, drawn by Compottie onto a Canvas from a Lottie JSON file. " +
            "It plays once when asked, or loops until the switch is turned off.",
    ) {
        val composition by rememberLottieComposition {
            LottieCompositionSpec.JsonString(Res.readBytes("files/order_confirmed.json").decodeToString())
        }
        val animatable = rememberLottieAnimatable()
        var loop by rememberSaveable { mutableStateOf(false) }
        var plays by rememberSaveable { mutableIntStateOf(0) }
        LaunchedEffect(composition, plays, loop) {
            val ready = composition ?: return@LaunchedEffect
            if (plays == 0 && !loop) {
                // Before the first play the animation rests on its last frame.
                animatable.snapTo(ready, progress = 1f)
            } else {
                animatable.animate(ready, iterations = if (loop) Compottie.IterateForever else 1)
            }
        }
        // The file's own colors give way to the theme's.
        val accent = MaterialTheme.colorScheme.primary
        val onAccent = MaterialTheme.colorScheme.onPrimary
        val colors = rememberLottieDynamicProperties(accent, onAccent) {
            shapeLayer("circle") { fill("**") { color { accent } } }
            shapeLayer("ring") { stroke("**") { color { accent } } }
            shapeLayer("check") { stroke("**") { color { onAccent } } }
        }
        Row(verticalAlignment = Alignment.CenterVertically) {
            Image(
                painter = rememberLottiePainter(
                    composition = composition,
                    progress = { animatable.progress },
                    dynamicProperties = colors,
                ),
                contentDescription = null,
                modifier = Modifier
                    .size(140.dp)
                    .testTag("PLC-07-animation"),
            )
            Spacer(Modifier.width(16.dp))
            Column {
                FilledTonalButton(onClick = { plays += 1 }, enabled = !loop, modifier = Modifier.testTag("PLC-07-play")) {
                    Text(text = "Play")
                }
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(text = "Loop", modifier = Modifier.padding(end = 12.dp))
                    Switch(checked = loop, onCheckedChange = { loop = it }, modifier = Modifier.testTag("PLC-07-loop"))
                }
            }
        }
    }
}

@Composable
internal fun Charts() {
    Element(
        id = "PLC-08",
        title = "A chart drawn by a library",
        note = "Six numbers as bars. Vico draws on a Compose Canvas, the same way on every target. " +
            "The second chart of apps/android, MPAndroidChart, is an Android View and is not here.",
    ) {
        var round by rememberSaveable { mutableIntStateOf(0) }
        val values = remember(round) { List(6) { index -> (index * 37 + round * 53) % 90 + 10 } }
        Caption(text = "Vico, a Compose library")
        VicoChart(values = values)
        OutlinedButton(
            onClick = { round += 1 },
            modifier = Modifier
                .padding(top = 8.dp)
                .testTag("PLC-08-new-numbers"),
        ) {
            Text(text = "New numbers")
        }
    }
}

@Composable
private fun VicoChart(values: List<Int>) {
    val producer = remember { CartesianChartModelProducer() }
    LaunchedEffect(values) {
        producer.runTransaction { columnModel { series(values) } }
    }
    ProvideVicoTheme(rememberM3VicoTheme()) {
        CartesianChartHost(
            chart = rememberCartesianChart(
                rememberColumnCartesianLayer(),
                startAxis = VerticalAxis.rememberStart(),
                bottomAxis = HorizontalAxis.rememberBottom(),
            ),
            modelProducer = producer,
            modifier = Modifier
                .fillMaxWidth()
                .height(200.dp)
                .testTag("PLC-08-vico"),
        )
    }
}
