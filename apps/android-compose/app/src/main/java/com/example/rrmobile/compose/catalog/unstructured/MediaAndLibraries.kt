package com.example.rrmobile.compose.catalog.unstructured

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.net.Uri
import android.webkit.WebView
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.camera.compose.CameraXViewfinder
import androidx.camera.core.CameraInfoUnavailableException
import androidx.camera.core.CameraSelector
import androidx.camera.core.Preview
import androidx.camera.core.SurfaceRequest
import androidx.camera.lifecycle.ProcessCameraProvider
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
import androidx.compose.runtime.DisposableEffect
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
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.core.content.ContextCompat
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LifecycleEventEffect
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.ui.compose.PlayerSurface
import androidx.media3.ui.compose.SURFACE_TYPE_SURFACE_VIEW
import androidx.media3.ui.compose.SURFACE_TYPE_TEXTURE_VIEW
import com.airbnb.lottie.LottieProperty
import com.airbnb.lottie.compose.LottieAnimation
import com.airbnb.lottie.compose.LottieCompositionSpec
import com.airbnb.lottie.compose.LottieConstants
import com.airbnb.lottie.compose.rememberLottieAnimatable
import com.airbnb.lottie.compose.rememberLottieComposition
import com.airbnb.lottie.compose.rememberLottieDynamicProperties
import com.airbnb.lottie.compose.rememberLottieDynamicProperty
import com.example.rrmobile.RecordedWebView
import com.example.rrmobile.compose.BuildConfig
import com.example.rrmobile.compose.R
import com.example.rrmobile.compose.catalog.components.Caption
import com.example.rrmobile.compose.catalog.components.ChoiceChips
import com.example.rrmobile.compose.catalog.components.Element
import com.example.rrmobile.compose.catalog.components.outlined
import com.example.rrmobile.compose.sdk.Recording
import com.example.rrmobile.compose.shop.data.ShopAccount
import com.github.mikephil.charting.charts.BarChart
import com.github.mikephil.charting.components.XAxis
import com.github.mikephil.charting.data.BarData
import com.github.mikephil.charting.data.BarDataSet
import com.github.mikephil.charting.data.BarEntry
import com.google.android.gms.maps.model.CameraPosition
import com.google.android.gms.maps.model.LatLng
import com.google.maps.android.compose.GoogleMap
import com.google.maps.android.compose.Marker
import com.google.maps.android.compose.rememberCameraPositionState
import com.google.maps.android.compose.rememberUpdatedMarkerState
import com.patrykandpatrick.vico.compose.cartesian.CartesianChartHost
import com.patrykandpatrick.vico.compose.cartesian.axis.HorizontalAxis
import com.patrykandpatrick.vico.compose.cartesian.axis.VerticalAxis
import com.patrykandpatrick.vico.compose.cartesian.data.CartesianChartModelProducer
import com.patrykandpatrick.vico.compose.cartesian.data.columnModel
import com.patrykandpatrick.vico.compose.cartesian.layer.rememberColumnCartesianLayer
import com.patrykandpatrick.vico.compose.cartesian.rememberCartesianChart
import com.patrykandpatrick.vico.compose.common.ProvideVicoTheme
import com.patrykandpatrick.vico.compose.m3.common.rememberM3VicoTheme
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.awaitCancellation
import kotlinx.coroutines.suspendCancellableCoroutine

@Composable
internal fun WebPage() {
    Element(
        id = "PLC-03",
        title = "WebView",
        note = "A bundled HTML page that the SDK records with rrweb, inside the page: a heading, a list, " +
            "two text fields, a part that opens and a frame from a second origin. The page has no script " +
            "of its own; the SDK's script loads rrweb from rrweb's CDN.",
    ) {
        val dark = MaterialTheme.colorScheme.background.luminance() < 0.5f
        // A new WebView when the theme flips, so the page is loaded again in the other colors.
        key(dark) {
            RecordedWebView(
                options = Recording.webViewOptions,
                factory = { context ->
                    WebView(context).apply {
                        // rrweb runs in the page, so the page needs JavaScript.
                        settings.javaScriptEnabled = true
                        setBackgroundColor(android.graphics.Color.TRANSPARENT)
                        webViewClient = BundledPages.client(context)
                    }
                },
                onCreated = { it.loadUrl(BundledPages.url("catalog_page.html", dark)) },
                modifier = Modifier
                    .fillMaxWidth()
                    .height(340.dp)
                    .outlined()
                    .testTag("PLC-03-web-view"),
            )
        }
    }
}

