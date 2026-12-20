package io.rrmobile.demo.views.catalog.overlays

import android.content.Context
import android.os.Build
import android.os.SystemClock
import android.view.ContextMenu
import android.view.Gravity
import android.view.KeyEvent
import android.view.LayoutInflater
import android.view.Menu
import android.view.MenuInflater
import android.view.MenuItem
import android.view.View
import android.view.ViewGroup
import android.widget.AdapterView
import android.widget.ArrayAdapter
import android.widget.BaseAdapter
import androidx.appcompat.widget.ListPopupWindow
import androidx.appcompat.widget.PopupMenu
import androidx.core.view.MenuCompat
import androidx.core.view.MenuProvider
import androidx.lifecycle.Lifecycle
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatOvl04RowBinding
import io.rrmobile.demo.shop.data.ShopData
import io.rrmobile.demo.views.ui.dp

/*
 * OVL-04, OVL-05 and OVL-V04: menus. A menu is a popup window with a list inside; the page
 * opens each one itself, so each closes with the page.
 */

// The choice of the exposed dropdown menu of OVL-04.
private const val KEY_SORT = "ovl_04_sort"

// The state of the checkable menu of OVL-05.
private const val KEY_IN_STOCK = "ovl_05_in_stock"
private const val KEY_ON_SALE = "ovl_05_on_sale"
private const val KEY_SORT_BY = "ovl_05_sort_by"

// The product the context menu of OVL-V04 was opened for.
private const val KEY_CONTEXT_PRODUCT = "ovl_v04_product"

private val SortItems = listOf(
    R.id.ovl_05_sort_newest to "Newest",
    R.id.ovl_05_sort_price to "Price",
    R.id.ovl_05_sort_rating to "Rating",
)

/** The rows of the ListPopupWindow: a delivery slot and what it costs. */
private val DeliverySlots = listOf(
    "Today, 6 to 8 pm" to "Express, \$6.00",
    "Tomorrow, 8 to 10 am" to "Standard, free",
    "Tomorrow, 2 to 4 pm" to "Standard, free",
    "Friday, 8 to 10 am" to "Standard, free",
)

/** OVL-04: the buttons that open a menu, and the exposed dropdown menu. */
internal fun OverlayRows.setUpMenus() {
    val row = binding.ovl04
    val line = row.ovl04Result

    row.ovl04OpenMenu.setOnClickListener { anchor ->
        val menu = PopupMenu(context, anchor)
        menu.inflate(R.menu.views_cat_ovl_04)
        menu.setForceShowIcon(true)
        MenuCompat.setGroupDividerEnabled(menu.menu, true)
        var picked = false
        menu.setOnMenuItemClickListener { item ->
            // The item with a submenu only opens it.
            if (!item.hasSubMenu()) {
                picked = true
                result(line, "PopupMenu: ${item.title}")
            }
            true
        }
        menu.setOnDismissListener { if (!picked) result(line, "PopupMenu: closed with nothing picked") }
        menu.show()
        closeWithPage("menu", line, "PopupMenu: closed with the page") { menu.dismiss() }
    }

    row.ovl04OpenPlatform.setOnClickListener { anchor ->
        val menu = android.widget.PopupMenu(context, anchor)
        menu.inflate(R.menu.views_cat_ovl_04_platform)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) menu.setForceShowIcon(true)
        MenuCompat.setGroupDividerEnabled(menu.menu, true)
        var picked = false
        menu.setOnMenuItemClickListener { item ->
            if (!item.hasSubMenu()) {
                picked = true
                val name = when (item.itemId) {
                    R.id.ovl_04_by_post -> "Return by post"
                    R.id.ovl_04_in_store -> "Return in a store"
                    else -> item.title
                }
                result(line, "Platform PopupMenu: $name")
            }
            true
        }
        menu.setOnDismissListener { if (!picked) result(line, "Platform PopupMenu: closed with nothing picked") }
        menu.show()
        closeWithPage("menu", line, "Platform PopupMenu: closed with the page") { menu.dismiss() }
    }

    row.ovl04OpenList.setOnClickListener { anchor ->
        val popup = ListPopupWindow(context)
        popup.anchorView = anchor
        popup.setAdapter(SlotAdapter(context))
        popup.width = context.dp(264)
        // The list starts at the start edge of its anchor, right to left too.
        popup.setDropDownGravity(Gravity.START)
        popup.isModal = true
        var picked = false
        popup.setOnItemClickListener { _, _, position, _ ->
            picked = true
            result(line, "ListPopupWindow: ${DeliverySlots[position].first}")
            popup.dismiss()
        }
        popup.setOnDismissListener { if (!picked) result(line, "ListPopupWindow: closed with nothing picked") }
        popup.show()
        closeWithPage("menu", line, "ListPopupWindow: closed with the page") { popup.dismiss() }
    }

    // The field does not save its text itself: see the layout.
    val dropdown = row.ovl04Dropdown
    state.getString(KEY_SORT)?.let { dropdown.setText(it, false) }
    dropdown.setOnItemClickListener { _, _, position, _ ->
        val sort = context.resources.getStringArray(R.array.views_cat_ovl_sorts)[position]
        state.putString(KEY_SORT, sort)
        result(line, "Exposed dropdown menu: $sort")
    }
    closeWithPage("dropdown") { dropdown.dismissDropDown() }
}

