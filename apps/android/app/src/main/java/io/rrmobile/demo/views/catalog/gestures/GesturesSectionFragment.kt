package io.rrmobile.demo.views.catalog.gestures

import android.gesture.GestureOverlayView
import android.os.Bundle
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import androidx.activity.OnBackPressedCallback
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.doOnLayout
import androidx.core.view.isVisible
import androidx.customview.widget.ViewDragHelper
import androidx.fragment.app.viewModels
import androidx.lifecycle.ViewModel
import androidx.recyclerview.widget.GridLayoutManager
import androidx.recyclerview.widget.ItemTouchHelper
import androidx.recyclerview.widget.LinearLayoutManager
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatGesBinding
import io.rrmobile.demo.views.catalog.components.SectionFragment

/** What the section keeps while the activity is made again or another screen is in front. */
class GesturesState : ViewModel() {
    /** GES-01: taps on each of the five blocks, and where the last one landed. */
    val taps = IntArray(5)
    var lastTap = "No tap yet"

    /** GES-02. */
    var lastGesture = "nothing yet"
    var gestures = 0

    /** GES-08: the fruits in the basket, in the order they were dropped. */
    val basket = ArrayList<String>()

    /** GES-11: back gestures and presses caught. */
    var backCaught = 0

    /** GES-V02: the order of the list and of the grid. */
    val listOrder = mutableListOf("Row 1", "Row 2", "Row 3", "Row 4", "Row 5")
    val gridOrder = mutableListOf("A", "B", "C", "D", "E", "F")

    /** GES-V03 and GES-V04. */
    var who = "Nothing touched yet"
    var strokes = 0
}

/**
 * Catalog section GES of the Views catalog: gestures and input. Rows GES-01 to GES-11 show what
 * the same rows of the Compose catalog show, with the listeners, detectors and helpers of the
 * View system; rows GES-V01 to GES-V04 show a fling, ItemTouchHelper, who gets a touch, and
 * GestureOverlayView.
 *
 * Every row says what it caught in a line under it, so a replay can be compared with what the
 * finger did. The frames that take drags keep every touch that starts in them, so the page does
 * not scroll away under the finger, and keep their area out of the system's back gesture, except
 * in GES-11, which is about that gesture.
 *
 * The views that move keep their place themselves when the activity is made again; the counts
 * and lists are kept in [GesturesState].
 */
class GesturesSectionFragment : SectionFragment(title = "Gestures and input", route = "gestures", content = R.layout.views_cat_ges) {

    private val state: GesturesState by viewModels()
    private var binding: ViewsCatGesBinding? = null
    private var touches: TouchRows? = null

    /** GES-11: keeps Back on this page while its switch is on. */
    private val catchBack = object : OnBackPressedCallback(false) {
        override fun handleOnBackPressed() {
            state.backCaught++
            showBackCaught()
        }
    }

    override fun onSectionCreated(content: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatGesBinding.bind(content)
        this.binding = binding
        // GES-11 reaches past the page's side margins, into the column's padding.
        (content.parent as? ViewGroup)?.clipToPadding = false

        touches = TouchRows(binding, state)
        bindTracks(binding)
        bindTransforms(binding)
        bindReorder(binding)
        bindEdges(binding)

        binding.gesV01.gesV01Frame.onChange = { frame ->
            binding.gesV01.gesV01Speed.text = when {
                frame.trackerSpeed.isNaN() -> "Flick the ball"
                else -> {
                    val tracker = "VelocityTracker read ${frame.inDp(frame.trackerSpeed)} dp/s"
                    val detector = if (frame.detectorSpeed.isNaN()) "" else ", onFling ${frame.inDp(frame.detectorSpeed)} dp/s"
                    tracker + detector + if (frame.rolling) ". Rolling" else ". At rest"
                }
            }
        }

        val who = binding.gesV03.gesV03Who
        val report = { text: String ->
            state.who = text.replaceFirstChar(Char::uppercase)
            who.text = state.who
        }
        who.text = state.who
        binding.gesV03.gesV03Keeps.keepDrag = true
        binding.gesV03.gesV03Loses.onReport = { report("The first card $it") }
        binding.gesV03.gesV03Keeps.onReport = { report("The second card $it") }
        binding.gesV03.gesV03Parent.onReport = report
        binding.gesV03.gesV03Child.setOnClickListener { report("The button got a tap: the frame let it have the touch") }

        val strokes = binding.gesV04.gesV04Strokes
        strokes.text = "Strokes drawn: ${state.strokes}"
        binding.gesV04.gesV04Overlay.addOnGestureListener(
            object : GestureOverlayView.OnGestureListener {
                override fun onGestureStarted(overlay: GestureOverlayView, event: MotionEvent) = Unit
                override fun onGesture(overlay: GestureOverlayView, event: MotionEvent) = Unit
                override fun onGestureCancelled(overlay: GestureOverlayView, event: MotionEvent) = Unit
                override fun onGestureEnded(overlay: GestureOverlayView, event: MotionEvent) {
                    state.strokes++
                    strokes.text = "Strokes drawn: ${state.strokes}"
                }
            },
        )
    }

    override fun onViewStateRestored(savedInstanceState: Bundle?) {
        super.onViewStateRestored(savedInstanceState)
        // The switch has its state back now.
        val binding = binding ?: return
        catchBack.isEnabled = binding.ges11.ges11Catch.isChecked
    }

    override fun onDestroyView() {
        touches?.destroy()
        touches = null
        binding = null
        super.onDestroyView()
    }

