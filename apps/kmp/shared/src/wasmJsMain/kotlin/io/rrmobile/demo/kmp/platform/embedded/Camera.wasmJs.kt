package io.rrmobile.demo.kmp.platform.embedded

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier

// A browser tab of this app shows no camera preview. Callers ask [cameraOnTarget] first and show a notice.

@Composable
actual fun rememberCameraPermission(): CameraPermission = NoCamera

private object NoCamera : CameraPermission {
    override val access = CameraAccess.Denied

    override fun request(onResult: (granted: Boolean) -> Unit) = onResult(false)

    override fun openSettings() {
    }
}

@Composable
actual fun PlatformCameraPreview(onError: (String) -> Unit, modifier: Modifier) {
}
