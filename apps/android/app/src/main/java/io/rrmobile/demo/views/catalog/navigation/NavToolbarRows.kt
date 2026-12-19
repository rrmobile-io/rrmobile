package io.rrmobile.demo.views.catalog.navigation

import android.content.Intent
import android.graphics.Rect
import android.os.Bundle
import android.view.Menu
import android.view.MenuItem
import android.view.View
import android.widget.AdapterView
import androidx.appcompat.app.AppCompatActivity
import androidx.appcompat.view.ActionMode
import androidx.appcompat.widget.SearchView
import androidx.appcompat.widget.ShareActionProvider
import androidx.core.view.MenuItemCompat
import androidx.fragment.app.Fragment
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.LifecycleOwner
import com.google.android.material.behavior.HideViewOnScrollBehavior
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatNav16Binding
import io.rrmobile.demo.databinding.ViewsCatNavV02Binding
import io.rrmobile.demo.databinding.ViewsCatNavV03Binding
import io.rrmobile.demo.databinding.ViewsCatNavV04Binding
import io.rrmobile.demo.views.catalog.components.DemoRowsAdapter
import io.rrmobile.demo.views.ui.themeColor
import com.google.android.material.R as MaterialR

/*
 * Rows NAV-16 and NAV-V02 to NAV-V04: toolbars that float, and what a bar can hold beside a
 * title: action views, a contextual bar, children of the app.
 */

/**
 * NAV-16: the horizontal toolbar leaves when its list scrolls down; the floating button brings
 * it back or sends it away. The chip of the vertical toolbar shows the actions around its main
 * button.
 */
internal fun setUpFloatingToolbars(row: ViewsCatNav16Binding, state: Bundle) {
    row.nav16List.adapter = DemoRowsAdapter()
    row.nav16List.keepDrags()
    val toolbar = row.nav16Horizontal
    val hiding = HideViewOnScrollBehavior.from(toolbar)
    row.nav16Fab.setOnClickListener {
        if (hiding.isScrolledOut) hiding.slideIn(toolbar) else hiding.slideOut(toolbar)
    }

    // The actions around the main button, each with its place in the layout. The layout shows
    // and hides its children itself, to move them into its overflow menu, so a collapsed
    // toolbar takes them out instead of hiding them.
    val actions = row.nav16VerticalActions
    val around = listOf(
        row.nav16VerticalEdit to 0,
        row.nav16VerticalShare to 1,
        row.nav16VerticalSend to 3,
        row.nav16VerticalSave to 4,
        row.nav16VerticalDelete to 5,
    )

    fun show(expanded: Boolean) {
        around.forEach { (button, place) ->
            val there = button.parent != null
            if (expanded && !there) actions.addView(button, place)
            if (!expanded && there) actions.removeView(button)
        }
    }
    val chip = row.nav16VerticalExpanded
    chip.isChecked = state.getBoolean(KEY_VERTICAL_EXPANDED, true)
    show(chip.isChecked)
    chip.setOnCheckedChangeListener { _, expanded ->
        state.putBoolean(KEY_VERTICAL_EXPANDED, expanded)
        show(expanded)
    }
    row.nav16VerticalAdd.setOnClickListener { chip.isChecked = !chip.isChecked }
}

/**
 * NAV-V02: a search field that takes the bar's place, a share action that an action provider
 * builds, an action that is a layout of the app, and a checkable item and a submenu in the
 * overflow.
 */
