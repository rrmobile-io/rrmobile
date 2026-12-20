package io.rrmobile.demo.views.catalog.navigation

import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.fragment.app.Fragment
import androidx.recyclerview.widget.RecyclerView
import androidx.viewpager.widget.PagerAdapter
import com.google.android.material.tabs.TabLayoutMediator
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatNav13Binding
import io.rrmobile.demo.databinding.ViewsCatNav13PageBinding
import io.rrmobile.demo.databinding.ViewsCatNav14Binding
import io.rrmobile.demo.databinding.ViewsCatNav15Binding

/*
 * Rows NAV-13 to NAV-15: tabs, the Material ones and the ones older apps have.
 */

/** A tab of the shop: its label, its icon and the ID its view gets in the primary and the secondary row. */
private class ShopTab(val label: String, val icon: Int, val primaryId: Int, val secondaryId: Int)

private val ShopTabs = listOf(
    ShopTab("Women", R.drawable.ic_favorite, R.id.nav_13_primary_women, R.id.nav_13_secondary_women),
    ShopTab("Men", R.drawable.ic_star, R.id.nav_13_primary_men, R.id.nav_13_secondary_men),
    ShopTab("Sale", R.drawable.ic_local_offer, R.id.nav_13_primary_sale, R.id.nav_13_secondary_sale),
)

private fun ViewsCatNav13PageBinding.show(position: Int) {
    navTabPage.text = "The ${ShopTabs[position].label} page"
    navTabPage.tone = position
}

/** The three pages of a ViewPager2: one block each. */
private class TabPagesAdapter : RecyclerView.Adapter<TabPagesAdapter.Holder>() {

    class Holder(val binding: ViewsCatNav13PageBinding) : RecyclerView.ViewHolder(binding.root)

    override fun getItemCount(): Int = ShopTabs.size

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder =
        Holder(ViewsCatNav13PageBinding.inflate(LayoutInflater.from(parent.context), parent, false))

    override fun onBindViewHolder(holder: Holder, position: Int) = holder.binding.show(position)
}

/** The same pages for the old ViewPager, which asks for views, not view holders. */
private class OldTabPagesAdapter : PagerAdapter() {

    override fun getCount(): Int = ShopTabs.size

    override fun getPageTitle(position: Int): CharSequence = ShopTabs[position].label

    override fun isViewFromObject(view: View, item: Any): Boolean = view === item

    override fun instantiateItem(container: ViewGroup, position: Int): Any {
        val binding = ViewsCatNav13PageBinding.inflate(LayoutInflater.from(container.context), container, false)
        binding.show(position)
        container.addView(binding.root)
        return binding.root
    }

    override fun destroyItem(container: ViewGroup, position: Int, item: Any) = container.removeView(item as View)
}

/**
 * NAV-13: the primary tabs get their tabs from the pager through a TabLayoutMediator. The
 * secondary tabs come from the TabItems of the layout.
 */
internal fun setUpFixedTabs(row: ViewsCatNav13Binding, state: Bundle) {
    row.nav13Pager.adapter = TabPagesAdapter()
    TabLayoutMediator(row.nav13Primary, row.nav13Pager) { tab, position ->
        val shopTab = ShopTabs[position]
        tab.setText(shopTab.label)
        tab.setIcon(shopTab.icon)
        tab.setId(shopTab.primaryId)
    }.attach()
    row.nav13Primary.getTabAt(2)?.orCreateBadge?.number = 3

    ShopTabs.forEachIndexed { position, shopTab -> row.nav13Secondary.getTabAt(position)?.setId(shopTab.secondaryId) }
    row.nav13Secondary.keepSelection(state, KEY_SECONDARY)
}

/** NAV-14: nothing but the selected tabs to keep. */
internal fun setUpScrollingTabs(row: ViewsCatNav14Binding, state: Bundle) {
    row.nav14Primary.keepSelection(state, KEY_SCROLLING_PRIMARY)
    row.nav14Secondary.keepSelection(state, KEY_SCROLLING_SECONDARY)
}

/**
 * NAV-15: the tabs of older apps. TabHost and FragmentTabHost are deprecated; they are here on
 * purpose, because apps in the wild still use them.
 */
@Suppress("DEPRECATION")
internal fun NavigationSectionFragment.setUpOldTabs(row: ViewsCatNav15Binding, state: Bundle) {
    val tabHost = row.nav15TabHost
    tabHost.setup()
    val contents = intArrayOf(R.id.nav_15_tab_host_women, R.id.nav_15_tab_host_men, R.id.nav_15_tab_host_sale)
    ShopTabs.forEachIndexed { position, shopTab ->
        tabHost.addTab(tabHost.newTabSpec(shopTab.label).setIndicator(shopTab.label).setContent(contents[position]))
    }
    tabHost.setCurrentTabByTag(state.getString(KEY_TAB_HOST, ShopTabs[0].label))
    tabHost.setOnTabChangedListener { tag -> state.putString(KEY_TAB_HOST, tag) }

    val fragmentTabHost = row.nav15FragmentTabHost.root
    fragmentTabHost.setup(requireContext(), childFragmentManager, R.id.nav_15_fragment_tab_content)
    ShopTabs.forEachIndexed { position, shopTab ->
        fragmentTabHost.addTab(
            fragmentTabHost.newTabSpec(shopTab.label).setIndicator(shopTab.label),
            NavTabPageFragment::class.java,
            Bundle().apply { putInt(NavTabPageFragment.ARG_POSITION, position) },
        )
    }
    fragmentTabHost.setCurrentTabByTag(state.getString(KEY_FRAGMENT_TAB_HOST, ShopTabs[0].label))
    fragmentTabHost.setOnTabChangedListener { tag -> state.putString(KEY_FRAGMENT_TAB_HOST, tag) }

    row.nav15Pager.adapter = OldTabPagesAdapter()
    row.nav15Tabs.setupWithViewPager(row.nav15Pager)

    row.nav15OpenActionBarTabs.setOnClickListener { openSecondActivity(ViewsSecondActivity.MODE_ACTION_BAR_TABS) }
}

/** NAV-15: the page of one tab of the FragmentTabHost. */
class NavTabPageFragment : Fragment(R.layout.views_cat_nav_13_page) {

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        ViewsCatNav13PageBinding.bind(view).show(requireArguments().getInt(ARG_POSITION))
    }

    companion object {
        const val ARG_POSITION = "position"
    }
}

private const val KEY_SECONDARY = "nav13Secondary"
private const val KEY_SCROLLING_PRIMARY = "nav14Primary"
private const val KEY_SCROLLING_SECONDARY = "nav14Secondary"
private const val KEY_TAB_HOST = "nav15TabHost"
private const val KEY_FRAGMENT_TAB_HOST = "nav15FragmentTabHost"
