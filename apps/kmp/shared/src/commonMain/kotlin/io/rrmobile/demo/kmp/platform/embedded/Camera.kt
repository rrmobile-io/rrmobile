package io.rrmobile.demo.kmp.platform.embedded

import androidx.compose.runtime.Composable
import androidx.compose.runtime.Stable
import androidx.compose.ui.Modifier
import io.rrmobile.demo.kmp.catalog.components.TargetNotice
import io.rrmobile.demo.kmp.platform.Target
import io.rrmobile.demo.kmp.platform.currentTarget

enum class CameraAccess { Unknown, Granted, Denied }

/** The user's answer to "may this app use the camera", and the ways to ask. */
@Stable
interface CameraPermission {
    val access: CameraAccess

    /** Asks the user. [onResult] gets the answer; the system may give it without asking again. */
    fun request(onResult: (granted: Boolean) -> Unit = {})

    /** Opens the app's page in the system settings, where a refused permission can be given. */
    fun openSettings()
}

/** True where the app shows a camera preview: on the two phone targets. */
val cameraOnTarget: Boolean = currentTarget == Target.Android || currentTarget == Target.Ios

/** What the target calls its preview, for a row's title. */
val cameraPreviewName: String = when (currentTarget) {
    Target.Android -> "CameraX viewfinder"
    Target.Ios -> "AVCaptureVideoPreviewLayer"
    else -> "A camera preview"
}

@Composable
expect fun rememberCameraPermission(): CameraPermission

/**
 * The camera's live picture: CameraX on Android, an AVCaptureVideoPreviewLayer on iOS. It runs
 * while it is in the composition. No picture is taken or kept. [onError] says why there is no
 * picture, for example on a simulator, which has no camera.
 */
@Composable
expect fun PlatformCameraPreview(onError: (String) -> Unit, modifier: Modifier = Modifier)

/** Stands where the camera's picture would be on a target that shows none. */
@Composable
fun CameraNotice(modifier: Modifier = Modifier) {
    TargetNotice(what = "The camera preview", why = "is shown on Android and iOS only", modifier = modifier)
}