internal fun Fragment.setUpBarMenu(row: ViewsCatNavV02Binding, state: Bundle) {
    fun show(action: CharSequence) {
        state.putString(KEY_MENU_LAST, action.toString())
        row.navV02Result.text = "Last action: $action"
    }
    row.navV02Result.text = "Last action: ${state.getString(KEY_MENU_LAST, "None yet")}"

    val menu = row.navV02Toolbar.menu
    val search = menu.findItem(R.id.nav_v02_search).actionView as SearchView
    search.queryHint = "Search orders"
    search.setOnQueryTextListener(object : SearchView.OnQueryTextListener {
        override fun onQueryTextSubmit(query: String): Boolean {
            show("Search for \"$query\"")
            search.clearFocus()
            return true
        }

        override fun onQueryTextChange(newText: String): Boolean = false
    })

    // The provider asks the system which apps take this text, and builds the share button.
    val share = MenuItemCompat.getActionProvider(menu.findItem(R.id.nav_v02_share)) as ShareActionProvider
    share.setShareIntent(
        Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, "Order 1042, Wool coat"),
    )

    menu.findItem(R.id.nav_v02_bag).actionView?.setOnClickListener { show("Bag") }

    val prices = menu.findItem(R.id.nav_v02_prices)
    prices.isChecked = state.getBoolean(KEY_MENU_PRICES, true)
    menu.findItem(state.getInt(KEY_MENU_SORT, R.id.nav_v02_sort_newest))?.isChecked = true

    row.navV02Toolbar.setOnMenuItemClickListener { item ->
        when (item.itemId) {
            R.id.nav_v02_prices -> {
                val on = !item.isChecked
                item.isChecked = on
                state.putBoolean(KEY_MENU_PRICES, on)
                show(if (on) "Show prices, on" else "Show prices, off")
                true
            }
            R.id.nav_v02_sort_newest, R.id.nav_v02_sort_price, R.id.nav_v02_sort_rating -> {
                item.isChecked = true
                state.putInt(KEY_MENU_SORT, item.itemId)
                show("Sort by ${item.title}")
                true
            }
            else -> false
        }
    }
}

/**
 * NAV-V03: a long press on an order starts the contextual action bar, which AppCompat puts at
 * the top of the window. A long press on the last line starts the platform's floating action
 * mode.
 */
internal fun Fragment.setUpActionModes(row: ViewsCatNavV03Binding, state: Bundle) {
    fun show(action: CharSequence) {
        state.putString(KEY_MODE_LAST, action.toString())
        row.navV03Result.text = "Last action: $action"
    }
    row.navV03Result.text = "Last action: ${state.getString(KEY_MODE_LAST, "None yet")}"

    val orders = linkedMapOf(
        1041 to row.navV03Order1041,
        1042 to row.navV03Order1042,
        1043 to row.navV03Order1043,
        1044 to row.navV03Order1044,
    )
    val selected = sortedSetOf<Int>()
    state.getIntegerArrayList(KEY_MODE_SELECTED)?.let(selected::addAll)
    var mode: ActionMode? = null

    fun showSelection() {
        state.putIntegerArrayList(KEY_MODE_SELECTED, ArrayList(selected))
        orders.forEach { (number, view) -> view.isActivated = number in selected }
        mode?.title = "${selected.size} selected"
    }

    val callback = object : ActionMode.Callback {
        override fun onCreateActionMode(actionMode: ActionMode, menu: Menu): Boolean {
            actionMode.menuInflater.inflate(R.menu.views_cat_nav_v03_mode, menu)
            return true
        }

        override fun onPrepareActionMode(actionMode: ActionMode, menu: Menu): Boolean = false

        override fun onActionItemClicked(actionMode: ActionMode, item: MenuItem): Boolean {
            val count = selected.size
            show("${item.title}, ${if (count == 1) "1 order" else "$count orders"}")
            actionMode.finish()
            return true
        }

        override fun onDestroyActionMode(actionMode: ActionMode) {
            mode = null
            selected.clear()
            showSelection()
        }
    }

    fun start() {
        mode = (requireActivity() as AppCompatActivity).startSupportActionMode(callback)
        showSelection()
    }

    orders.forEach { (number, view) ->
        view.setOnLongClickListener {
            if (mode == null) {
                selected += number
                start()
            } else if (selected.add(number)) {
                showSelection()
            }
            true
        }
        view.setOnClickListener {
            val current = mode ?: return@setOnClickListener
            if (!selected.remove(number)) selected += number
            if (selected.isEmpty()) current.finish() else showSelection()
        }
    }

    // Orders that were selected when the activity was made again: the bar comes back with them.
    showSelection()
    if (selected.isNotEmpty()) row.root.post { if (view != null && mode == null) start() }
    // The bar belongs to the window, so it would stay when this screen's view goes.
    viewLifecycleOwner.lifecycle.addObserver(object : DefaultLifecycleObserver {
        override fun onDestroy(owner: LifecycleOwner) {
            mode?.finish()
        }
    })

    row.navV03FloatingText.setOnLongClickListener { text ->
        text.startActionMode(
            object : android.view.ActionMode.Callback2() {
                override fun onCreateActionMode(actionMode: android.view.ActionMode, menu: Menu): Boolean {
                    actionMode.menuInflater.inflate(R.menu.views_cat_nav_v03_floating, menu)
                    return true
                }

                override fun onPrepareActionMode(actionMode: android.view.ActionMode, menu: Menu): Boolean = false

                override fun onActionItemClicked(actionMode: android.view.ActionMode, item: MenuItem): Boolean {
                    show("${item.title}, from the floating action mode")
                    actionMode.finish()
                    return true
                }

                override fun onDestroyActionMode(actionMode: android.view.ActionMode) = Unit

                // The toolbar floats beside this rectangle, in the view's own coordinates.
                override fun onGetContentRect(actionMode: android.view.ActionMode, view: View, outRect: Rect) {
                    outRect.set(0, 0, view.width, view.height)
                }
            },
            android.view.ActionMode.TYPE_FLOATING,
        )
        true
    }
}

