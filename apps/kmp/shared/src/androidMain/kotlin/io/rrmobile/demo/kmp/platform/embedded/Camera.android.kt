package io.rrmobile.demo.kmp.platform.embedded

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
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.core.content.ContextCompat
import androidx.lifecycle.compose.LocalLifecycleOwner
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.awaitCancellation
import kotlinx.coroutines.suspendCancellableCoroutine

@Composable
actual fun rememberCameraPermission(): CameraPermission {
    val context = LocalContext.current
    val permission = remember(context) { AndroidCameraPermission(context) }
    val launcher = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        permission.answered(granted)
    }
    permission.ask = { launcher.launch(Manifest.permission.CAMERA) }
    return permission
}

private class AndroidCameraPermission(private val context: Context) : CameraPermission {
    override var access by mutableStateOf(
        if (ContextCompat.checkSelfPermission(context, Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED) {
            CameraAccess.Granted
        } else {
            CameraAccess.Unknown
        },
    )
        private set

    var ask: () -> Unit = {}
    private var waiting: ((Boolean) -> Unit)? = null

    override fun request(onResult: (granted: Boolean) -> Unit) {
        waiting = onResult
        ask()
    }

    fun answered(granted: Boolean) {
        access = if (granted) CameraAccess.Granted else CameraAccess.Denied
        waiting?.invoke(granted)
        waiting = null
    }

    override fun openSettings() {
        context.startActivity(
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", context.packageName, null)),
        )
    }
}

/** The CameraX preview, bound to the screen's lifecycle and released when it leaves. */
@Composable
actual fun PlatformCameraPreview(onError: (String) -> Unit, modifier: Modifier) {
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
        CameraXViewfinder(surfaceRequest = request, modifier = modifier)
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
