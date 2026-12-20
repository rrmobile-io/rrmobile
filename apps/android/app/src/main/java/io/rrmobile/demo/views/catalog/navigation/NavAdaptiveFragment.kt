package io.rrmobile.demo.views.catalog.navigation

import android.os.Bundle
import android.view.View
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatNav17BarBinding
import io.rrmobile.demo.databinding.ViewsCatNav17ContentBinding
import io.rrmobile.demo.databinding.ViewsCatNav17DrawerBinding
import io.rrmobile.demo.databinding.ViewsCatNav17RailBinding
import io.rrmobile.demo.databinding.ViewsCatNav17ScreenBinding
import io.rrmobile.demo.views.catalog.components.DemoScreenFragment
import io.rrmobile.demo.views.catalog.components.choices

/**
 * NAV-17, on a screen of its own: navigation that changes form with the width of the window.
 * Resource qualifiers pick the form: `@layout/views_cat_nav_17_suite` is a bar at the bottom,
 * a rail from 600 dp and a permanent drawer from 1240 dp. A phone only ever gets the first, so
 * the chips can force the others, which stand for the tablet widths.
 */
class NavAdaptiveFragment : DemoScreenFragment(
    title = "Adaptive navigation",
    route = "navigation/navigation-suite",
    content = R.layout.views_cat_nav_17_screen,
) {

    /** The chosen chip: 0 follows the window, 1 to 3 force a form. */
    private var choice = 0

    /** The menu item of the chosen destination. */
    private var destination = R.id.nav_17_home

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        savedInstanceState?.let {
            choice = it.getInt(KEY_CHOICE)
            destination = it.getInt(KEY_DESTINATION, R.id.nav_17_home)
        }
    }

    override fun onDemoCreated(content: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatNav17ScreenBinding.bind(content)
        stopWindowInsets(content)
        binding.nav17Forms.choices(selected = choice) {
            choice = it
            showForm(binding)
        }
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putInt(KEY_CHOICE, choice)
        outState.putInt(KEY_DESTINATION, destination)
    }

    /** Puts the layout of the form in use under the chips and ties its navigation to the page. */
    private fun showForm(binding: ViewsCatNav17ScreenBinding) {
        val fromWindow = resources.getInteger(R.integer.views_cat_nav_17_form)
        val form = if (choice == 0) fromWindow else choice - 1
        val layout = if (choice == 0) R.layout.views_cat_nav_17_suite else FORM_LAYOUTS[form]
        val scaffold = binding.nav17Scaffold
        scaffold.removeAllViews()
        val view = layoutInflater.inflate(layout, scaffold, false)
        scaffold.addView(view)

        val page: ViewsCatNav17ContentBinding
        when (form) {
            FORM_BAR -> ViewsCatNav17BarBinding.bind(view).let {
                page = it.nav17Content
                it.nav17Bar.selectedItemId = destination
                it.nav17Bar.setOnItemSelectedListener { item -> choose(item.itemId, item.title, page) }
            }
            FORM_RAIL -> ViewsCatNav17RailBinding.bind(view).let {
                page = it.nav17Content
                it.nav17Rail.selectedItemId = destination
                it.nav17Rail.setOnItemSelectedListener { item -> choose(item.itemId, item.title, page) }
            }
            else -> ViewsCatNav17DrawerBinding.bind(view).let {
                page = it.nav17Content
                it.nav17Sheet.setCheckedItem(destination)
                it.nav17Sheet.setNavigationItemSelectedListener { item ->
                    item.isChecked = true
                    choose(item.itemId, item.title, page)
                }
            }
        }
        page.nav17Destination.text = DESTINATIONS[destination]
        page.nav17Type.text = "Form in use: ${FORM_NAMES[form]}"
        val window = resources.configuration
        page.nav17Window.text = "The window is ${window.screenWidthDp} by ${window.screenHeightDp} dp. " +
            "For this size the layout picks ${FORM_NAMES[fromWindow]}."
    }

    private fun choose(item: Int, label: CharSequence?, page: ViewsCatNav17ContentBinding): Boolean {
        destination = item
        page.nav17Destination.text = label
        return true
    }

    private companion object {
        const val KEY_CHOICE = "choice"
        const val KEY_DESTINATION = "destination"

        const val FORM_BAR = 0
        const val FORM_RAIL = 1

        val FORM_LAYOUTS = intArrayOf(
            R.layout.views_cat_nav_17_bar,
            R.layout.views_cat_nav_17_rail,
            R.layout.views_cat_nav_17_drawer,
        )
        val FORM_NAMES = listOf("BottomNavigationView", "NavigationRailView", "NavigationView, always open")
        val DESTINATIONS = mapOf(
            R.id.nav_17_home to "Home",
            R.id.nav_17_search to "Search",
            R.id.nav_17_saved to "Saved",
            R.id.nav_17_bag to "Bag",
        )
    }
}