/** The rows of the ListPopupWindow of OVL-04, from a layout of the app. */
private class SlotAdapter(private val context: Context) : BaseAdapter() {

    override fun getCount(): Int = DeliverySlots.size

    override fun getItem(position: Int): Any = DeliverySlots[position]

    override fun getItemId(position: Int): Long = position.toLong()

    override fun getView(position: Int, convertView: View?, parent: ViewGroup): View {
        val row = if (convertView != null) {
            ViewsCatOvl04RowBinding.bind(convertView)
        } else {
            ViewsCatOvl04RowBinding.inflate(LayoutInflater.from(context), parent, false)
        }
        row.ovl04RowTitle.text = DeliverySlots[position].first
        row.ovl04RowNote.text = DeliverySlots[position].second
        return row.root
    }
}

/** OVL-05: a menu whose items keep a state. */
internal fun OverlayRows.setUpCheckableMenu() {
    val row = binding.ovl05
    if (!state.containsKey(KEY_IN_STOCK)) state.putBoolean(KEY_IN_STOCK, true)

    fun show() {
        val checked = listOfNotNull(
            "In stock only".takeIf { state.getBoolean(KEY_IN_STOCK) },
            "On sale".takeIf { state.getBoolean(KEY_ON_SALE) },
        )
        val sort = SortItems[state.getInt(KEY_SORT_BY)].second
        row.ovl05Result.text = "Checked: ${if (checked.isEmpty()) "none" else checked.joinToString()}. Selected: $sort"
    }

    row.ovl05Open.setOnClickListener { anchor ->
        val menu = PopupMenu(context, anchor)
        menu.inflate(R.menu.views_cat_ovl_05)
        MenuCompat.setGroupDividerEnabled(menu.menu, true)
        // A menu is made new each time it opens: it gets its state from what the page keeps.
        menu.menu.findItem(R.id.ovl_05_in_stock).isChecked = state.getBoolean(KEY_IN_STOCK)
        menu.menu.findItem(R.id.ovl_05_on_sale).isChecked = state.getBoolean(KEY_ON_SALE)
        menu.menu.findItem(SortItems[state.getInt(KEY_SORT_BY)].first).isChecked = true
        menu.setOnMenuItemClickListener { item ->
            when (item.itemId) {
                R.id.ovl_05_in_stock -> state.putBoolean(KEY_IN_STOCK, !item.isChecked)
                R.id.ovl_05_on_sale -> state.putBoolean(KEY_ON_SALE, !item.isChecked)
                else -> state.putInt(KEY_SORT_BY, SortItems.indexOfFirst { it.first == item.itemId }.coerceAtLeast(0))
            }
            show()
            true
        }
        menu.show()
        closeWithPage("menu") { menu.dismiss() }
    }
    show()
}

