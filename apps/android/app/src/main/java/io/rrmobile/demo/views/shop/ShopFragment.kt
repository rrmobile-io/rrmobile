package io.rrmobile.demo.views.shop

import androidx.annotation.LayoutRes
import androidx.fragment.app.Fragment
import androidx.fragment.app.activityViewModels
import io.rrmobile.demo.sdk.Recording

/**
 * What every screen of the Views shop extends. It gives the screen the shop's navigator and
 * store, and tells the recorder the screen's name: the recorder cannot see fragments change
 * inside one activity.
 */
abstract class ShopFragment(@LayoutRes layout: Int) : Fragment(layout) {

    /** Such as "login". The recorder gets "views/shop/login". */
    protected abstract val screenName: String

    val navigator: ShopNavigator get() = requireActivity() as ShopNavigator

    val store: ShopStore by activityViewModels()

    override fun onResume() {
        super.onResume()
        Recording.screen("views/shop/$screenName", ViewsShopActivity.OWNER)
    }
}
