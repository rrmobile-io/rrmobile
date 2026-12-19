package io.rrmobile.demo.views.catalog.navigation

import android.os.Build
import android.os.Bundle
import android.view.Gravity
import android.view.Menu
import android.view.MenuItem
import android.view.View
import androidx.appcompat.app.ActionBar
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.updatePadding
import androidx.fragment.app.FragmentTransaction
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatNavActionBarBinding
import io.rrmobile.demo.databinding.ViewsCatNavActionBarTabsBinding
import io.rrmobile.demo.databinding.ViewsCatNavSecondBinding
import io.rrmobile.demo.sdk.Recording
import io.rrmobile.demo.views.ViewsBaseActivity
import io.rrmobile.demo.views.catalog.components.DemoRowsAdapter
import io.rrmobile.demo.views.ui.applyWindowInsets

/**
 * The second activity of the Views catalog. The Navigation and app bars section starts it for
 * three demos, and the intent says which one:
 *
 * - NAV-21: a screen change between activities. The activity has the app's own top bar and does
 *   nothing but close.
 * - NAV-V01: the classic action bar, the bar a window makes itself when its theme asks for one.
 * - NAV-15: the same bar with the tabs it can hold itself.
 *
 * The manifest gives the activity the app's theme, which has no action bar. For the two action
 * bar demos it swaps that theme for one that has: see [setTheme].
 */
class ViewsSecondActivity : ViewsBaseActivity() {

    override val screenOwner: String get() = "views-second"

    private val mode: String get() = intent.getStringExtra(EXTRA_MODE) ?: MODE_PLAIN
    private val fade: Boolean get() = intent.getBooleanExtra(EXTRA_FADE, false)

    /** NAV-V01: the last action used, for the line under the list. */
    private var lastAction: String? = null
    private var actionBarScreen: ViewsCatNavActionBarBinding? = null

    /**
     * The base class sets the app's theme from the settings. The action bar demos get the same
     * theme with the window's action bar in it, so everything else the settings ask for still
     * holds.
     */
    override fun setTheme(resId: Int) {
        val withActionBar = mode == MODE_ACTION_BAR || mode == MODE_ACTION_BAR_TABS
        super.setTheme(
            when {
                withActionBar && resId == R.style.Theme_RrmobileViews -> R.style.Theme_RrmobileViews_Nav_ActionBar
                withActionBar && resId == R.style.Theme_RrmobileViews_Expressive ->
                    R.style.Theme_RrmobileViews_Nav_ActionBar_Expressive
                else -> resId
            },
        )
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (fade) fadeTransitions()
        when (mode) {
            MODE_ACTION_BAR -> showActionBar(savedInstanceState)
            MODE_ACTION_BAR_TABS -> showActionBarTabs(savedInstanceState)
            else -> showPlain()
        }
    }

    override fun onResume() {
        super.onResume()
        val name = when (mode) {
            MODE_ACTION_BAR -> "action-bar"
            MODE_ACTION_BAR_TABS -> "action-bar-tabs"
            else -> "second-activity"
        }
        Recording.screen("views/catalog/navigation/$name", screenOwner)
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putString(KEY_LAST_ACTION, lastAction)
        if (mode == MODE_ACTION_BAR_TABS) outState.putInt(KEY_TAB, selectedTab())
    }

    @Suppress("DEPRECATION") // The only way before Android 14.
    override fun finish() {
        super.finish()
        if (fade && Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            overridePendingTransition(android.R.anim.fade_in, android.R.anim.fade_out)
        }
    }

