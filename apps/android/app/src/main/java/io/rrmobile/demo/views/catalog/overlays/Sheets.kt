package io.rrmobile.demo.views.catalog.overlays

import android.app.Dialog
import android.content.DialogInterface
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.appcompat.app.AppCompatDialogFragment
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.RecyclerView
import com.google.android.material.bottomsheet.BottomSheetBehavior
import com.google.android.material.bottomsheet.BottomSheetDialog
import com.google.android.material.bottomsheet.BottomSheetDialogFragment
import com.google.android.material.sidesheet.SideSheetBehavior
import com.google.android.material.sidesheet.SideSheetCallback
import com.google.android.material.sidesheet.SideSheetDialog
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatOvl06DirectBinding
import io.rrmobile.demo.databinding.ViewsCatOvl06SheetBinding
import io.rrmobile.demo.databinding.ViewsCatOvl06SlotBinding
import io.rrmobile.demo.databinding.ViewsCatOvlV03SheetBinding
import java.util.Locale
import com.google.android.material.R as MaterialR

/*
 * OVL-06, OVL-07, OVL-V03 and OVL-V05: sheets and panels. A modal sheet is a dialog, in a
 * window of its own; a standard sheet and the old sliding drawer are views of the page.
 */

private const val ARG_FULL = "full"
private const val ARG_DETACHED = "detached"

private const val TAG_SLOTS = "ovl_06_slots"
private const val TAG_SIDE = "ovl_v03_side"

// Whether the sliding drawer of OVL-V05 is open. The drawer does not keep it itself.
private const val KEY_DRAWER = "ovl_v05_open"

/** The delivery slots of the modal sheet: a list long enough to scroll inside the sheet. */
private val Slots = listOf("Today, 6 to 8 pm", "Tomorrow, 8 to 10 am", "Tomorrow, 2 to 4 pm", "Friday, 8 to 10 am") +
    List(16) { "Next week, slot ${it + 1}" }

/**
 * Finds out how a modal bottom sheet was closed when nothing in it was pressed. The dialog is
 * canceled the same way by a tap on the scrim, by a drag down and by Back.
 */
private class BottomSheetCloseCause(dialog: BottomSheetDialog) {
    private var outside = false
    private var dragged = false

    init {
        // The view behind the sheet that takes a tap on the scrim. The dialog's own listener
        // on it only cancels the dialog.
        dialog.findViewById<View>(MaterialR.id.touch_outside)?.setOnClickListener {
            if (dialog.isShowing) {
                outside = true
                dialog.cancel()
            }
        }
        dialog.behavior.addBottomSheetCallback(object : BottomSheetBehavior.BottomSheetCallback() {
            override fun onStateChanged(bottomSheet: View, newState: Int) {
                when (newState) {
                    BottomSheetBehavior.STATE_DRAGGING -> dragged = true
                    BottomSheetBehavior.STATE_EXPANDED,
                    BottomSheetBehavior.STATE_HALF_EXPANDED,
                    BottomSheetBehavior.STATE_COLLAPSED,
                    -> dragged = false
                    else -> Unit
                }
            }

            override fun onSlide(bottomSheet: View, slideOffset: Float) = Unit
        })
    }

    val text: String
        get() = when {
            outside -> "by a tap outside"
            dragged -> "dragged down"
            else -> "with Back"
        }
}

/** OVL-06: the buttons that open a modal bottom sheet. */
internal fun OverlayRows.setUpModalSheets() {
    val row = binding.ovl06
    row.ovl06OpenHalf.setOnClickListener { SlotsSheetFragment.show(this, full = false) }
    row.ovl06OpenFull.setOnClickListener { SlotsSheetFragment.show(this, full = true) }
    row.ovl06OpenDirect.setOnClickListener { showDirectSheet() }
}

/**
 * A BottomSheetDialog made and shown by the page itself, with no fragment around it. It closes
 * with its activity.
 */
private fun OverlayRows.showDirectSheet() {
    val line = binding.ovl06.ovl06Result
    val dialog = BottomSheetDialog(context)
    val content = ViewsCatOvl06DirectBinding.inflate(dialog.layoutInflater)
    dialog.setContentView(content.root)
    val cause = BottomSheetCloseCause(dialog)
    content.ovl06DirectClose.setOnClickListener {
        result(line, "BottomSheetDialog: Close")
        dialog.dismiss()
    }
    dialog.setOnCancelListener { result(line, "BottomSheetDialog: closed ${cause.text}") }
    dialog.show()
    closeWithPage("direct-sheet", line, "BottomSheetDialog: closed with the page") {
        dialog.setOnCancelListener(null)
        dialog.dismiss()
    }
}

/**
 * The modal sheet with a list of delivery slots. It opens at half the height of the screen and
 * can be dragged up to full height, or it opens at full height with no stop half way.
 */
internal class SlotsSheetFragment : BottomSheetDialogFragment() {

    private var cause: BottomSheetCloseCause? = null

