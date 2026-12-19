package io.rrmobile.demo.views.catalog.navigation

import android.os.Bundle
import android.view.LayoutInflater
import android.view.MenuItem
import android.view.ViewGroup
import android.widget.ImageView
import androidx.appcompat.content.res.AppCompatResources
import androidx.core.view.children
import androidx.core.view.updateLayoutParams
import androidx.fragment.app.Fragment
import androidx.recyclerview.widget.RecyclerView
import com.google.android.material.bottomappbar.BottomAppBar
import com.google.android.material.button.MaterialButton
import com.google.android.material.overflow.OverflowLinearLayout
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatNav03EnterBinding
import io.rrmobile.demo.databinding.ViewsCatNav03ExitBinding
import io.rrmobile.demo.databinding.ViewsCatNav03PhotoFadeBinding
import io.rrmobile.demo.databinding.ViewsCatNav03PhotoScaleBinding
import io.rrmobile.demo.databinding.ViewsCatNav03PinnedBinding
import io.rrmobile.demo.databinding.ViewsCatNav03SnapBinding
import io.rrmobile.demo.databinding.ViewsCatNav04Binding
import io.rrmobile.demo.databinding.ViewsCatNav03Binding
import io.rrmobile.demo.databinding.ViewsCatNav05Binding
import io.rrmobile.demo.shop.data.DemoImages
import io.rrmobile.demo.views.catalog.components.DemoRowsAdapter
import io.rrmobile.demo.views.catalog.components.choices
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.loadImage

/*
 * Rows NAV-03 to NAV-05: bars that move with a list, and actions that overflow.
 * NAV-01 and NAV-02 are layouts only.
 */

/**
 * NAV-03: puts the chosen bar and a new list into the frame, so each choice starts from the
 * top. Every choice is a layout of its own, because scroll flags and collapse modes are layout
 * attributes.
 */
internal fun setUpScrollFlags(row: ViewsCatNav03Binding, state: Bundle) {
    val inflater = LayoutInflater.from(row.root.context)
    val frame = row.nav03Frame
    var shown = -1
    row.nav03Behavior.choices(selected = state.getInt(KEY_SCROLL_FLAGS)) { choice ->
        if (choice == shown) return@choices
        shown = choice
        state.putInt(KEY_SCROLL_FLAGS, choice)
        frame.removeAllViews()
        val list: RecyclerView
        var photo: ImageView? = null
        when (choice) {
            0 -> list = ViewsCatNav03PinnedBinding.inflate(inflater, frame, true).nav03List
            1 -> list = ViewsCatNav03EnterBinding.inflate(inflater, frame, true).nav03List
            2 -> list = ViewsCatNav03SnapBinding.inflate(inflater, frame, true).nav03List
            3 -> list = ViewsCatNav03ExitBinding.inflate(inflater, frame, true).nav03List
            4 -> ViewsCatNav03PhotoScaleBinding.inflate(inflater, frame, true).let {
                list = it.nav03List
                photo = it.nav03Photo
            }
            else -> ViewsCatNav03PhotoFadeBinding.inflate(inflater, frame, true).let {
                list = it.nav03List
                photo = it.nav03Photo
            }
        }
        list.adapter = DemoRowsAdapter()
        list.keepDrags()
        photo?.loadImage(DemoImages.url("hero-01"))
    }
}

/**
 * NAV-04: the toolbar and the ActionMenuView decide by themselves which actions fit. The
 * OverflowLinearLayouts are given room for two, three or five buttons by the chips.
 */
internal fun Fragment.setUpOverflow(row: ViewsCatNav04Binding, state: Bundle) {
    fun show(action: CharSequence) {
        state.putString(KEY_OVERFLOW_LAST, action.toString())
        row.nav04Last.text = "Last action: $action"
    }
    row.nav04Last.text = "Last action: ${state.getString(KEY_OVERFLOW_LAST, "None yet")}"

    requireActivity().menuInflater.inflate(R.menu.views_cat_nav_04_menu_view, row.nav04MenuView.menu)
    val saveItems = listOf(
        row.nav04Toolbar.menu.findItem(R.id.nav_04_toolbar_save),
        row.nav04MenuView.menu.findItem(R.id.nav_04_view_save),
    )
    val saveButtons = listOf(row.nav04RowSave, row.nav04ColumnSave).map { it as MaterialButton }

    // Save is a toggle: every copy of it shows the same state.
    fun showSaved(saved: Boolean) {
        val icon = if (saved) R.drawable.ic_bookmark else R.drawable.ic_bookmark_border
        saveItems.forEach {
            it.isChecked = saved
            it.setIcon(icon)
        }
        saveButtons.forEach { button ->
            button.setIconResource(icon)
            // The icon the action has in the overflow menu, when there is no room for the button.
            (button.layoutParams as OverflowLinearLayout.LayoutParams).overflowIcon =
                AppCompatResources.getDrawable(button.context, icon)
        }
    }

    fun toggleSaved() {
        val saved = !state.getBoolean(KEY_OVERFLOW_SAVED)
        state.putBoolean(KEY_OVERFLOW_SAVED, saved)
        showSaved(saved)
        show(if (saved) "Save, on" else "Save, off")
    }
    showSaved(state.getBoolean(KEY_OVERFLOW_SAVED))

    val onItem: (MenuItem) -> Boolean = { item ->
        if (item.isCheckable) toggleSaved() else show(item.title ?: "")
        true
    }
    row.nav04Toolbar.setOnMenuItemClickListener(onItem)
    row.nav04MenuView.setOnMenuItemClickListener(onItem)

    (row.nav04Row.children + row.nav04Column.children).filterIsInstance<MaterialButton>().forEach { button ->
        button.setOnClickListener {
            if (button in saveButtons) toggleSaved() else show(button.contentDescription ?: "")
        }
    }

    val context = row.root.context
    val slot = context.dp(48)
    val padding = context.dp(8)
    row.nav04Max.choices(selected = state.getInt(KEY_OVERFLOW_ROOM, 1)) { choice ->
        state.putInt(KEY_OVERFLOW_ROOM, choice)
        val buttons = intArrayOf(2, 3, 5)[choice]
        val size = buttons * slot + padding
        // With all five the row takes the width it needs. The column is in a page that scrolls
        // up and down, where a height of its own choosing would leave it one button tall.
        row.nav04Row.updateLayoutParams { width = if (buttons == 5) ViewGroup.LayoutParams.WRAP_CONTENT else size }
        row.nav04Column.updateLayoutParams { height = size }
    }
}

/** NAV-05: the list that makes the bottom app bar slide away, and where its floating button sits. */
internal fun setUpBottomBars(row: ViewsCatNav05Binding, state: Bundle) {
    row.nav05List.adapter = DemoRowsAdapter()
    row.nav05List.keepDrags()
    row.nav05Fab.choices(selected = state.getInt(KEY_BOTTOM_FAB)) { choice ->
        state.putInt(KEY_BOTTOM_FAB, choice)
        row.nav05Bar.fabAlignmentMode =
            if (choice == 0) BottomAppBar.FAB_ALIGNMENT_MODE_END else BottomAppBar.FAB_ALIGNMENT_MODE_CENTER
    }
}

private const val KEY_SCROLL_FLAGS = "nav03Choice"
private const val KEY_OVERFLOW_LAST = "nav04Last"
private const val KEY_OVERFLOW_SAVED = "nav04Saved"
private const val KEY_OVERFLOW_ROOM = "nav04Room"
private const val KEY_BOTTOM_FAB = "nav05Fab"
