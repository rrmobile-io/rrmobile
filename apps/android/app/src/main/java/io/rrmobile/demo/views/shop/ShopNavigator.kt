package io.rrmobile.demo.views.shop

import android.os.Bundle
import androidx.fragment.app.Fragment
import io.rrmobile.demo.shop.ShopTab
import io.rrmobile.demo.views.shop.bag.BagFragment
import io.rrmobile.demo.views.shop.checkout.CheckoutFragment
import io.rrmobile.demo.views.shop.details.ProductDetailsFragment
import io.rrmobile.demo.views.shop.forgot.ForgotPasswordFragment
import io.rrmobile.demo.views.shop.home.ShopHomeFragment
import io.rrmobile.demo.views.shop.listing.ProductListingFragment
import io.rrmobile.demo.views.shop.login.LoginFragment
import io.rrmobile.demo.views.shop.profile.ProfileFragment
import io.rrmobile.demo.views.shop.search.PhotoSearchFragment
import io.rrmobile.demo.views.shop.search.SearchFragment
import io.rrmobile.demo.views.shop.signup.SignUpFragment
import io.rrmobile.demo.views.shop.stores.StoreLocatorFragment

/**
 * The shop's screens on the Views side: the same twelve as the Compose shop's ShopKey. Each is a
 * fragment; what a screen is opened with travels in the fragment's arguments ([ShopArgs]).
 */
sealed interface ShopScreen {
    data object Login : ShopScreen
    data object SignUp : ShopScreen
    data object ForgotPassword : ShopScreen
    data object Home : ShopScreen

    /** All products when [categoryId] is null. */
    data class Listing(val categoryId: String? = null) : ShopScreen

    /** [from] names the image the user tapped, such as "home-grid". */
    data class Details(val productNumber: Int, val from: String) : ShopScreen

    /** [expand] opens the search view right away, as the search button on the home screen does. */
    data class Search(val expand: Boolean = false) : ShopScreen
    data object PhotoSearch : ShopScreen
    data object Bag : ShopScreen
    data object Checkout : ShopScreen
    data object Profile : ShopScreen

    /** [choosing] is true when the checkout asks for a pick-up store. */
    data class StoreLocator(val choosing: Boolean = false) : ShopScreen

    /** The fragment that shows this screen, with its arguments. */
    fun newFragment(): Fragment = when (this) {
        Login -> LoginFragment()
        SignUp -> SignUpFragment()
        ForgotPassword -> ForgotPasswordFragment()
        Home -> ShopHomeFragment()
        is Listing -> ProductListingFragment().withArguments { putString(ShopArgs.CATEGORY_ID, categoryId) }
        is Details -> ProductDetailsFragment().withArguments {
            putInt(ShopArgs.PRODUCT_NUMBER, productNumber)
            putString(ShopArgs.FROM, from)
        }
        is Search -> SearchFragment().withArguments { putBoolean(ShopArgs.EXPAND, expand) }
        PhotoSearch -> PhotoSearchFragment()
        Bag -> BagFragment()
        Checkout -> CheckoutFragment()
        Profile -> ProfileFragment()
        is StoreLocator -> StoreLocatorFragment().withArguments { putBoolean(ShopArgs.CHOOSING, choosing) }
    }
}

/** The names of the fragment arguments a shop screen is opened with. */
object ShopArgs {
    /** String, or absent for all products: [ShopScreen.Listing.categoryId]. */
    const val CATEGORY_ID = "categoryId"

    /** Int: [ShopScreen.Details.productNumber]. */
    const val PRODUCT_NUMBER = "productNumber"

    /** String: [ShopScreen.Details.from]. */
    const val FROM = "from"

    /** Boolean: [ShopScreen.Search.expand]. */
    const val EXPAND = "expand"

    /** Boolean: [ShopScreen.StoreLocator.choosing]. */
    const val CHOOSING = "choosing"
}

private fun <F : Fragment> F.withArguments(fill: Bundle.() -> Unit): F = apply { arguments = Bundle().apply(fill) }

/**
 * How a shop screen moves to another. [ViewsShopActivity] is the navigator: it holds the
 * fragments in one container and keeps the back stack with plain fragment transactions.
 */
interface ShopNavigator {
    /** Opens [screen] on top of the one in front. */
    fun open(screen: ShopScreen)

    /** One screen back, or out of the shop from its first screen. */
    fun back()

    /** After log-in, sign-up or "continue as guest": home becomes the shop's first screen. */
    fun enter(signedIn: Boolean)

    /** Back to the log-in screen, with nothing under it. */
    fun logOut()

    /**
     * Shows a tab of the bottom bar. Tabs sit right above home: whatever was opened on top of
     * home goes, so back from any tab returns to home, and back from home leaves the shop.
     */
    fun showTab(tab: ShopTab, expandSearch: Boolean = false)

    /** Opens the bag, unless it is in front already. */
    fun openBag()
}