/** NAV-V04: the toolbars' own buttons and children report to the result line. */
internal fun setUpToolbars(row: ViewsCatNavV04Binding, state: Bundle) {
    fun show(action: CharSequence) {
        state.putString(KEY_TOOLBAR_LAST, action.toString())
        row.navV04Result.text = "Last action: $action"
    }
    row.navV04Result.text = "Last action: ${state.getString(KEY_TOOLBAR_LAST, "None yet")}"

    // The app's icons are black. The AppCompat Toolbar has no attribute that tints its navigation icon.
    val onSurface = row.root.context.themeColor(MaterialR.attr.colorOnSurface)
    listOf(row.navV04Appcompat, row.navV04CenteredToolbar).forEach { toolbar ->
        toolbar.navigationIcon = toolbar.navigationIcon?.mutate()?.apply { setTint(onSurface) }
    }
    row.navV04Appcompat.setNavigationOnClickListener { show("Menu") }
    row.navV04Appcompat.nameNavigationButton(R.id.nav_v04_appcompat_menu)
    row.navV04CenteredToolbar.setNavigationOnClickListener { show("Back") }
    row.navV04CenteredToolbar.nameNavigationButton(R.id.nav_v04_centered_back)

    val spinner = row.navV04Spinner
    spinner.setSelection(state.getInt(KEY_TOOLBAR_LIST))
    spinner.onItemSelectedListener = object : AdapterView.OnItemSelectedListener {
        override fun onItemSelected(parent: AdapterView<*>, view: View?, position: Int, id: Long) {
            // A spinner also reports the item it starts with.
            if (position == state.getInt(KEY_TOOLBAR_LIST)) return
            state.putInt(KEY_TOOLBAR_LIST, position)
            show("List: ${parent.getItemAtPosition(position)}")
        }

        override fun onNothingSelected(parent: AdapterView<*>) = Unit
    }

    row.navV04Platform.inflateMenu(R.menu.views_cat_nav_v04_platform)
    row.navV04Platform.setOnMenuItemClickListener { item ->
        show("${item.title}, in the platform toolbar")
        true
    }
}

private const val KEY_VERTICAL_EXPANDED = "nav16VerticalExpanded"
private const val KEY_MENU_LAST = "navV02Last"
private const val KEY_MENU_PRICES = "navV02Prices"
private const val KEY_MENU_SORT = "navV02Sort"
private const val KEY_MODE_LAST = "navV03Last"
private const val KEY_MODE_SELECTED = "navV03Selected"
private const val KEY_TOOLBAR_LAST = "navV04Last"
private const val KEY_TOOLBAR_LIST = "navV04List"
