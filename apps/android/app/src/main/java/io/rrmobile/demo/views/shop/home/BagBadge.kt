package io.rrmobile.demo.views.shop.home

import androidx.annotation.IdRes
import androidx.core.view.MenuItemCompat
import com.google.android.material.appbar.MaterialToolbar
import com.google.android.material.badge.BadgeDrawable
import com.google.android.material.badge.BadgeUtils
import com.google.android.material.badge.ExperimentalBadgeUtils
import io.rrmobile.demo.R
import io.rrmobile.demo.views.shop.ShopFragment
import io.rrmobile.demo.views.ui.themeColor
import com.google.android.material.R as MaterialR

/**
 * SRF-07: a number badge over the bag button of a top bar, hidden when the bag is empty.
 * [item] is the bag's menu item in [toolbar]. Call it from onViewCreated.
 */
@androidx.annotation.OptIn(markerClass = [ExperimentalBadgeUtils::class])
fun ShopFragment.showBagBadge(toolbar: MaterialToolbar, @IdRes item: Int) {
    val context = toolbar.context
    val badge = BadgeDrawable.create(context).apply {
        backgroundColor = context.themeColor(MaterialR.attr.colorTertiary)
        badgeTextColor = context.themeColor(MaterialR.attr.colorOnTertiary)
        // The badge speaks for the button: "Bag, 2 items".
        setContentDescriptionQuantityStringsResource(R.plurals.views_shop_home_bag_items)
    }
    BadgeUtils.attachBadgeDrawable(badge, toolbar, item)
    store.bag.observe(viewLifecycleOwner) {
        val count = store.bagCount
        badge.isVisible = count > 0
        if (count > 0) badge.number = count
        toolbar.menu.findItem(item)?.let { MenuItemCompat.setContentDescription(it, "Bag, $count items") }
    }
}
