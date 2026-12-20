package io.rrmobile.demo.views.catalog.surfaces

import android.os.Bundle
import android.view.LayoutInflater
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import androidx.activity.OnBackPressedCallback
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.isVisible
import androidx.fragment.app.Fragment
import androidx.recyclerview.widget.RecyclerView
import com.google.android.material.bottomsheet.BottomSheetBehavior
import com.google.android.material.snackbar.Snackbar
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatSrf10Binding
import io.rrmobile.demo.databinding.ViewsCatSrf10RowBinding
import io.rrmobile.demo.databinding.ViewsCatSrf11Binding

/*
 * Rows SRF-10 and SRF-11: the frame of a whole screen, and a sheet over a scrim, each inside a
 * box in the page.
 */

/**
 * Stops the window insets at [view]. The bars of SRF-10 stand inside the page, away from the
 * screen edges, and would otherwise each leave room for the system bars.
 */
internal fun stopWindowInsets(view: View) {
    ViewCompat.setOnApplyWindowInsetsListener(view) { _, _ -> WindowInsetsCompat.CONSUMED }
}

/** The content of the screen frame: eight rows that name the chosen tab. */
private class FrameRowsAdapter : RecyclerView.Adapter<FrameRowsAdapter.Holder>() {

    class Holder(val binding: ViewsCatSrf10RowBinding) : RecyclerView.ViewHolder(binding.root)

    var tab: String = ""
        set(value) {
            if (field != value) {
                field = value
                notifyItemRangeChanged(0, itemCount)
            }
        }

    override fun getItemCount(): Int = 8

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder =
        Holder(ViewsCatSrf10RowBinding.inflate(LayoutInflater.from(parent.context), parent, false))

    override fun onBindViewHolder(holder: Holder, position: Int) {
        holder.binding.srf10Row.text = "$tab row ${position + 1}"
    }
}

/**
 * SRF-10: a tab names the bar and the rows; the floating button counts and shows a snackbar,
 * which the CoordinatorLayout makes room for by moving the button up.
 */
internal fun setUpScreenFrame(row: ViewsCatSrf10Binding, state: Bundle) {
    val tabs = row.srf10Tabs
    val rows = FrameRowsAdapter()
    row.srf10List.adapter = rows
    // The CoordinatorLayout takes the list's nested scrolling for its app bar, so the page's own
    // scroll view hears nothing of it and would take the drag for itself.
    row.srf10List.addOnItemTouchListener(object : RecyclerView.SimpleOnItemTouchListener() {
        override fun onInterceptTouchEvent(list: RecyclerView, event: MotionEvent): Boolean {
            if (event.actionMasked == MotionEvent.ACTION_DOWN) list.parent.requestDisallowInterceptTouchEvent(true)
            return false
        }
    })

    fun show(tab: CharSequence) {
        row.srf10Toolbar.title = tab
        rows.tab = tab.toString()
        row.srf10Result.text = "Tab: $tab · Items added: ${state.getInt(KEY_FRAME_ADDED)}"
    }
    tabs.selectedItemId = state.getInt(KEY_FRAME_TAB, R.id.srf_10_tab_home)
    tabs.setOnItemSelectedListener { item ->
        state.putInt(KEY_FRAME_TAB, item.itemId)
        show(checkNotNull(item.title))
        true
    }
    show(checkNotNull(tabs.menu.findItem(tabs.selectedItemId).title))

    row.srf10Fab.setOnClickListener {
        val added = state.addOne(KEY_FRAME_ADDED)
        show(checkNotNull(tabs.menu.findItem(tabs.selectedItemId).title))
        // Made from the frame's CoordinatorLayout, the snackbar is shown at the bottom of it,
        // above the bottom bar, and not at the bottom of the window.
        Snackbar.make(row.srf10Scaffold, "Added item $added", Snackbar.LENGTH_SHORT).show()
    }
}

/**
 * SRF-11: the scrim fades in and out with the sheet, and a tap on it closes the sheet. The
 * result line says how the sheet was closed last.
 */
internal fun Fragment.setUpScrim(row: ViewsCatSrf11Binding, state: Bundle) {
    val sheet = BottomSheetBehavior.from(row.srf11Sheet)
    val scrim = row.srf11Scrim

    fun showScrim(shown: Float) {
        scrim.alpha = shown
        scrim.isVisible = shown > 0f
    }

    fun close(how: String) {
        state.putBoolean(KEY_SCRIM_OPEN, false)
        state.putString(KEY_SCRIM_RESULT, how)
        row.srf11Result.text = how
        sheet.state = BottomSheetBehavior.STATE_HIDDEN
    }

    // Back closes the sheet while it is open, and leaves the section otherwise.
    val back = object : OnBackPressedCallback(state.getBoolean(KEY_SCRIM_OPEN)) {
        override fun handleOnBackPressed() = close("Closed with Back")
    }
    requireActivity().onBackPressedDispatcher.addCallback(viewLifecycleOwner, back)

    sheet.addBottomSheetCallback(object : BottomSheetBehavior.BottomSheetCallback() {
        override fun onStateChanged(bottomSheet: View, newState: Int) {
            back.isEnabled = newState != BottomSheetBehavior.STATE_HIDDEN
            if (newState == BottomSheetBehavior.STATE_HIDDEN) showScrim(0f)
            if (newState == BottomSheetBehavior.STATE_EXPANDED) showScrim(1f)
        }

        // From -1, hidden, to 0, where all of this short sheet shows.
        override fun onSlide(bottomSheet: View, slideOffset: Float) = showScrim((slideOffset + 1f).coerceIn(0f, 1f))
    })

    row.srf11Open.setOnClickListener {
        state.putBoolean(KEY_SCRIM_OPEN, true)
        sheet.state = BottomSheetBehavior.STATE_EXPANDED
    }
    scrim.setOnClickListener { close("Closed by a tap on the scrim") }
    listOf(row.srf11SizeS, row.srf11SizeM, row.srf11SizeL).forEach { size ->
        size.setOnClickListener { close("Closed by picking ${size.text}") }
    }

    val open = state.getBoolean(KEY_SCRIM_OPEN)
    sheet.state = if (open) BottomSheetBehavior.STATE_EXPANDED else BottomSheetBehavior.STATE_HIDDEN
    showScrim(if (open) 1f else 0f)
    row.srf11Result.text = state.getString(KEY_SCRIM_RESULT) ?: "Not opened yet"
}

private const val KEY_FRAME_TAB = "srf10Tab"
private const val KEY_FRAME_ADDED = "srf10Added"
private const val KEY_SCRIM_OPEN = "srf11Open"
private const val KEY_SCRIM_RESULT = "srf11Result"
