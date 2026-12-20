package io.rrmobile.demo.views.catalog.navigation

import android.graphics.Rect
import android.os.Bundle
import androidx.annotation.IdRes
import androidx.appcompat.app.ActionBarDrawerToggle
import androidx.core.view.GravityCompat
import androidx.core.view.ViewCompat
import androidx.core.view.doOnLayout
import androidx.fragment.app.Fragment
import com.google.android.material.navigation.NavigationView
import com.google.android.material.sidesheet.SideSheetBehavior
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatNav10Binding
import io.rrmobile.demo.databinding.ViewsCatNav11Binding
import io.rrmobile.demo.databinding.ViewsCatNav12Binding
import io.rrmobile.demo.views.ui.dp

/*
 * Rows NAV-10 to NAV-12: the three drawers. Each is a NavigationView; what differs is the
 * layout around it.
 */

/** The count on a drawer's Bag item is an action view, which would otherwise take the ID of its item. */
private fun NavigationView.nameBagCount(@IdRes item: Int, @IdRes id: Int) {
    menu.findItem(item)?.actionView?.id = id
}

/** NAV-10: a drawer over the page. The toggle draws the menu icon that turns into an arrow. */
internal fun Fragment.setUpModalDrawer(row: ViewsCatNav10Binding, state: Bundle) {
    val drawer = row.nav10Drawer
    val toolbar = row.nav10Toolbar
    val toggle = ActionBarDrawerToggle(
        requireActivity(),
        drawer,
        toolbar,
        R.string.views_cat_nav_drawer_open,
        R.string.views_cat_nav_drawer_close,
    )
    drawer.addDrawerListener(toggle)
    toggle.syncState()
    toolbar.nameNavigationButton(R.id.nav_10_menu)
    // Once more when the view's saved state is back: the drawer may have come back open.
    drawer.post { toggle.syncState() }

    row.nav10Sheet.nameBagCount(R.id.nav_10_bag, R.id.nav_10_bag_count)
    row.nav10Sheet.keepDestination(state, KEY_MODAL) { toolbar.title = it }
    // The helper above set the listener that keeps the choice; a choice also closes the drawer.
    row.nav10Sheet.setNavigationItemSelectedListener { item ->
        state.putInt(KEY_MODAL, item.itemId)
        toolbar.title = item.title
        drawer.closeDrawer(GravityCompat.START)
        true
    }
    closeOnBack(drawer)

    // The frame starts close to the screen edge. Without the exclusion, a swipe from the
    // frame's edge could be taken by the system's back gesture instead.
    drawer.doOnLayout {
        val strip = drawer.context.dp(48)
        ViewCompat.setSystemGestureExclusionRects(
            drawer,
            listOf(
                Rect(0, 0, strip, drawer.height),
                Rect(drawer.width - strip, 0, drawer.width, drawer.height),
            ),
        )
    }
}

/**
 * NAV-11: a side sheet at the start edge whose coplanar sibling is the page: the sheet takes
 * its width from the page instead of covering it.
 */
internal fun setUpPushingDrawer(row: ViewsCatNav11Binding, state: Bundle) {
    val behavior = SideSheetBehavior.from(row.nav11Sheet)
    row.nav11Toolbar.setNavigationOnClickListener {
        if (behavior.state == SideSheetBehavior.STATE_EXPANDED) behavior.hide() else behavior.expand()
    }
    row.nav11Toolbar.nameNavigationButton(R.id.nav_11_menu)
    row.nav11Sheet.nameBagCount(R.id.nav_11_bag, R.id.nav_11_bag_count)
    row.nav11Sheet.keepDestination(state, KEY_PUSHING) { row.nav11Toolbar.title = it }
}

/** NAV-12: the page beside the drawer names the chosen destination. */
internal fun setUpPermanentDrawer(row: ViewsCatNav12Binding, state: Bundle) {
    row.nav12Sheet.nameBagCount(R.id.nav_12_bag, R.id.nav_12_bag_count)
    row.nav12Sheet.keepDestination(state, KEY_PERMANENT) { row.nav12Content.text = it }
}

private const val KEY_MODAL = "nav10Destination"
private const val KEY_PUSHING = "nav11Destination"
private const val KEY_PERMANENT = "nav12Destination"
