package com.example.rrmobile.compose.shop.search

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.Settings
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.camera.compose.CameraXViewfinder
import androidx.camera.core.CameraInfoUnavailableException
import androidx.camera.core.CameraSelector
import androidx.camera.core.Preview
import androidx.camera.core.SurfaceRequest
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Button
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.FilledIconButton
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.IconButtonDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.core.content.ContextCompat
import androidx.lifecycle.compose.LocalLifecycleOwner
import com.example.rrmobile.compose.R
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.awaitCancellation
import kotlinx.coroutines.delay
import kotlinx.coroutines.suspendCancellableCoroutine

/** What a photo search "finds". The search is pretend: no picture is taken, sent or saved. */
private const val PHOTO_QUERY = "dress"

private enum class CameraAccess { Unknown, Granted, Denied }

/**
 * Search by photo (part of SHP-06): a live CameraX viewfinder (PLC-06), which a recorder must show
 * as a placeholder and never as pixels. The app asks for the camera permission first. Pressing the
 * shutter takes no picture: after a short wait the screen returns a fixed search.
 */
@Composable
fun PhotoSearchScreen(onBack: () -> Unit, onResults: (String) -> Unit) {
    val context = LocalContext.current
    var access by remember {
        mutableStateOf(
            if (ContextCompat.checkSelfPermission(context, Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED) {
                CameraAccess.Granted
            } else {
                CameraAccess.Unknown
            },
        )
    }
    val askForCamera = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        access = if (granted) CameraAccess.Granted else CameraAccess.Denied
    }
    var cameraError by rememberSaveable { mutableStateOf<String?>(null) }
    var searching by rememberSaveable { mutableStateOf(false) }

    LaunchedEffect(searching) {
        if (searching) {
            delay(1500)
            onResults(PHOTO_QUERY)
        }
    }

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(Color.Black)
            .testTag("SHP-06-photo-screen"),
    ) {
        when {
            access != CameraAccess.Granted -> CameraPermission(
                denied = access == CameraAccess.Denied,
                onAllow = { askForCamera.launch(Manifest.permission.CAMERA) },
                onOpenSettings = {
                    context.startActivity(
                        Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", context.packageName, null)),
                    )
                },
            )
            cameraError != null -> Message(title = "No camera", body = cameraError.orEmpty())
            else -> {
                CameraPreview(onError = { cameraError = it }, modifier = Modifier.fillMaxSize())
                ViewfinderFrame(modifier = Modifier.align(Alignment.Center))
                Text(
                    text = "Point at a dress, a bag or a pair of glasses",
                    style = MaterialTheme.typography.titleMedium,
                    color = Color.White,
                    textAlign = TextAlign.Center,
                    modifier = Modifier
                        .align(Alignment.TopCenter)
                        .statusBarsPadding()
                        .padding(top = 72.dp, start = 32.dp, end = 32.dp),
                )
                FilledIconButton(
                    onClick = { searching = true },
                    enabled = !searching,
                    colors = IconButtonDefaults.filledIconButtonColors(containerColor = Color.White, contentColor = Color.Black),
                    modifier = Modifier
                        .align(Alignment.BottomCenter)
                        .navigationBarsPadding()
                        .padding(bottom = 40.dp)
                        .size(76.dp)
                        .border(4.dp, Color.White.copy(alpha = 0.5f), CircleShape)
                        .testTag("SHP-06-shutter"),
                ) {
                    Icon(painter = painterResource(R.drawable.ic_search), contentDescription = "Find similar items", modifier = Modifier.size(32.dp))
                }
            }
        }

        IconButton(
            onClick = onBack,
            colors = IconButtonDefaults.iconButtonColors(contentColor = Color.White),
            modifier = Modifier
                .statusBarsPadding()
                .padding(8.dp)
                .testTag("SHP-06-photo-close"),
        ) {
            Icon(painter = painterResource(R.drawable.ic_close), contentDescription = "Close the camera")
        }

        AnimatedVisibility(visible = searching, enter = fadeIn(), exit = fadeOut(), modifier = Modifier.fillMaxSize()) {
            Box(contentAlignment = Alignment.Center, modifier = Modifier.background(Color.Black.copy(alpha = 0.6f))) {
                Surface(shape = MaterialTheme.shapes.large) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.padding(24.dp)) {
                        CircularProgressIndicator()
                        Spacer(Modifier.height(16.dp))
                        Text(text = "Looking for similar items…", style = MaterialTheme.typography.bodyLarge)
                    }
                }
            }
        }
    }
}

/** The CameraX preview, bound to the screen's lifecycle and released when the screen goes. */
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
        CameraXViewfinder(surfaceRequest = request, modifier = modifier.testTag("SHP-06-viewfinder"))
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

/** A rounded square that shows where to put the item. */
@Composable
private fun ViewfinderFrame(modifier: Modifier = Modifier) {
    Box(
        modifier = modifier
            .size(260.dp)
            .border(3.dp, Color.White.copy(alpha = 0.85f), RoundedCornerShape(28.dp)),
    )
}

@Composable
private fun CameraPermission(denied: Boolean, onAllow: () -> Unit, onOpenSettings: () -> Unit) {
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center,
        modifier = Modifier
            .fillMaxSize()
            .padding(32.dp)
            .testTag("SHP-06-camera-permission"),
    ) {
        Icon(
            painter = painterResource(R.drawable.ic_photo_camera),
            contentDescription = null,
            tint = Color.White,
            modifier = Modifier.size(56.dp),
        )
        Spacer(Modifier.height(16.dp))
        Text(
            text = if (denied) "Camera access is off" else "Search with your camera",
            style = MaterialTheme.typography.headlineSmall,
            color = Color.White,
            textAlign = TextAlign.Center,
        )
        Spacer(Modifier.height(8.dp))
        Text(
            text = if (denied) {
                "Turn on camera access for this app in Settings to search by photo."
            } else {
                "Point your camera at something you like and the shop finds similar items. No picture is taken or saved."
            },
            style = MaterialTheme.typography.bodyLarge,
            color = Color.White.copy(alpha = 0.8f),
            textAlign = TextAlign.Center,
        )
        Spacer(Modifier.height(24.dp))
        Button(onClick = onAllow, modifier = Modifier.fillMaxWidth().testTag("SHP-06-camera-allow")) {
            Text(text = if (denied) "Ask again" else "Allow camera")
        }
        if (denied) {
            Spacer(Modifier.height(8.dp))
            OutlinedButton(onClick = onOpenSettings, modifier = Modifier.fillMaxWidth()) {
                Text(text = "Open Settings", color = Color.White)
            }
        }
    }
}

@Composable
private fun Message(title: String, body: String) {
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center,
        modifier = Modifier
            .fillMaxSize()
            .padding(32.dp),
    ) {
        Text(text = title, style = MaterialTheme.typography.headlineSmall, color = Color.White)
        Spacer(Modifier.height(8.dp))
        Text(text = body, style = MaterialTheme.typography.bodyLarge, color = Color.White.copy(alpha = 0.8f), textAlign = TextAlign.Center)
    }
}