/** OVL-V04: a view and a list with a context menu, and the options menu as a panel. */
internal fun OverlayRows.setUpContextMenus() {
    val row = binding.ovlV04

    // The section's onCreateContextMenu fills the menu: see createContextMenu below.
    fragment.registerForContextMenu(row.ovlV04Target)
    row.ovlV04OpenContext.setOnClickListener { row.ovlV04Target.showContextMenu() }

    row.ovlV04List.adapter = ArrayAdapter(context, R.layout.views_cat_ovl_v04_row, ContextProducts)
    fragment.registerForContextMenu(row.ovlV04List)

    // The old options menu. An AppCompat activity with no action bar shows it as a panel that
    // slides up from the bottom when the Menu key is pressed. Phones have no such key any more.
    val activity = fragment.requireActivity()
    activity.addMenuProvider(
        object : MenuProvider {
            private var picked = false

            override fun onCreateMenu(menu: Menu, menuInflater: MenuInflater) =
                menuInflater.inflate(R.menu.views_cat_ovl_v04_panel, menu)

            override fun onMenuItemSelected(menuItem: MenuItem): Boolean {
                val name = when (menuItem.itemId) {
                    R.id.ovl_v04_panel_refresh -> "Refresh"
                    R.id.ovl_v04_panel_help -> "Help"
                    else -> return false
                }
                picked = true
                result(row.ovlV04PanelResult, "Menu panel: $name")
                return true
            }

            // The panel closes after a pick too.
            override fun onMenuClosed(menu: Menu) {
                if (!picked) result(row.ovlV04PanelResult, "Menu panel: closed with nothing picked")
                picked = false
            }
        },
        fragment.viewLifecycleOwner,
        Lifecycle.State.RESUMED,
    )
    row.ovlV04OpenPanel.setOnClickListener {
        result(row.ovlV04PanelResult, "The Menu key was pressed")
        val now = SystemClock.uptimeMillis()
        val window = activity.window
        window.callback?.dispatchKeyEvent(KeyEvent(now, now, KeyEvent.ACTION_DOWN, KeyEvent.KEYCODE_MENU, 0))
        window.callback?.dispatchKeyEvent(KeyEvent(now, now, KeyEvent.ACTION_UP, KeyEvent.KEYCODE_MENU, 0))
        // The panel is a window of AppCompat's: it goes with its activity, and the page has
        // nothing to close.
        closeWithPage("menu-panel", row.ovlV04PanelResult, "Menu panel: closed with the page") { }
    }
}

/** The products whose rows have a context menu. */
private val ContextProducts: List<String> = ShopData.products.take(3).map { it.name }

/** Fills the context menu of the view or the list row that was long-pressed. */
internal fun OverlayRows.createContextMenu(menu: ContextMenu, menuInfo: ContextMenu.ContextMenuInfo?) {
    // A list says which of its rows the menu is for.
    val product = if (menuInfo is AdapterView.AdapterContextMenuInfo) ContextProducts[menuInfo.position] else "Linen shirt"
    fragment.requireActivity().menuInflater.inflate(R.menu.views_cat_ovl_v04_context, menu)
    menu.setHeaderTitle(product)
    state.putString(KEY_CONTEXT_PRODUCT, product)
    result(binding.ovlV04.ovlV04Result, "Context menu of $product: nothing picked yet")
}

/** An item of the context menu was pressed. False when the item is not of this section. */
internal fun OverlayRows.contextItemSelected(item: MenuItem): Boolean {
    val action = when (item.itemId) {
        R.id.ovl_v04_wishlist -> "Add to wishlist"
        R.id.ovl_v04_share -> "Share"
        R.id.ovl_v04_remove -> "Remove"
        else -> return false
    }
    result(binding.ovlV04.ovlV04Result, "Context menu of ${state.getString(KEY_CONTEXT_PRODUCT)}: $action")
    return true
}
