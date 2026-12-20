package io.rrmobile.demo.views.catalog.unstructured

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.Settings
import androidx.camera.core.CameraInfoUnavailableException
import androidx.camera.core.CameraSelector
import androidx.camera.core.Preview
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.view.PreviewView
import androidx.core.content.ContextCompat
import androidx.core.view.isVisible
import androidx.fragment.app.Fragment
import io.rrmobile.demo.databinding.ViewsCatPlc06Binding
import io.rrmobile.demo.views.catalog.components.choices
import java.util.concurrent.ExecutionException

/** What PLC-06 keeps while the activity is made again: part of [UnstructuredState]. */
class CameraChoice {
    /** The user asked for the camera, and it may run. */
    var on = false

    /** The last request for the camera was refused. */
    var refused = false

    /** Why the camera could not start, if it could not. */
    var error: String? = null

    /** 0 for PreviewView's performance mode, 1 for its compatible mode. */
    var mode = 0
}

/**
 * PLC-06: the camera's live picture in a CameraX PreviewView. The camera starts only from the
 * start button, which asks for the permission first if the app does not have it ([askForCamera],
 * registered by the fragment), and stops with the stop button or when the page's view goes.
 * The chips pick the PreviewView's implementation mode, which takes effect when the camera starts.
 * No picture is taken or kept.
 */
internal class CameraRow(
    private val fragment: Fragment,
    private val binding: ViewsCatPlc06Binding,
    private val choice: CameraChoice,
    private val askForCamera: () -> Unit,
) {
    private var provider: ProcessCameraProvider? = null
    private var preview: Preview? = null
    private var starting = false
    private var released = false

    init {
        binding.plc06Mode.choices(selected = choice.mode) { mode ->
            val changed = mode != choice.mode
            choice.mode = mode
            binding.plc06Preview.implementationMode =
                if (mode == 0) PreviewView.ImplementationMode.PERFORMANCE else PreviewView.ImplementationMode.COMPATIBLE
            // A new mode takes effect when the preview starts again.
            if (changed && preview != null) {
                stopCamera()
                show()
            }
        }
        binding.plc06Start.setOnClickListener {
            choice.error = null
            if (mayUseCamera()) {
                choice.refused = false
                choice.on = true
                show()
            } else {
                askForCamera()
            }
        }
        binding.plc06Stop.setOnClickListener {
            choice.on = false
            show()
        }
        binding.plc06Settings.setOnClickListener {
            val context = fragment.requireContext()
            fragment.startActivity(
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", context.packageName, null)),
            )
        }
        show()
    }

    /** The answer to the request for the camera. */
    fun permissionResult(granted: Boolean) {
        choice.refused = !granted
        choice.on = granted
        show()
    }

    /** The page is in front again: the permission may have been taken away in the meantime. */
    fun recheck() {
        if (choice.on && !mayUseCamera()) choice.on = false
        show()
    }

    fun release() {
        released = true
        stopCamera()
    }

    private fun mayUseCamera(): Boolean =
        ContextCompat.checkSelfPermission(fragment.requireContext(), Manifest.permission.CAMERA) ==
            PackageManager.PERMISSION_GRANTED

    private fun show() {
        val running = choice.on && choice.error == null
        binding.plc06Preview.isVisible = running
        binding.plc06Message.isVisible = !running
        binding.plc06Message.text = when {
            choice.error != null -> choice.error
            choice.refused -> "The app may not use the camera. It can be allowed in the system settings."
            else -> "The camera is off"
        }
        binding.plc06Settings.isVisible = choice.refused && !choice.on
        binding.plc06Start.isEnabled = !choice.on
        binding.plc06Stop.isEnabled = choice.on
        if (running) startCamera() else stopCamera()
    }

    /** Starts the preview, bound to the page's view: it stops when the view goes. */
    private fun startCamera() {
        if (preview != null || starting) return
        starting = true
        val context = fragment.requireContext()
        val future = ProcessCameraProvider.getInstance(context)
        future.addListener(
            {
                starting = false
                if (released || !choice.on) return@addListener
                val provider = try {
                    future.get()
                } catch (e: ExecutionException) {
                    failed("The camera could not start: ${e.cause?.message}")
                    return@addListener
                }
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
                    failed("This device has no camera the app can use.")
                    return@addListener
                }
                val preview = Preview.Builder().build()
                preview.surfaceProvider = binding.plc06Preview.surfaceProvider
                try {
                    provider.bindToLifecycle(fragment.viewLifecycleOwner, selector, preview)
                    this.provider = provider
                    this.preview = preview
                } catch (e: IllegalStateException) {
                    failed("The camera could not start: ${e.message}")
                } catch (e: IllegalArgumentException) {
                    failed("The camera could not start: ${e.message}")
                }
            },
            ContextCompat.getMainExecutor(context),
        )
    }

    private fun stopCamera() {
        preview?.let { provider?.unbind(it) }
        preview = null
        provider = null
    }

    private fun failed(message: String) {
        choice.error = message
        choice.on = false
        show()
    }
}
