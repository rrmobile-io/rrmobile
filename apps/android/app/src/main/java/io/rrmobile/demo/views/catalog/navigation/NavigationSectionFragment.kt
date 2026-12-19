package io.rrmobile.demo.views.catalog.navigation

import android.app.Activity
import android.content.Intent
import android.os.Bundle
import android.view.View
import androidx.activity.result.contract.ActivityResultContracts
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatNavBinding
import io.rrmobile.demo.databinding.ViewsCatalogSectionBinding
import io.rrmobile.demo.views.catalog.components.SectionFragment

/**
 * Catalog section NAV of the Views side: app bars, navigation bars, rails, drawers, tabs,
 * toolbars, and the ways to move between screens. Rows NAV-01 to NAV-21 are those of the Compose
 * catalog; NAV-V01 to NAV-V04 show what only Views have.
 *
 * Each row has a layout of its own (views_cat_nav_01 and so on). What the rows do is spread over
 * the files of this package: NavAppBarRows.kt (NAV-03 to NAV-05), NavBarRows.kt (NAV-06 to
 * NAV-09), NavDrawerRows.kt (NAV-10 to NAV-12), NavTabRows.kt (NAV-13 to NAV-15),
 * NavToolbarRows.kt (NAV-16, NAV-V02 to NAV-V04) and NavTransitions.kt (NAV-20). Three rows open
 * a screen of their own: NavAdaptiveFragment (NAV-17), NavPanesFragment (NAV-18) and
 * NavFragmentsDemoFragment (NAV-19). NAV-21, NAV-V01 and the last sample of NAV-15 open
 * ViewsSecondActivity.
 */
class NavigationSectionFragment : SectionFragment(
    title = "Navigation and app bars",
    route = "navigation",
    content = R.layout.views_cat_nav,
) {

    /**
     * What the rows keep while the section's view is away and when the activity is made again:
     * the chosen chips, tabs and destinations, and the result lines.
     */
    private var state = Bundle()

    private var binding: ViewsCatNavBinding? = null

    private val secondActivity = registerForActivityResult(ActivityResultContracts.StartActivityForResult()) { result ->
        state.putInt(KEY_VISITS, state.getInt(KEY_VISITS) + 1)
        // The activity's own buttons report RESULT_OK; the Back button and the back gesture do not.
        state.putBoolean(KEY_CLOSED_BY_BUTTON, result.resultCode == Activity.RESULT_OK)
        showVisits()
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        savedInstanceState?.getBundle(KEY_STATE)?.let { state = it }
        // The pages of NAV-20 are on this fragment's back stack.
        takeBackFirst()
    }

    override fun onSectionCreated(content: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatNavBinding.bind(content)
        this.binding = binding
        stopWindowInsets(content)
        ViewsCatalogSectionBinding.bind(requireView()).topBar.viewsToolbar
            .setNavigationOnClickListener { leaveScreen(navigator::back) }

        setUpScrollFlags(binding.nav03, state)
        setUpOverflow(binding.nav04, state)
        setUpBottomBars(binding.nav05, state)
        setUpNavigationBars(binding.nav06, state)
        setUpRail(binding.nav08, state)
        setUpExpandingRail(binding.nav09, state)
        setUpModalDrawer(binding.nav10, state)
        setUpPushingDrawer(binding.nav11, state)
        setUpPermanentDrawer(binding.nav12, state)
        setUpFixedTabs(binding.nav13, state)
        setUpScrollingTabs(binding.nav14, state)
        setUpOldTabs(binding.nav15, state)
        setUpFloatingToolbars(binding.nav16, state)
        binding.nav17.nav17Open.setOnClickListener { navigator.open(NavAdaptiveFragment()) }
        binding.nav18.nav18Open.setOnClickListener { navigator.open(NavPanesFragment()) }
        binding.nav19.nav19OpenFragments.setOnClickListener { navigator.open(NavFragmentsDemoFragment()) }
        setUpTransitions(binding.nav20, state)
        binding.nav21.nav21Open.setOnClickListener { openSecondActivity(ViewsSecondActivity.MODE_PLAIN) }
        binding.nav21.nav21OpenFade.setOnClickListener { openSecondActivity(ViewsSecondActivity.MODE_PLAIN, fade = true) }
        showVisits()
        binding.navV01.navV01Open.setOnClickListener { openSecondActivity(ViewsSecondActivity.MODE_ACTION_BAR) }
        setUpBarMenu(binding.navV02, state)
        setUpActionModes(binding.navV03, state)
        setUpToolbars(binding.navV04, state)
    }

    override fun onDestroyView() {
        super.onDestroyView()
        binding = null
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        // A copy: the rows go on changing the bundle they were given.
        outState.putBundle(KEY_STATE, Bundle(state))
    }

    /** Starts ViewsSecondActivity showing one of its demos. Only NAV-21 counts its visits. */
    internal fun openSecondActivity(mode: String, fade: Boolean = false) {
        val intent = Intent(requireContext(), ViewsSecondActivity::class.java)
            .putExtra(ViewsSecondActivity.EXTRA_MODE, mode)
            .putExtra(ViewsSecondActivity.EXTRA_FADE, fade)
        if (mode == ViewsSecondActivity.MODE_PLAIN) secondActivity.launch(intent) else startActivity(intent)
    }

    /** NAV-21: how often the second activity was opened, and how it was closed last. */
    private fun showVisits() {
        val visits = state.getInt(KEY_VISITS)
        val lastClose = if (state.getBoolean(KEY_CLOSED_BY_BUTTON)) "its Close button" else "the back gesture"
        binding?.nav21?.nav21Result?.text = when (visits) {
            0 -> "Not opened yet."
            1 -> "Opened and closed once. Closed with $lastClose."
            else -> "Opened and closed $visits times. Last closed with $lastClose."
        }
    }

    private companion object {
        const val KEY_STATE = "nav"
        const val KEY_VISITS = "nav21Visits"
        const val KEY_CLOSED_BY_BUTTON = "nav21ClosedByButton"
    }
}
