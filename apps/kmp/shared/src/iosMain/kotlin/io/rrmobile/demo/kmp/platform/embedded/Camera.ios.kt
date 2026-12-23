package io.rrmobile.demo.kmp.platform.embedded

import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.viewinterop.UIKitInteropProperties
import androidx.compose.ui.viewinterop.UIKitView
import kotlinx.cinterop.ExperimentalForeignApi
import kotlinx.cinterop.readValue
import platform.AVFoundation.AVAuthorizationStatusAuthorized
import platform.AVFoundation.AVAuthorizationStatusDenied
import platform.AVFoundation.AVAuthorizationStatusRestricted
import platform.AVFoundation.AVCaptureDevice
import platform.AVFoundation.AVCaptureDeviceInput
import platform.AVFoundation.AVCaptureSession
import platform.AVFoundation.AVCaptureVideoPreviewLayer
import platform.AVFoundation.AVLayerVideoGravityResizeAspectFill
import platform.AVFoundation.AVMediaTypeVideo
import platform.AVFoundation.authorizationStatusForMediaType
import platform.AVFoundation.requestAccessForMediaType
import platform.CoreGraphics.CGRectZero
import platform.Foundation.NSURL
import platform.QuartzCore.CATransaction
import platform.UIKit.UIApplication
import platform.UIKit.UIApplicationOpenSettingsURLString
import platform.UIKit.UIColor
import platform.UIKit.UIView
import platform.darwin.dispatch_async
import platform.darwin.dispatch_get_main_queue
import platform.darwin.dispatch_queue_create

@Composable
actual fun rememberCameraPermission(): CameraPermission = remember { IosCameraPermission() }

private class IosCameraPermission : CameraPermission {
    override var access by mutableStateOf(current())
        private set

    override fun request(onResult: (granted: Boolean) -> Unit) {
        // iOS asks once. After that it gives the same answer again without a dialog.
        AVCaptureDevice.requestAccessForMediaType(AVMediaTypeVideo) { granted ->
            // The answer comes on a queue of the system's own.
            dispatch_async(dispatch_get_main_queue()) {
                access = if (granted) CameraAccess.Granted else CameraAccess.Denied
                onResult(granted)
            }
        }
    }

    override fun openSettings() {
        val settings = NSURL.URLWithString(UIApplicationOpenSettingsURLString) ?: return
        UIApplication.sharedApplication.openURL(settings, options = emptyMap<Any?, Any>(), completionHandler = null)
    }

    private fun current(): CameraAccess = when (AVCaptureDevice.authorizationStatusForMediaType(AVMediaTypeVideo)) {
        AVAuthorizationStatusAuthorized -> CameraAccess.Granted
        AVAuthorizationStatusDenied, AVAuthorizationStatusRestricted -> CameraAccess.Denied
        else -> CameraAccess.Unknown
    }
}

/** The camera's picture on an AVCaptureVideoPreviewLayer. The session runs while this is shown. */
@OptIn(ExperimentalForeignApi::class)
@Composable
actual fun PlatformCameraPreview(onError: (String) -> Unit, modifier: Modifier) {
    val session = remember { AVCaptureSession() }
    var running by remember { mutableStateOf(false) }
    DisposableEffect(session) {
        // Starting and stopping wait for the camera, so they are kept off the main thread.
        val queue = dispatch_queue_create("io.rrmobile.demo.kmp.camera", null)
        // A simulator has no camera, so there is no device to find.
        val device = AVCaptureDevice.defaultDeviceWithMediaType(AVMediaTypeVideo)
        val input = device?.let { AVCaptureDeviceInput.deviceInputWithDevice(it, error = null) }
        when {
            device == null -> onError("This device has no camera the app can use.")
            input == null || !session.canAddInput(input) -> onError("The camera could not start.")
            else -> {
                session.addInput(input)
                running = true
                dispatch_async(queue) { session.startRunning() }
            }
        }
        onDispose {
            dispatch_async(queue) { session.stopRunning() }
        }
    }
    if (running) {
        UIKitView(
            factory = { CameraView(session) },
            modifier = modifier,
            // Nothing in the view answers a touch, so touches stay with Compose.
            properties = UIKitInteropProperties(interactionMode = null),
        )
    }
}

/** A view that keeps the preview layer as large as itself. */
@OptIn(ExperimentalForeignApi::class)
private class CameraView(session: AVCaptureSession) : UIView(frame = CGRectZero.readValue()) {
    private val previewLayer = AVCaptureVideoPreviewLayer(session = session).apply {
        videoGravity = AVLayerVideoGravityResizeAspectFill
    }

    init {
        backgroundColor = UIColor.blackColor
        layer.addSublayer(previewLayer)
    }

    override fun layoutSubviews() {
        super.layoutSubviews()
        // Without a transaction the layer would slide to its new size.
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        previewLayer.frame = bounds
        CATransaction.commit()
    }
}
