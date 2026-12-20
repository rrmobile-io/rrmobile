package io.rrmobile.demo.views.catalog.navigation

import android.net.Uri
import android.os.Bundle
import android.view.View
import androidx.fragment.app.FragmentManager
import androidx.fragment.app.commit
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatNav19ScreenBinding
import io.rrmobile.demo.databinding.ViewsCatalogDemoScreenBinding
import io.rrmobile.demo.sdk.Recording
import io.rrmobile.demo.views.catalog.ViewsCatalogActivity
import io.rrmobile.demo.views.catalog.components.DemoScreenFragment

/**
 * NAV-19, on a screen of its own: a small app that moves between screens with fragments alone,
 * the way an app without the Navigation library does it. It is the same app as the two of the
 * Compose catalog: three tabs with a back stack each, and pages that push, pop and replace,
 * enter and leave a nested flow, and open a deep link.
 *
 * Every page is a [NavPageFragment] in this fragment's child fragment manager. The first page
 * of the Home tab is the bottom of everything and is never on the back stack. What lies over
 * it belongs to one tab at a time: the first transaction of a tab carries the tab's name, and
 * `saveBackStack` and `restoreBackStack` put the whole tab away and bring it back under that
 * name. That is what gives each tab a back stack of its own.
 */
internal class NavFragmentsDemoFragment :
    DemoScreenFragment(
        title = "Fragments",
        route = ROUTE,
        content = R.layout.views_cat_nav_19_screen,
    ),
    NavPageHost {

    /** The tab in front. */
    private var tab = TAB_HOME

    /** The tabs whose back stack is put away. */
    private val putAway = HashSet<String>()

    /** The page each tab showed last, for the page a deep link is opened over. */
    private val tops = HashMap<String, String>()

    /** Every screen change since the demo opened, oldest first. */
    private val changes = ArrayList<String>()

    /** The page in front and what the strip says is under it. */
    private var screen = PAGE_HOME
    private var under: String? = null

    /** True while a change of tab is waiting to be carried out. */
    private var switching = false

    private var binding: ViewsCatNav19ScreenBinding? = null

    private val onStackChanged = FragmentManager.OnBackStackChangedListener { stackChanged() }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        savedInstanceState?.let { state ->
            tab = state.getString(KEY_TAB, TAB_HOME)
            state.getStringArrayList(KEY_PUT_AWAY)?.let(putAway::addAll)
            state.getStringArrayList(KEY_CHANGES)?.let(changes::addAll)
            state.getBundle(KEY_TOPS)?.let { saved -> saved.keySet().forEach { tops[it] = saved.getString(it, "") } }
        }
        // The pages are on this fragment's back stack.
        takeBackFirst()
        if (savedInstanceState == null) {
            childFragmentManager.commit {
                setReorderingAllowed(true)
                replace(R.id.nav_19_host, NavPageFragment.create(PAGE_HOME, under = null))
            }
        }
    }

    override fun onDemoCreated(content: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatNav19ScreenBinding.bind(content)
        this.binding = binding
        stopWindowInsets(content)
        ViewsCatalogDemoScreenBinding.bind(requireView()).topBar.viewsToolbar
            .setNavigationOnClickListener { leaveScreen(navigator::back) }

        binding.nav19Tabs.selectedItemId = TAB_ITEMS.getValue(tab)
        binding.nav19Tabs.setOnItemSelectedListener { item ->
            switchTo(TAB_ITEMS.entries.first { it.value == item.itemId }.key)
            true
        }
        childFragmentManager.addOnBackStackChangedListener(onStackChanged)
        showStrip()
    }

    override fun onDestroyView() {
        super.onDestroyView()
        childFragmentManager.removeOnBackStackChangedListener(onStackChanged)
        binding = null
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putString(KEY_TAB, tab)
        outState.putStringArrayList(KEY_PUT_AWAY, ArrayList(putAway))
        outState.putStringArrayList(KEY_CHANGES, ArrayList(changes))
        outState.putBundle(KEY_TOPS, Bundle().apply { tops.forEach { (key, value) -> putString(key, value) } })
    }

    // What a page asks for.

    override fun move(action: PageAction, from: NavPageFragment) {
        val manager = childFragmentManager
        when (action.move) {
            Move.Push -> push(checkNotNull(action.target), under = from.route)
            Move.Nested -> manager.commit {
                setReorderingAllowed(true)
                val flow = NavFlowFragment.create(under = from.route)
                replace(R.id.nav_19_host, flow)
                // Back goes to the flow's own steps first, for as long as the flow is in front.
                setPrimaryNavigationFragment(flow)
                addToBackStack(entryName())
            }
            Move.Replace -> {
                // The new page takes the place of this one: this one goes, and the new one
                // comes in under the same name, over the same page.
                val name = manager.getBackStackEntryAt(manager.backStackEntryCount - 1).name
                manager.popBackStack()
                push(checkNotNull(action.target), under = from.under, name = name)
            }
            // With the flow in front this pops one of the flow's steps, and the flow itself at its first step.
            Move.Pop -> manager.popBackStack()
            // The flow is the entry on top. Popping it by its number takes all its steps at once.
            Move.Leave -> manager.popBackStack(
                manager.getBackStackEntryAt(manager.backStackEntryCount - 1).id,
                FragmentManager.POP_BACK_STACK_INCLUSIVE,
            )
            Move.DeepLink -> openDeepLink(Uri.parse(DEEP_LINK))
        }
    }

    override fun shown(route: String, under: String?) {
        screen = route
        this.under = under
        tops[tab] = route
        if (changes.lastOrNull() != route) changes += route
        // The name the recorder gets: the fragment manager shows a new screen without telling anyone.
        Recording.screen("views/catalog/$ROUTE/$route", ViewsCatalogActivity.OWNER)
        showStrip()
    }

    // Moving.

    /** The name a new back stack entry gets: the tab's name if it is the tab's first, so the tab can be put away by it. */
    private fun entryName(): String? = if (childFragmentManager.backStackEntryCount == 0) tab else null

    private fun push(route: String, under: String?, name: String? = entryName()) {
        childFragmentManager.commit {
            setReorderingAllowed(true)
            replace(R.id.nav_19_host, NavPageFragment.create(route, under))
            addToBackStack(name)
        }
    }

    /** Puts the back stack of the tab in front away, and brings back the one of [target], or starts it. */
    private fun switchTo(target: String) {
        if (target == tab) return
        val manager = childFragmentManager
        switching = true
        if (manager.backStackEntryCount > 0) {
            manager.saveBackStack(tab)
            putAway += tab
        }
        tab = target
        // A deep link changes the tab without a tap on the bar.
        binding?.nav19Tabs?.let { bar ->
            val item = TAB_ITEMS.getValue(target)
            if (bar.selectedItemId != item) bar.selectedItemId = item
        }
        if (putAway.remove(target)) {
            manager.restoreBackStack(target)
        } else if (target != TAB_HOME) {
            // The first page of a tab goes over the Home page, so Back from it leads home.
            push(TAB_PAGES.getValue(target), under = "the Home tab", name = target)
        }
        // The fragment manager does all of this a moment later, in this order.
        manager.beginTransaction().runOnCommit {
            switching = false
            stackChanged()
        }.commit()
    }

    /**
     * The back stack changed. If Back took the last page of a tab away, the Home tab is in
     * front again, with the pages it had.
     *
     * The look at the back stack waits a moment: while a Back is being carried out the
     * fragment manager still counts the entry that is on its way out.
     */
    private fun stackChanged() {
        view?.post {
            if (switching || view == null || tab == TAB_HOME) return@post
            if (childFragmentManager.backStackEntryCount > 0) return@post
            tab = TAB_HOME
            binding?.nav19Tabs?.selectedItemId = TAB_ITEMS.getValue(TAB_HOME)
            if (putAway.remove(TAB_HOME)) childFragmentManager.restoreBackStack(TAB_HOME)
        }
    }

    /**
     * Opens the page a link names. There is one pattern, `rrmobile://demo/orders/{number}`, and
     * it belongs to the Profile tab, so that tab comes to the front first. No app outside this
     * one can send the link: the manifest declares no filter for it.
     */
    private fun openDeepLink(link: Uri) {
        val segments = link.pathSegments
        val number = segments.getOrNull(1)?.toIntOrNull()
        if (link.scheme != "rrmobile" || link.host != "demo" || segments.size != 2 || segments[0] != "orders" || number == null) return
        val over = tops[TAB_PROFILE] ?: TAB_PAGES.getValue(TAB_PROFILE)
        switchTo(TAB_PROFILE)
        push("profile/orders/$number", under = over, name = null)
    }

    private fun showStrip() {
        val binding = binding ?: return
        binding.nav19Screen.text = "Screen: $screen"
        binding.nav19Recorder.text = "Recorder: views/catalog/$ROUTE/$screen"
        binding.nav19Under.text = under?.let { "Under it: $it" } ?: "Nothing under it"
        binding.nav19Changes.text = "Screen changes: ${changes.size}. Latest: ${changes.takeLast(3).joinToString(" → ")}"
    }

    private companion object {
        const val ROUTE = "navigation/fragments"

        const val KEY_TAB = "tab"
        const val KEY_PUT_AWAY = "putAway"
        const val KEY_CHANGES = "changes"
        const val KEY_TOPS = "tops"

        const val TAB_HOME = "home"
        const val TAB_SEARCH = "search"
        const val TAB_PROFILE = "profile"

        val TAB_ITEMS = mapOf(
            TAB_HOME to R.id.nav_19_tab_home,
            TAB_SEARCH to R.id.nav_19_tab_search,
            TAB_PROFILE to R.id.nav_19_tab_profile,
        )

        /** The first page of each tab. */
        val TAB_PAGES = mapOf(TAB_HOME to PAGE_HOME, TAB_SEARCH to "search/start", TAB_PROFILE to "profile/start")
    }
}
