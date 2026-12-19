package io.rrmobile.demo.views.shop.search

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Bundle
import android.provider.Settings
import android.view.View
import androidx.activity.result.contract.ActivityResultContracts
import androidx.camera.core.CameraInfoUnavailableException
import androidx.camera.core.CameraSelector
import androidx.camera.core.Preview
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.core.content.ContextCompat
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.isVisible
import androidx.core.view.updatePadding
import androidx.fragment.app.activityViewModels
import androidx.lifecycle.lifecycleScope
import androidx.lifecycle.withResumed
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsShopPhotoSearchBinding
import io.rrmobile.demo.views.shop.ShopFragment
import java.util.concurrent.ExecutionException
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/**
 * Search by photo (part of SHP-06): a live CameraX preview (PLC-06), which a recorder shows as
 * a placeholder and never as pixels. The app asks for the camera permission first. Pressing the
 * shutter takes no picture: after a short wait the screen returns a fixed search.
 */
class PhotoSearchFragment : ShopFragment(R.layout.views_shop_photo_search) {

    override val screenName: String get() = "photo-search"

    private enum class CameraAccess { Unknown, Granted, Denied }

    private val history: SearchHistory by activityViewModels()

    private var binding: ViewsShopPhotoSearchBinding? = null
    private var access = CameraAccess.Unknown
    private var cameraError: String? = null
    private var searching = false

    /** The camera and the preview it feeds, while the preview runs. */
    private var cameraProvider: ProcessCameraProvider? = null
    private var preview: Preview? = null
    private var cameraStarting = false

    private val askForCamera = registerForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        access = if (granted) CameraAccess.Granted else CameraAccess.Denied
        show()
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        cameraError = savedInstanceState?.getString(STATE_CAMERA_ERROR)
        searching = savedInstanceState?.getBoolean(STATE_SEARCHING) ?: false
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putString(STATE_CAMERA_ERROR, cameraError)
        outState.putBoolean(STATE_SEARCHING, searching)
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = ViewsShopPhotoSearchBinding.bind(view)
        this.binding = binding
        // The preview fills the window; what lies on it keeps clear of the system bars.
        ViewCompat.setOnApplyWindowInsetsListener(binding.root) { _, insets ->
            val bars = insets.getInsets(WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.displayCutout())
            binding.shp06PhotoControls.updatePadding(left = bars.left, top = bars.top, right = bars.right, bottom = bars.bottom)
            insets
        }
        ViewCompat.requestApplyInsets(binding.root)

        binding.shp06PhotoClose.setOnClickListener { navigator.back() }
        binding.shp06CameraAllow.setOnClickListener { askForCamera.launch(Manifest.permission.CAMERA) }
        binding.shp06CameraSettings.setOnClickListener {
            val context = requireContext()
            startActivity(
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", context.packageName, null)),
            )
        }
        binding.shp06Shutter.setOnClickListener {
            searching = true
            show()
            search()
        }
        // A search that was running when the screen was made again starts over.
        if (searching) search()
    }

    override fun onStart() {
        super.onStart()
        // The permission may have been given in the system's settings while the app was behind them.
        if (mayUseCamera()) access = CameraAccess.Granted
        show()
    }

    override fun onDestroyView() {
        stopCamera()
        binding = null
        super.onDestroyView()
    }

    private fun mayUseCamera(): Boolean =
        ContextCompat.checkSelfPermission(requireContext(), Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED

    /** Shows the request for the camera, the notice that there is no camera, or the viewfinder. */
    private fun show() {
        val binding = binding ?: return
        val granted = access == CameraAccess.Granted
        val denied = access == CameraAccess.Denied
        val viewfinder = granted && cameraError == null

        binding.shp06CameraPermission.isVisible = !granted
        binding.shp06CameraTitle.text = if (denied) "Camera access is off" else "Search with your camera"
        binding.shp06CameraBody.text = if (denied) {
            "Turn on camera access for this app in Settings to search by photo."
        } else {
            "Point your camera at something you like and the shop finds similar items. No picture is taken or saved."
        }
        binding.shp06CameraAllow.text = if (denied) "Ask again" else "Allow camera"
        binding.shp06CameraSettings.isVisible = denied

        binding.shp06CameraMessage.isVisible = granted && cameraError != null
        binding.shp06CameraMessageBody.text = cameraError.orEmpty()

        binding.shp06Viewfinder.isVisible = viewfinder
        binding.shp06PhotoFrame.isVisible = viewfinder
        binding.shp06PhotoHint.isVisible = viewfinder
        binding.shp06Shutter.isVisible = viewfinder
        binding.shp06Shutter.isEnabled = !searching
        if (viewfinder) startCamera(binding)

        val overlay = binding.shp06PhotoSearching
        if (searching && !overlay.isVisible) {
            overlay.alpha = 0f
            overlay.isVisible = true
            overlay.animate().alpha(1f)
        } else if (!searching) {
            overlay.isVisible = false
        }
    }

    /** Starts the CameraX preview, bound to the screen's view: it stops when the screen goes. */
    private fun startCamera(binding: ViewsShopPhotoSearchBinding) {
        if (preview != null || cameraStarting) return
        cameraStarting = true
        val context = requireContext()
        val future = ProcessCameraProvider.getInstance(context)
        future.addListener(
            {
                cameraStarting = false
                // The screen may have gone while the camera was being found.
                if (this.binding !== binding) return@addListener
                val provider = try {
                    future.get()
                } catch (e: ExecutionException) {
                    cameraFailed("The camera could not start: ${e.cause?.message}")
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
                    cameraFailed("This device has no camera the app can use.")
                    return@addListener
                }
                val preview = Preview.Builder().build()
                preview.surfaceProvider = binding.shp06Viewfinder.surfaceProvider
                try {
                    provider.bindToLifecycle(viewLifecycleOwner, selector, preview)
                    cameraProvider = provider
                    this.preview = preview
                } catch (e: IllegalStateException) {
                    cameraFailed("The camera could not start: ${e.message}")
                } catch (e: IllegalArgumentException) {
                    cameraFailed("The camera could not start: ${e.message}")
                }
            },
            ContextCompat.getMainExecutor(context),
        )
    }

    private fun stopCamera() {
        preview?.let { cameraProvider?.unbind(it) }
        preview = null
        cameraProvider = null
    }

    private fun cameraFailed(message: String) {
        cameraError = message
        show()
    }

    /** The pretend search: a short wait, then back to the search screen with what was "found". */
    private fun search() {
        viewLifecycleOwner.lifecycleScope.launch {
            delay(SEARCH_TIME)
            // Going back changes the screen, which has to wait while the app is in the background.
            viewLifecycleOwner.withResumed {
                history.record(store, PHOTO_QUERY)
                store.photoSearchQuery = PHOTO_QUERY
                navigator.back()
            }
        }
    }

    private companion object {
        /** What a photo search "finds". The search is pretend: no picture is taken, sent or saved. */
        const val PHOTO_QUERY = "dress"
        const val SEARCH_TIME = 1500L
        const val STATE_CAMERA_ERROR = "cameraError"
        const val STATE_SEARCHING = "searching"
    }
}