@Composable
internal fun MapWithPins() {
    Element(
        id = "PLC-04",
        title = "Google Maps",
        note = "The shop's three stores as pins on a map. The map is a View that draws its own tiles.",
    ) {
        if (BuildConfig.HAS_MAPS_KEY) {
            val stores = ShopAccount.stores
            val center = LatLng(stores.map { it.latitude }.average(), stores.map { it.longitude }.average())
            val camera = rememberCameraPositionState { position = CameraPosition.fromLatLngZoom(center, 12f) }
            GoogleMap(
                cameraPositionState = camera,
                modifier = Modifier
                    .fillMaxWidth()
                    .height(260.dp)
                    .clip(MaterialTheme.shapes.medium)
                    .testTag("PLC-04-map"),
            ) {
                stores.forEach { store ->
                    Marker(
                        state = rememberUpdatedMarkerState(position = LatLng(store.latitude, store.longitude)),
                        title = store.name,
                        snippet = store.street,
                    )
                }
            }
        } else {
            NoMapKey()
        }
    }
}

/** What stands in for the map when the build has no key (decision 17). */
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
            painter = painterResource(R.drawable.ic_map),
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
        title = "Media3 player",
        note = "The shop's bundled clip: eight seconds, silent, looping. PlayerSurface draws it on a " +
            "TextureView, inside the window, or on a SurfaceView, in a layer of its own behind it.",
    ) {
        val context = LocalContext.current
        var surface by rememberSaveable { mutableIntStateOf(0) }
        val player = remember {
            ExoPlayer.Builder(context).build().apply {
                setMediaItem(MediaItem.fromUri(Uri.parse("android.resource://${context.packageName}/${R.raw.product_clip}")))
                repeatMode = Player.REPEAT_MODE_ONE
                volume = 0f
                prepare()
            }
        }
        var playing by remember { mutableStateOf(false) }
        DisposableEffect(player) {
            val listener = object : Player.Listener {
                override fun onIsPlayingChanged(isPlaying: Boolean) {
                    playing = isPlaying
                }
            }
            player.addListener(listener)
            onDispose {
                player.removeListener(listener)
                player.release()
            }
        }
        LifecycleEventEffect(Lifecycle.Event.ON_PAUSE) { player.pause() }

        ChoiceChips(options = Surfaces, selected = surface, onSelect = { surface = it }, tag = "PLC-05-surface")
        Box(
            modifier = Modifier
                .padding(top = 8.dp)
                .fillMaxWidth()
                .aspectRatio(16f / 9f)
                .clip(MaterialTheme.shapes.medium)
                .background(Color.Black)
                .testTag("PLC-05-video"),
        ) {
            key(surface) {
                PlayerSurface(
                    player = player,
                    surfaceType = if (surface == 0) SURFACE_TYPE_TEXTURE_VIEW else SURFACE_TYPE_SURFACE_VIEW,
                    modifier = Modifier.fillMaxSize(),
                )
            }
        }
        Row(
            modifier = Modifier.padding(top = 8.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            FilledTonalButton(
                onClick = { if (playing) player.pause() else player.play() },
                modifier = Modifier.testTag("PLC-05-play"),
            ) {
                Text(text = if (playing) "Pause" else "Play")
            }
            Text(
                text = if (playing) "Playing" else "Paused",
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
        title = "CameraX viewfinder",
        note = "The camera's live picture, drawn by CameraXViewfinder on a surface of its own. It starts " +
            "only when asked and stops when the page goes. No picture is taken or kept.",
    ) {
        val context = LocalContext.current
        var on by remember { mutableStateOf(false) }
        var problem by remember { mutableStateOf<String?>(null) }
        val permission = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
            if (granted) on = true else problem = "The app may not use the camera. It can be allowed in the system settings."
        }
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
                on -> CameraPreview(onError = { problem = it; on = false }, modifier = Modifier.fillMaxSize())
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
                    ContextCompat.checkSelfPermission(context, Manifest.permission.CAMERA) ==
                        PackageManager.PERMISSION_GRANTED -> on = true
                    else -> permission.launch(Manifest.permission.CAMERA)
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

/** The CameraX preview, bound to the screen's lifecycle and released when it leaves. */
@Composable
private fun CameraPreview(onError: (String) -> Unit, modifier: Modifier = Modifier) {
    val context = LocalContext.current
    val lifecycleOwner = LocalLifecycleOwner.current
    var surfaceRequest by remember { mutableStateOf<SurfaceRequest?>(null) }

    LaunchedEffect(lifecycleOwner) {
        val preview = Preview.Builder().build().apply {
            setSurfaceProvider { request -> surfaceRequest = request }
        }
        val provider = awaitCameraProvider(context)
        val selector = try {
            when {
                provider.hasCamera(CameraSelector.DEFAULT_BACK_CAMERA) -> CameraSelector.DEFAULT_BACK_CAMERA
                provider.hasCamera(CameraSelector.DEFAULT_FRONT_CAMERA) -> CameraSelector.DEFAULT_FRONT_CAMERA
                else -> null
            }
        } catch (_: CameraInfoUnavailableException) {
            null
        }
        if (selector == null) {
            onError("This device has no camera the app can use.")
            return@LaunchedEffect
        }
        try {
            provider.bindToLifecycle(lifecycleOwner, selector, preview)
            awaitCancellation()
        } catch (e: CancellationException) {
            // Leaving the composition is not a camera error. CancellationException is an
            // IllegalStateException, so it must be let through before the catch below.
            throw e
        } catch (e: IllegalStateException) {
            onError("The camera could not start: ${e.message}")
        } catch (e: IllegalArgumentException) {
            onError("The camera could not start: ${e.message}")
        } finally {
            provider.unbind(preview)
        }
    }

    surfaceRequest?.let { request ->
        CameraXViewfinder(surfaceRequest = request, modifier = modifier.testTag("PLC-06-viewfinder"))
    }
}

private suspend fun awaitCameraProvider(context: Context): ProcessCameraProvider =
    suspendCancellableCoroutine { continuation ->
        val future = ProcessCameraProvider.getInstance(context)
        future.addListener(
            { continuation.resumeWith(runCatching { future.get() }) },
            ContextCompat.getMainExecutor(context),
        )
    }

@Composable
internal fun Lottie() {
    Element(
        id = "PLC-07",
        title = "Lottie",
        note = "The shop's order confirmation, drawn by Lottie onto a Canvas from a JSON file. It plays " +
            "once when asked, or loops until the switch is turned off.",
    ) {
        val composition by rememberLottieComposition(LottieCompositionSpec.RawRes(R.raw.order_confirmed))
        val animatable = rememberLottieAnimatable()
        var loop by rememberSaveable { mutableStateOf(false) }
        var plays by rememberSaveable { mutableIntStateOf(0) }
        LaunchedEffect(composition, plays, loop) {
            val ready = composition ?: return@LaunchedEffect
            if (plays == 0 && !loop) {
                // Before the first play the animation rests on its last frame.
                animatable.snapTo(ready, progress = 1f)
            } else {
                animatable.animate(ready, iterations = if (loop) LottieConstants.IterateForever else 1)
            }
        }
        val accent = MaterialTheme.colorScheme.primary.toArgb()
        val onAccent = MaterialTheme.colorScheme.onPrimary.toArgb()
        val colors = rememberLottieDynamicProperties(
            rememberLottieDynamicProperty(property = LottieProperty.COLOR, value = accent, "circle", "**"),
            rememberLottieDynamicProperty(property = LottieProperty.STROKE_COLOR, value = accent, "ring", "**"),
            rememberLottieDynamicProperty(property = LottieProperty.STROKE_COLOR, value = onAccent, "check", "**"),
        )
        Row(verticalAlignment = Alignment.CenterVertically) {
            LottieAnimation(
                composition = composition,
                progress = { animatable.progress },
                dynamicProperties = colors,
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
        title = "Charts drawn by a library",
        note = "The same six numbers in two libraries. Vico draws on a Compose Canvas, but it paints the " +
            "bars into a bitmap first, and a bitmap is never recorded. MPAndroidChart is a View, so it " +
            "stays a placeholder.",
    ) {
        var round by rememberSaveable { mutableIntStateOf(0) }
        val values = remember(round) { List(6) { index -> (index * 37 + round * 53) % 90 + 10 } }
        Caption(text = "Vico, a Compose library")
        VicoChart(values = values)
        Caption(text = "MPAndroidChart, a View")
        MpAndroidChart(values = values)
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

@Composable
private fun MpAndroidChart(values: List<Int>) {
    val bars = MaterialTheme.colorScheme.tertiary.toArgb()
    val text = MaterialTheme.colorScheme.onSurfaceVariant.toArgb()
    AndroidView(
        factory = { context ->
            BarChart(context).apply {
                description.isEnabled = false
                legend.isEnabled = false
                axisRight.isEnabled = false
                xAxis.position = XAxis.XAxisPosition.BOTTOM
                xAxis.granularity = 1f
                xAxis.isDrawGridLinesEnabled = false
                // Bars start from zero, as Vico's do, so the two charts can be compared.
                axisLeft.axisMinimum = 0f
                // Dragging and zooming would fight the page's own scrolling.
                isDragEnabled = false
                isScaleEnabled = false
            }
        },
        update = { chart ->
            val entries = values.mapIndexed { index, value -> BarEntry<Nothing>(index.toFloat(), value.toFloat(), data = null) }
            chart.data = BarData(
                BarDataSet(entries, "Numbers").apply {
                    color = bars
                    valueTextColor = text
                },
            )
            chart.xAxis.textColor = text
            chart.axisLeft.textColor = text
            chart.notifyDataSetChanged()
            chart.invalidate()
        },
        modifier = Modifier
            .fillMaxWidth()
            .height(200.dp)
            .testTag("PLC-08-mpandroidchart"),
    )
}
