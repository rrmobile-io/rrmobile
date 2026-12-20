package io.rrmobile.demo.views.catalog.unstructured

import android.Manifest
import android.os.Bundle
import android.view.View
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.os.BundleCompat
import androidx.fragment.app.viewModels
import androidx.lifecycle.ViewModel
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatPlcBinding
import io.rrmobile.demo.views.catalog.components.SectionFragment

/** What the section keeps while the activity is made again or another screen is in front. */
class UnstructuredState : ViewModel() {
    val camera = CameraChoice()
    var lottiePlays = 0
    var chartRound = 0
    var chartSelected = "Nothing tapped yet"

    /** What the map saved when its view went last. */
    var map: Bundle? = null
}

/**
 * Catalog section PLC of the Views catalog: content with no structure. Rows PLC-01 to PLC-10 show
 * what the same rows of the Compose catalog show, turned around where the Compose rows show
 * Views inside Compose: here they show Compose inside Views (PLC-01, PLC-02, PLC-09). Rows
 * PLC-V01 to PLC-V03 show VideoView, GLSurfaceView and a signature pad.
 *
 * Everything here draws itself where a recorder of Views cannot see: Compose, web pages, a map,
 * video, the camera, two libraries, OpenGL and a view of the app's own. Nothing on the page moves,
 * plays or uses the camera until it is asked to, and all of it stops when the page goes.
 */
class UnstructuredSectionFragment : SectionFragment(title = "Content with no structure", route = "no-structure", content = R.layout.views_cat_plc) {

    private val state: UnstructuredState by viewModels()
    private var binding: ViewsCatPlcBinding? = null
    private var bundledPage: BundledPageRow? = null
    private var website: WebsiteRow? = null
    private var players: PlayersRow? = null
    private var camera: CameraRow? = null
    private var lottie: LottieRow? = null
    private var video: VideoViewRow? = null

    private val askForCamera = registerForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        state.camera.on = granted
        state.camera.refused = !granted
        camera?.permissionResult(granted)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        savedInstanceState?.let { saved ->
            if (state.map == null) state.map = BundleCompat.getParcelable(saved, KEY_MAP, Bundle::class.java)
        }
    }

    override fun onSectionCreated(content: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatPlcBinding.bind(content)
        this.binding = binding

        bindComposeRows(binding)
        bundledPage = BundledPageRow(binding.plc03)
        bindMap(binding.plc04, viewLifecycleOwner, state.map) { state.map = it }
        players = PlayersRow(binding.plc05)
        camera = CameraRow(this, binding.plc06, state.camera) { askForCamera.launch(Manifest.permission.CAMERA) }
        lottie = LottieRow(binding.plc07, state)
        ChartsRow(binding.plc08, state)
        website = WebsiteRow(binding.plc10) { navigator.open(WebsiteScreenFragment()) }
        video = VideoViewRow(binding.plcV01)

        binding.plcV02.plcV02Turn.setOnCheckedChangeListener { _, on -> binding.plcV02.plcV02Surface.turning = on }

        val pad = binding.plcV03.plcV03Pad
        pad.onStrokes = { count -> binding.plcV03.plcV03Strokes.text = "Strokes: $count" }
        binding.plcV03.plcV03Clear.setOnClickListener { pad.clear() }
    }

    override fun onViewStateRestored(savedInstanceState: Bundle?) {
        super.onViewStateRestored(savedInstanceState)
        // The switches have their state back now.
        val binding = binding ?: return
        lottie?.loop(binding.plc07.plc07Loop.isChecked)
        binding.plcV02.plcV02Surface.turning = binding.plcV02.plcV02Turn.isChecked
    }

    override fun onStart() {
        super.onStart()
        camera?.recheck()
    }

    override fun onResume() {
        super.onResume()
        binding?.plcV02?.plcV02Surface?.onResume()
        lottie?.resume()
    }

    override fun onPause() {
        players?.pause()
        video?.pause()
        lottie?.pause()
        binding?.plcV02?.plcV02Surface?.onPause()
        super.onPause()
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        state.map?.let { outState.putBundle(KEY_MAP, it) }
    }

    override fun onDestroyView() {
        bundledPage?.release()
        website?.release()
        players?.release()
        camera?.release()
        video?.release()
        bundledPage = null
        website = null
        players = null
        camera = null
        lottie = null
        video = null
        binding = null
        super.onDestroyView()
    }

    private companion object {
        const val KEY_MAP = "plc_04_map"
    }
}