    /** GES-04 and GES-05: the knob, the block, the card and the knob with resting places. */
    private fun bindTracks(binding: ViewsCatGesBinding) {
        val row = binding.ges04
        row.ges04Track.onChange = { track ->
            row.ges04KnobState.text = "Knob ${track.inDp(track.offset)} dp from the start"
        }
        row.ges04Frame.onChange = { frame ->
            row.ges04BlockState.text = "Block moved ${frame.dpText(frame.moveX, frame.moveY)} from the middle"
        }
        row.ges04Helper.onChange = { frame ->
            val helper = when (frame.state) {
                ViewDragHelper.STATE_DRAGGING -> "dragging"
                ViewDragHelper.STATE_SETTLING -> "settling"
                else -> "idle"
            }
            row.ges04TileState.text = "Card moved ${frame.dpText(frame.moveX, frame.moveY)} from the middle; the helper is $helper"
        }
        val stops = listOf("start", "middle", "end")
        binding.ges05.ges05Track.onChange = { track ->
            binding.ges05.ges05State.text =
                "Resting at the ${stops[track.settled]}; heading for the ${stops[track.heading]}"
        }
    }

    /** GES-03 and GES-06: the frames that read the pointer, and the card with its buttons. */
    private fun bindTransforms(binding: ViewsCatGesBinding) {
        val raw = binding.ges03
        raw.ges03Taps.onReport = { raw.ges03TapsLast.text = it }
        raw.ges03Draw.onChange = { frame ->
            raw.ges03Clear.isVisible = frame.lineCount > 0
            raw.ges03Lines.text = if (frame.lineCount == 0) {
                "Lines drawn: 0"
            } else {
                "Lines drawn: ${frame.lineCount}. The last one went through ${frame.lastPoints} points, " +
                    "${frame.lastBetween} of them between two events"
            }
        }
        raw.ges03Clear.setOnClickListener { raw.ges03Draw.clear() }
        raw.ges03Transform.onChange = { raw.ges03TransformState.text = it.description }
        raw.ges03Reset.setOnClickListener { raw.ges03Transform.reset() }

        val row = binding.ges06
        row.ges06Frame.onChange = { row.ges06State.text = it.description }
        row.ges06Zoom.setOnClickListener { row.ges06Frame.animateZoomBy(1.5f) }
        row.ges06Turn.setOnClickListener { row.ges06Frame.animateTurnBy(45f) }
        row.ges06Reset.setOnClickListener { row.ges06Frame.reset() }

        binding.ges07.ges07Canvas.onChange = { frame ->
            binding.ges07.ges07Count.text = "Fingers down: ${frame.down}. Most at once: ${frame.most}"
        }
    }

    /** GES-V02: a list and a grid whose order is kept in [state]. */
    private fun bindReorder(binding: ViewsCatGesBinding) {
        val row = binding.gesV02
        val showOrder = {
            row.gesV02ListOrder.text = "List order: " + state.listOrder.joinToString(", ") { it.removePrefix("Row ") }
            row.gesV02GridOrder.text = "Grid order: " + state.gridOrder.joinToString(", ")
        }
        showOrder()

        var listHelper: ItemTouchHelper? = null
        val listAdapter = ReorderAdapter(state.listOrder, grid = false) { holder -> listHelper?.startDrag(holder) }
        row.gesV02List.layoutManager = LinearLayoutManager(requireContext())
        row.gesV02List.adapter = listAdapter
        listHelper = reorder(row.gesV02List, listAdapter, grid = false, onDropped = showOrder)

        val gridAdapter = ReorderAdapter(state.gridOrder, grid = true) { }
        row.gesV02Grid.layoutManager = GridLayoutManager(requireContext(), 3)
        row.gesV02Grid.adapter = gridAdapter
        reorder(row.gesV02Grid, gridAdapter, grid = true, onDropped = showOrder)
    }

    /** GES-11: the system's edge areas, the two tracks and the switch that catches Back. */
    private fun bindEdges(binding: ViewsCatGesBinding) {
        val row = binding.ges11
        row.ges11Plain.physical = true
        row.ges11Plain.excludeSystemGestures = false
        row.ges11Plain.showEdgeAreas = true
        row.ges11Excluded.physical = true
        row.ges11Excluded.showEdgeAreas = true
        row.ges11Plain.onChange = { row.ges11PlainDrags.text = "Drags that reached the knob: ${it.drags}" }
        row.ges11Excluded.onChange = { row.ges11ExcludedDrags.text = "Drags that reached the knob: ${it.drags}" }

        row.root.doOnLayout { view ->
            val insets = ViewCompat.getRootWindowInsets(view)?.getInsets(WindowInsetsCompat.Type.systemGestures())
            row.ges11Areas.text = when {
                insets == null -> "Edge areas of the back gesture: not known yet"
                insets.left == 0 && insets.right == 0 -> "No edge areas: the phone uses navigation buttons"
                else -> "Edge areas of the back gesture: left ${view.inDp(insets.left.toFloat())} dp, " +
                    "right ${view.inDp(insets.right.toFloat())} dp"
            }
        }

        requireActivity().onBackPressedDispatcher.addCallback(viewLifecycleOwner, catchBack)
        row.ges11Catch.setOnCheckedChangeListener { _, on -> catchBack.isEnabled = on }
        showBackCaught()
    }

    private fun showBackCaught() {
        binding?.ges11?.ges11Caught?.text = "Back gestures and presses caught: ${state.backCaught}"
    }
}
