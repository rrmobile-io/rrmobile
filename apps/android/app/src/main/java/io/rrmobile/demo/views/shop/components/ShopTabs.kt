package io.rrmobile.demo.views.shop.components

import com.google.android.material.bottomnavigation.BottomNavigationView
import io.rrmobile.demo.R
import io.rrmobile.demo.shop.ShopTab
import io.rrmobile.demo.views.shop.ShopFragment
import io.rrmobile.demo.views.ui.themeColor
import com.google.android.material.R as MaterialR

/**
 * NAV-06: the shop's bottom bar (`@layout/views_shop_tab_bar`), with a number badge on the bag
 * and a dot on the profile while the wishlist has something in it (SRF-07). Every tab screen
 * shows the same bar.
 */
object ShopTabs {

    /** Marks [selected] and makes the other tabs open their screens. Call it from onViewCreated. */
    fun bind(bar: BottomNavigationView, selected: ShopTab, fragment: ShopFragment) {
        bar.selectedItemId = itemOf(selected)
        bar.setOnItemSelectedListener { item ->
            val tab = ShopTab.entries.first { itemOf(it) == item.itemId }
            if (tab != selected) fragment.navigator.showTab(tab)
            // This screen keeps its own tab marked: the other tab is another screen with its own bar.
            false
        }
        val accent = bar.context.themeColor(MaterialR.attr.colorTertiary)
        val onAccent = bar.context.themeColor(MaterialR.attr.colorOnTertiary)
        val bagBadge = bar.getOrCreateBadge(R.id.shp_tab_bag).apply {
            backgroundColor = accent
            badgeTextColor = onAccent
        }
        val wishlistBadge = bar.getOrCreateBadge(R.id.shp_tab_profile).apply { backgroundColor = accent }
        fragment.store.bag.observe(fragment.viewLifecycleOwner) {
            val count = fragment.store.bagCount
            bagBadge.isVisible = count > 0
            if (count > 0) bagBadge.number = count
        }
        fragment.store.favorites.observe(fragment.viewLifecycleOwner) { favorites ->
            wishlistBadge.isVisible = favorites.isNotEmpty()
        }
    }

    private fun itemOf(tab: ShopTab): Int = when (tab) {
        ShopTab.Home -> R.id.shp_tab_home
        ShopTab.Search -> R.id.shp_tab_search
        ShopTab.Bag -> R.id.shp_tab_bag
        ShopTab.Profile -> R.id.shp_tab_profile
    }
}