    override fun onCreateView(inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?): View =
        inflater.inflate(R.layout.views_cat_ovl_06_sheet, container, false)

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatOvl06SheetBinding.bind(view)
        binding.ovl06List.layoutManager = LinearLayoutManager(view.context)
        binding.ovl06List.adapter = SlotsAdapter { slot ->
            reportOverlay(LINE_MODAL_SHEET, "Picked: $slot")
            dismiss()
        }

        val behavior = (requireDialog() as BottomSheetDialog).behavior
        if (requireArguments().getBoolean(ARG_FULL)) {
            behavior.skipCollapsed = true
            // A sheet that is made again keeps the state it had.
            if (savedInstanceState == null) behavior.state = BottomSheetBehavior.STATE_EXPANDED
        } else {
            behavior.peekHeight = resources.displayMetrics.heightPixels / 2
        }
    }

    override fun onStart() {
        super.onStart()
        if (cause == null) cause = BottomSheetCloseCause(requireDialog() as BottomSheetDialog)
    }

    override fun onDestroyView() {
        cause = null
        super.onDestroyView()
    }

    override fun onCancel(dialog: DialogInterface) {
        super.onCancel(dialog)
        reportOverlay(LINE_MODAL_SHEET, "Sheet closed with nothing picked, ${cause?.text ?: "with Back"}")
    }

    companion object {
        /** Shows the sheet, unless it is open already. */
        fun show(rows: OverlayRows, full: Boolean) {
            val manager = rows.dialogs
            if (manager.isStateSaved || manager.findFragmentByTag(TAG_SLOTS) != null) return
            SlotsSheetFragment().apply { arguments = Bundle().apply { putBoolean(ARG_FULL, full) } }.show(manager, TAG_SLOTS)
        }
    }
}

private class SlotsAdapter(private val onPick: (String) -> Unit) : RecyclerView.Adapter<SlotsAdapter.Holder>() {

    class Holder(val binding: ViewsCatOvl06SlotBinding) : RecyclerView.ViewHolder(binding.root)

    override fun getItemCount(): Int = Slots.size

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder =
        Holder(ViewsCatOvl06SlotBinding.inflate(LayoutInflater.from(parent.context), parent, false))

    override fun onBindViewHolder(holder: Holder, position: Int) {
        val slot = Slots[position]
        holder.binding.ovl06Slot.text = slot
        holder.binding.ovl06Slot.setOnClickListener { onPick(slot) }
    }
}

/** OVL-07: the sheet inside the page, moved by its BottomSheetBehavior. */
internal fun OverlayRows.setUpPageSheet() {
    val row = binding.ovl07
    keepWindowInsetsOut(row.ovl07Coordinator)
    row.ovl07Area.dragViews = listOf(row.ovl07Sheet)

    val behavior = BottomSheetBehavior.from(row.ovl07Sheet)
    row.ovl07Expand.setOnClickListener { behavior.state = BottomSheetBehavior.STATE_EXPANDED }
    row.ovl07Half.setOnClickListener { behavior.state = BottomSheetBehavior.STATE_HALF_EXPANDED }
    row.ovl07Peek.setOnClickListener { behavior.state = BottomSheetBehavior.STATE_COLLAPSED }
    row.ovl07Hide.setOnClickListener { behavior.state = BottomSheetBehavior.STATE_HIDDEN }
    behavior.addBottomSheetCallback(object : BottomSheetBehavior.BottomSheetCallback() {
        override fun onStateChanged(bottomSheet: View, newState: Int) = showPageSheet(behavior.calculateSlideOffset())

        override fun onSlide(bottomSheet: View, slideOffset: Float) = showPageSheet(slideOffset)
    })
}

/**
 * Writes the state of the sheet in the page under its frame. The behavior keeps its state when
 * the page is made again and tells nobody: the section calls this once the views are laid out.
 */
internal fun OverlayRows.showPageSheet(slideOffset: Float? = null) {
    val row = binding.ovl07
    val behavior = BottomSheetBehavior.from(row.ovl07Sheet)
    val state = when (behavior.state) {
        BottomSheetBehavior.STATE_EXPANDED -> "The sheet is expanded"
        BottomSheetBehavior.STATE_HALF_EXPANDED -> "The sheet is half way up"
        BottomSheetBehavior.STATE_COLLAPSED -> "The sheet is peeking"
        BottomSheetBehavior.STATE_HIDDEN -> "The sheet is hidden"
        BottomSheetBehavior.STATE_DRAGGING -> "The sheet follows the finger"
        else -> "The sheet is settling"
    }
    // From -1, hidden, over 0, peeking, to 1, expanded.
    val offset = slideOffset ?: behavior.calculateSlideOffset()
    row.ovl07State.text = String.format(Locale.US, "%s. Slide offset: %.2f", state, offset)
}