    /** NAV-21: this activity comes and goes with a cross-fade in place of the system's transition. */
    @Suppress("DEPRECATION") // The only way before Android 14.
    private fun fadeTransitions() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            overrideActivityTransition(OVERRIDE_TRANSITION_OPEN, android.R.anim.fade_in, android.R.anim.fade_out)
            overrideActivityTransition(OVERRIDE_TRANSITION_CLOSE, android.R.anim.fade_in, android.R.anim.fade_out)
        } else {
            overridePendingTransition(android.R.anim.fade_in, android.R.anim.fade_out)
        }
    }

    // NAV-21

    private fun showPlain() {
        val binding = ViewsCatNavSecondBinding.inflate(layoutInflater)
        setContentView(binding.root)
        applyWindowInsets(binding.root, top = binding.nav21Bar, bottom = binding.nav21Content)
        val toolbar = binding.nav21Toolbar
        toolbar.nameNavigationButton(R.id.nav_21_close_icon)
        toolbar.setNavigationOnClickListener { close() }
        toolbar.setOnMenuItemClickListener { item ->
            if (item.itemId == R.id.views_action_settings) openSettings()
            true
        }
        binding.nav21Close.setOnClickListener { close() }
    }

    /** Closes with a result. The catalog row tells this apart from the back gesture, which reports RESULT_CANCELED. */
    private fun close() {
        setResult(RESULT_OK)
        finish()
    }

    // NAV-V01

    private fun showActionBar(savedInstanceState: Bundle?) {
        // The bar lies over the content instead of above it: a bar that hides on scroll needs that.
        supportRequestWindowFeature(WindowCompat.FEATURE_ACTION_BAR_OVERLAY)
        val binding = ViewsCatNavActionBarBinding.inflate(layoutInflater)
        setContentView(binding.root)
        actionBarScreen = binding

        val bar = checkNotNull(supportActionBar)
        bar.title = "Orders"
        bar.subtitle = "12 this year"
        bar.setDisplayHomeAsUpEnabled(true)
        bar.setDisplayShowCustomEnabled(true)
        bar.setCustomView(
            layoutInflater.inflate(R.layout.views_cat_nav_action_bar_custom, null),
            ActionBar.LayoutParams(
                ActionBar.LayoutParams.WRAP_CONTENT,
                ActionBar.LayoutParams.WRAP_CONTENT,
                Gravity.END or Gravity.CENTER_VERTICAL,
            ),
        )
        bar.isHideOnContentScrollEnabled = true

        binding.navV01List.adapter = DemoRowsAdapter()
        // The list goes under the bar, so its rows show where the bar was once it hides.
        keepClearOfBars(binding.root, top = binding.navV01List)

        lastAction = savedInstanceState?.getString(KEY_LAST_ACTION)
        lastAction?.let(::showAction)
    }

    /**
     * Pads [root] at the sides and the bottom, and [top] at the top, by the system bars. The
     * window draws edge to edge, and then it reports its action bar, and the tabs under it, as
     * part of the top inset instead of moving the content down.
     */
    private fun keepClearOfBars(root: View, top: View) {
        val topPadding = top.paddingTop
        val bottomPadding = root.paddingBottom
        val leftPadding = root.paddingLeft
        val rightPadding = root.paddingRight
        ViewCompat.setOnApplyWindowInsetsListener(root) { _, insets ->
            val bars = insets.getInsets(
                WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.displayCutout(),
            )
            root.updatePadding(
                left = leftPadding + bars.left,
                right = rightPadding + bars.right,
                bottom = bottomPadding + bars.bottom,
            )
            top.updatePadding(top = topPadding + bars.top)
            WindowInsetsCompat.CONSUMED
        }
    }

    private fun showAction(action: String) {
        lastAction = action
        actionBarScreen?.navV01Result?.text = "Last action: $action"
    }

    // NAV-15

    @Suppress("DEPRECATION") // Action bar tabs are deprecated; the demo shows them because older apps have them.
    private fun showActionBarTabs(savedInstanceState: Bundle?) {
        val binding = ViewsCatNavActionBarTabsBinding.inflate(layoutInflater)
        setContentView(binding.root)
        keepClearOfBars(binding.root, top = binding.root)

        val bar = checkNotNull(supportActionBar)
        bar.title = "Shop"
        bar.setDisplayHomeAsUpEnabled(true)
        bar.navigationMode = ActionBar.NAVIGATION_MODE_TABS
        val listener = object : ActionBar.TabListener {
            override fun onTabSelected(tab: ActionBar.Tab, transaction: FragmentTransaction) {
                binding.nav15ActionBarPage.text = "The ${tab.text} page"
                binding.nav15ActionBarPage.tone = tab.position
            }

            override fun onTabUnselected(tab: ActionBar.Tab, transaction: FragmentTransaction) = Unit
            override fun onTabReselected(tab: ActionBar.Tab, transaction: FragmentTransaction) = Unit
        }
        listOf("Women", "Men", "Sale").forEach { label ->
            bar.addTab(bar.newTab().setText(label).setTabListener(listener))
        }
        bar.setSelectedNavigationItem(savedInstanceState?.getInt(KEY_TAB) ?: 0)
    }

    @Suppress("DEPRECATION")
    private fun selectedTab(): Int = supportActionBar?.selectedNavigationIndex ?: 0

    // The options menu, which the action bar shows as its actions and its overflow.

    override fun onCreateOptionsMenu(menu: Menu): Boolean {
        when (mode) {
            MODE_ACTION_BAR -> menuInflater.inflate(R.menu.views_cat_nav_v01, menu)
            MODE_ACTION_BAR_TABS -> menuInflater.inflate(R.menu.views_top_bar, menu)
            else -> return false
        }
        return true
    }

    override fun onOptionsItemSelected(item: MenuItem): Boolean = when (item.itemId) {
        R.id.nav_v01_settings, R.id.views_action_settings -> {
            openSettings()
            true
        }
        R.id.nav_v01_search, R.id.nav_v01_share, R.id.nav_v01_help -> {
            showAction(item.title.toString())
            true
        }
        else -> super.onOptionsItemSelected(item)
    }

    /** The Up arrow of the action bar. */
    override fun onSupportNavigateUp(): Boolean {
        finish()
        return true
    }

    companion object {
        /** Which demo to show: one of the modes below. Without it the activity is the one of NAV-21. */
        const val EXTRA_MODE = "io.rrmobile.demo.views.navigation.MODE"

        /** True to come and go with a cross-fade. */
        const val EXTRA_FADE = "io.rrmobile.demo.views.navigation.FADE"

        const val MODE_PLAIN = "plain"
        const val MODE_ACTION_BAR = "action-bar"
        const val MODE_ACTION_BAR_TABS = "action-bar-tabs"

        private const val KEY_LAST_ACTION = "lastAction"
        private const val KEY_TAB = "tab"
    }
}
