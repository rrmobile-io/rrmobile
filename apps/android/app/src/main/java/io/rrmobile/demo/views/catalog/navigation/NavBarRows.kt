package io.rrmobile.demo.views.catalog.navigation

import android.os.Bundle
import androidx.annotation.IdRes
import androidx.core.view.GravityCompat
import androidx.fragment.app.Fragment
import com.google.android.material.navigation.NavigationBarView
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatNav06Binding
import io.rrmobile.demo.databinding.ViewsCatNav08Binding
import io.rrmobile.demo.databinding.ViewsCatNav09Binding
import io.rrmobile.demo.databinding.ViewsCatNav09HeaderBinding
import io.rrmobile.demo.databinding.ViewsCatNav09ModalHeaderBinding
import io.rrmobile.demo.views.catalog.components.choices

/*
 * Rows NAV-06 to NAV-09: navigation bars and rails. NAV-07 is a layout only: a bar keeps its
 * own selection.
 */

/** A dot on Saved and a number on Bag, where the bar has those destinations. */
private fun NavigationBarView.showBadges(@IdRes saved: Int, @IdRes bag: Int) {
    if (menu.findItem(saved) != null) getOrCreateBadge(saved)
    if (menu.findItem(bag) != null) getOrCreateBadge(bag).number = 3
}

/** NAV-06: the chips give the first bar a menu of three, four or five destinations. */
internal fun setUpNavigationBars(row: ViewsCatNav06Binding, state: Bundle) {
    val menus = intArrayOf(R.menu.views_cat_nav_06_3, R.menu.views_cat_nav_06_4, R.menu.views_cat_nav_06_5)
    val bar = row.nav06Bar
    row.nav06Count.choices(selected = state.getInt(KEY_BAR_COUNT, 2)) { choice ->
        state.putInt(KEY_BAR_COUNT, choice)
        if (bar.menu.size() != choice + 3) {
            val selected = bar.selectedItemId
            bar.menu.clear()
            bar.inflateMenu(menus[choice])
            // The selection stays where it was, unless that destination is gone.
            if (bar.menu.findItem(selected) != null) bar.selectedItemId = selected
        }
        bar.showBadges(saved = R.id.nav_06_saved, bag = R.id.nav_06_bag)
    }
    row.nav06Selected.showBadges(saved = R.id.nav_06_selected_saved, bag = R.id.nav_06_selected_bag)
    row.nav06Unlabeled.showBadges(saved = R.id.nav_06_unlabeled_saved, bag = R.id.nav_06_unlabeled_bag)
}

/** NAV-08: the page beside the rail names the chosen destination. */
internal fun setUpRail(row: ViewsCatNav08Binding, state: Bundle) {
    row.nav08Rail.showBadges(saved = R.id.nav_08_saved, bag = R.id.nav_08_bag)
    row.nav08Rail.keepDestination(state, KEY_RAIL) { row.nav08Content.text = it }
}

/**
 * NAV-09: the rail that expands in place, and the same rail as the drawer of a DrawerLayout,
 * which is how a rail opens over the page.
 */
internal fun Fragment.setUpExpandingRail(row: ViewsCatNav09Binding, state: Bundle) {
    val rail = row.nav09Rail
    val toggle = ViewsCatNav09HeaderBinding.bind(checkNotNull(rail.headerView)).nav09Toggle

    fun show(expanded: Boolean) {
        row.nav09State.text = if (expanded) "The rail is expanded" else "The rail is collapsed"
        toggle.contentDescription = if (expanded) "Collapse the rail" else "Expand the rail"
    }
    if (state.getBoolean(KEY_RAIL_EXPANDED)) rail.expand()
    show(state.getBoolean(KEY_RAIL_EXPANDED))
    toggle.setOnClickListener {
        val expand = !state.getBoolean(KEY_RAIL_EXPANDED)
        state.putBoolean(KEY_RAIL_EXPANDED, expand)
        if (expand) rail.expand() else rail.collapse()
        show(expand)
    }
    rail.keepDestination(state, KEY_RAIL_WIDE) { row.nav09Content.text = it }

    val drawer = row.nav09Modal
    val modalRail = row.nav09ModalRail
    row.nav09OpenModal.setOnClickListener { drawer.openDrawer(GravityCompat.START) }
    ViewsCatNav09ModalHeaderBinding.bind(checkNotNull(modalRail.headerView)).nav09CloseModal
        .setOnClickListener { drawer.closeDrawer(GravityCompat.START) }
    modalRail.keepDestination(state, KEY_RAIL_MODAL) { row.nav09ModalContent.text = it }
    // The helper above set the listener that keeps the choice; a choice also closes the drawer.
    modalRail.setOnItemSelectedListener { item ->
        state.putInt(KEY_RAIL_MODAL, item.itemId)
        row.nav09ModalContent.text = item.title
        drawer.closeDrawer(GravityCompat.START)
        true
    }
    closeOnBack(drawer)
}

private const val KEY_BAR_COUNT = "nav06Count"
private const val KEY_RAIL = "nav08Destination"
private const val KEY_RAIL_EXPANDED = "nav09Expanded"
private const val KEY_RAIL_WIDE = "nav09Destination"
private const val KEY_RAIL_MODAL = "nav09ModalDestination"