/** OVL-V03: the buttons that open a modal side sheet, and the standard side sheet in its frame. */
internal fun OverlayRows.setUpSideSheets() {
    val row = binding.ovlV03
    row.ovlV03OpenModal.setOnClickListener { SideSheetFragment.show(this, detached = false) }
    row.ovlV03OpenDetached.setOnClickListener { SideSheetFragment.show(this, detached = true) }

    keepWindowInsetsOut(row.ovlV03Coordinator)
    val behavior = SideSheetBehavior.from(row.ovlV03Sheet)
    row.ovlV03Toggle.setOnClickListener {
        if (behavior.state == SideSheetBehavior.STATE_EXPANDED) behavior.hide() else behavior.expand()
    }
    row.ovlV03StandardClose.setOnClickListener { behavior.hide() }
    behavior.addCallback(object : SideSheetCallback() {
        override fun onStateChanged(sheet: View, newState: Int) = showSideSheet()

        override fun onSlide(sheet: View, slideOffset: Float) = Unit
    })
}

/** Writes the state of the standard side sheet under its frame, and what its button does next. */
internal fun OverlayRows.showSideSheet() {
    val row = binding.ovlV03
    val state = SideSheetBehavior.from(row.ovlV03Sheet).state
    row.ovlV03State.text = when (state) {
        SideSheetBehavior.STATE_EXPANDED -> "The side sheet is shown"
        SideSheetBehavior.STATE_HIDDEN -> "The side sheet is hidden"
        SideSheetBehavior.STATE_DRAGGING -> "The side sheet follows the finger"
        else -> "The side sheet is settling"
    }
    row.ovlV03Toggle.text = if (state == SideSheetBehavior.STATE_EXPANDED) "Hide the side sheet" else "Show the side sheet"
}

/**
 * The modal side sheet. Material has the dialog, SideSheetDialog, and no fragment for it; this
 * fragment gives the dialog what a BottomSheetDialogFragment gives a bottom sheet.
 */
internal class SideSheetFragment : AppCompatDialogFragment() {

    private val detached: Boolean get() = requireArguments().getBoolean(ARG_DETACHED)

    private var outside = false
    private var dragged = false

    override fun onCreateDialog(savedInstanceState: Bundle?): Dialog {
        val context = requireContext()
        val dialog = if (detached) {
            SideSheetDialog(context, R.style.ThemeOverlay_Rrmobile_Ovl_DetachedSideSheet)
        } else {
            SideSheetDialog(context)
        }
        dialog.behavior.addCallback(object : SideSheetCallback() {
            override fun onStateChanged(sheet: View, newState: Int) {
                when (newState) {
                    SideSheetBehavior.STATE_DRAGGING -> dragged = true
                    SideSheetBehavior.STATE_EXPANDED -> dragged = false
                    else -> Unit
                }
            }

            override fun onSlide(sheet: View, slideOffset: Float) = Unit
        })
        return dialog
    }

    override fun onCreateView(inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?): View =
        inflater.inflate(R.layout.views_cat_ovl_v03_sheet, container, false)

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatOvlV03SheetBinding.bind(view)
        if (detached) binding.ovlV03ModalTitle.text = "Filters, detached"
        binding.ovlV03ModalClose.setOnClickListener {
            report("Close")
            dismiss()
        }
    }

    override fun onStart() {
        super.onStart()
        // The view behind the sheet that takes a tap on the scrim.
        val dialog = requireDialog()
        dialog.findViewById<View>(MaterialR.id.touch_outside)?.setOnClickListener {
            if (dialog.isShowing) {
                outside = true
                dialog.cancel()
            }
        }
    }

    override fun onCancel(dialog: DialogInterface) {
        super.onCancel(dialog)
        report(
            when {
                outside -> "closed by a tap outside"
                dragged -> "swiped away"
                else -> "closed with Back"
            },
        )
    }

    private fun report(what: String) {
        reportOverlay(LINE_SIDE_SHEET, "${if (detached) "Detached side sheet" else "Modal side sheet"}: $what")
    }

    companion object {
        /** Shows the sheet, unless one is open already. */
        fun show(rows: OverlayRows, detached: Boolean) {
            val manager = rows.dialogs
            if (manager.isStateSaved || manager.findFragmentByTag(TAG_SIDE) != null) return
            SideSheetFragment().apply { arguments = Bundle().apply { putBoolean(ARG_DETACHED, detached) } }.show(manager, TAG_SIDE)
        }
    }
}

/** OVL-V05: the platform's old sliding drawer. It is deprecated, and shown on purpose. */
@Suppress("DEPRECATION")
internal fun OverlayRows.setUpSlidingDrawer() {
    val row = binding.ovlV05
    val drawer = row.ovlV05Drawer
    row.ovlV05Area.dragViews = listOf(row.ovlV05Handle)

    fun show() {
        val open = drawer.isOpened
        state.putBoolean(KEY_DRAWER, open)
        row.ovlV05State.text = if (open) "The drawer is open" else "The drawer is closed"
        row.ovlV05Toggle.text = if (open) "Close the drawer" else "Open the drawer"
    }
    if (state.getBoolean(KEY_DRAWER)) drawer.open()
    drawer.setOnDrawerOpenListener { show() }
    drawer.setOnDrawerCloseListener { show() }
    row.ovlV05Toggle.setOnClickListener { drawer.animateToggle() }
    show()
}
