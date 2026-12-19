package io.rrmobile.demo.views.catalog.navigation

import android.os.Bundle
import android.view.MotionEvent
import android.view.View
import android.widget.ImageButton
import androidx.activity.OnBackPressedCallback
import androidx.annotation.IdRes
import androidx.appcompat.widget.Toolbar
import androidx.core.view.GravityCompat
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.children
import androidx.drawerlayout.widget.DrawerLayout
import androidx.fragment.app.Fragment
import androidx.fragment.app.commit
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.LifecycleOwner
import androidx.recyclerview.widget.RecyclerView
import com.google.android.material.navigation.NavigationBarView
import com.google.android.material.navigation.NavigationView
import com.google.android.material.tabs.TabLayout

/*
 * What the rows and the demo screens of the Navigation and app bars section share.
 */

/**
 * Stops the window insets at [view]. The bars, rails and drawers of this section stand inside
 * the page, away from the screen edges, and would otherwise each leave room for the system bars.
 */
internal fun stopWindowInsets(view: View) {
    ViewCompat.setOnApplyWindowInsetsListener(view) { _, _ -> WindowInsetsCompat.CONSUMED }
}

/**
 * Lets a list in a CoordinatorLayout keep the drags that start on it. The CoordinatorLayout
 * takes the list's nested scrolling, so the page's own scroll view hears nothing of it and
 * would take the drag for itself.
 */
internal fun RecyclerView.keepDrags() {
    addOnItemTouchListener(object : RecyclerView.SimpleOnItemTouchListener() {
        override fun onInterceptTouchEvent(rv: RecyclerView, e: MotionEvent): Boolean {
            if (e.actionMasked == MotionEvent.ACTION_DOWN) rv.parent.requestDisallowInterceptTouchEvent(true)
            return false
        }
    })
}

/** Gives the navigation button of a toolbar an ID. The toolbar makes that button itself. */
internal fun Toolbar.nameNavigationButton(@IdRes id: Int) {
    children.filterIsInstance<ImageButton>().firstOrNull()?.id = id
}

/**
 * Selects the destination kept in [state] under [key] and keeps every later choice there.
 * [onChosen] gets the chosen destination's label, once now and then at every choice.
 */
internal fun NavigationBarView.keepDestination(state: Bundle, key: String, onChosen: (CharSequence) -> Unit) {
    val kept = menu.findItem(state.getInt(key))
    if (kept != null) selectedItemId = kept.itemId
    menu.findItem(selectedItemId)?.title?.let(onChosen)
    setOnItemSelectedListener { item ->
        state.putInt(key, item.itemId)
        item.title?.let(onChosen)
        true
    }
}

/** The same for a drawer's NavigationView, whose chosen destination is its checked item. */
internal fun NavigationView.keepDestination(state: Bundle, key: String, onChosen: (CharSequence) -> Unit) {
    val kept = menu.findItem(state.getInt(key)) ?: checkedItem
    if (kept != null) {
        setCheckedItem(kept)
        kept.title?.let(onChosen)
    }
    setNavigationItemSelectedListener { item ->
        state.putInt(key, item.itemId)
        item.title?.let(onChosen)
        true
    }
}

/** Selects the tab kept in [state] under [key] and keeps every later choice there. A TabLayout does not save its own. */
internal fun TabLayout.keepSelection(state: Bundle, key: String) {
    val kept = state.getInt(key, 0)
    getTabAt(kept)?.select()
    // A row of tabs that scrolls can only show the tab once it has been laid out.
    post { setScrollPosition(selectedTabPosition, 0f, true) }
    addOnTabSelectedListener(object : TabLayout.OnTabSelectedListener {
        override fun onTabSelected(tab: TabLayout.Tab) = state.putInt(key, tab.position)
        override fun onTabUnselected(tab: TabLayout.Tab) = Unit
        override fun onTabReselected(tab: TabLayout.Tab) = Unit
    })
}

/** Makes the Back button and the back gesture close the drawer of [drawer] while it is open. */
internal fun Fragment.closeOnBack(drawer: DrawerLayout) {
    val callback = object : OnBackPressedCallback(false) {
        override fun handleOnBackPressed() = drawer.closeDrawer(GravityCompat.START)
    }
    requireActivity().onBackPressedDispatcher.addCallback(viewLifecycleOwner, callback)
    drawer.addDrawerListener(object : DrawerLayout.SimpleDrawerListener() {
        override fun onDrawerOpened(drawerView: View) {
            callback.isEnabled = true
        }

        override fun onDrawerClosed(drawerView: View) {
            callback.isEnabled = false
        }
    })
    // A drawer that comes back open with the view's saved state opens without telling its listeners.
    drawer.post { callback.isEnabled = drawer.isDrawerOpen(GravityCompat.START) }
}

/**
 * Sends the Back button and the back gesture to this fragment's own back stack first, for as
 * long as the fragment is on the screen. The fragment manager then also moves the pages with
 * the finger during a predictive back gesture, which a callback of the app's own cannot do.
 *
 * The top bar's arrow goes through the same door, so a screen that calls this gives the arrow
 * [leaveScreen] to do.
 */
internal fun Fragment.takeBackFirst() {
    lifecycle.addObserver(object : DefaultLifecycleObserver {
        override fun onStart(owner: LifecycleOwner) {
            val manager = parentFragmentManager
            if (manager.primaryNavigationFragment !== this@takeBackFirst) {
                manager.commit {
                    setReorderingAllowed(true)
                    setPrimaryNavigationFragment(this@takeBackFirst)
                }
            }
        }

        override fun onStop(owner: LifecycleOwner) = giveBackAway()
    })
}

/** Undoes [takeBackFirst], unless the activity is on its way out and will bring the fragment back as it is. */
private fun Fragment.giveBackAway(now: Boolean = false) {
    val manager = parentFragmentManager
    if (manager.isStateSaved || manager.isDestroyed || manager.primaryNavigationFragment !== this) return
    val transaction = manager.beginTransaction().setReorderingAllowed(true).setPrimaryNavigationFragment(null)
    if (now) transaction.commitNow() else transaction.commit()
}

/**
 * Leaves a screen that called [takeBackFirst] in one step, whatever is on its own back stack.
 * The fragment manager decides where a Back goes when it is asked, so the screen has to have
 * given Back away by then, not a moment later.
 */
internal fun Fragment.leaveScreen(back: () -> Unit) {
    giveBackAway(now = true)
    back()
}
