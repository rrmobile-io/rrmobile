package io.rrmobile.demo.views.shop

import android.os.Bundle
import androidx.fragment.app.FragmentManager
import androidx.fragment.app.FragmentTransaction
import androidx.fragment.app.commit
import io.rrmobile.demo.R
import io.rrmobile.demo.shop.ShopTab
import io.rrmobile.demo.shop.data.ShopData
import io.rrmobile.demo.views.ViewsBaseActivity
import io.rrmobile.demo.views.ViewsLink
import io.rrmobile.demo.views.shop.bag.BagFragment
import io.rrmobile.demo.views.shop.home.ShopHomeFragment

/**
 * The shop built with Views: one activity, a fragment per screen, XML layouts and Material
 * Components. It shows the same screens with the same fake data as the Compose shop.
 *
 * Navigation is plain fragment transactions. The first screen has no back stack entry, so the
 * system's back on it closes the activity, which leaves the shop.
 */
class ViewsShopActivity : ViewsBaseActivity(), ShopNavigator {

    override val screenOwner: String get() = OWNER

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.views_host)
        if (savedInstanceState == null) {
            val screen = intent.getStringExtra(ViewsLink.EXTRA_SCREEN)
            if (screen == null || !openLinked(screen)) setRoot(ShopScreen.Login)
        }
    }

    /**
     * Opens the screen a test named in the launch intent ([ViewsLink]). Screens behind the
     * log-in open with the demo customer signed in and home under them. Returns false for a
     * name it does not know.
     */
    private fun openLinked(screen: String): Boolean {
        val name = screen.substringBefore('/')
        val argument = screen.substringAfter('/', "").ifEmpty { null }
        if (name == "sign-up" || name == "forgot-password") {
            setRoot(ShopScreen.Login)
            open(if (name == "sign-up") ShopScreen.SignUp else ShopScreen.ForgotPassword)
            return true
        }
        val target: ShopScreen? = when (name) {
            "home" -> null
            "listing" -> ShopScreen.Listing(argument?.takeIf { id -> ShopData.categories.any { it.id == id } })
            "details" -> ShopScreen.Details(
                argument?.toIntOrNull()?.takeIf { number -> ShopData.products.any { it.number == number } } ?: 1,
                "link",
            )
            "photo-search" -> ShopScreen.PhotoSearch
            "checkout" -> ShopScreen.Checkout
            "store-locator" -> ShopScreen.StoreLocator(choosing = argument == "choosing")
            "search", "bag", "profile" -> null
            else -> return false
        }
        enter(signedIn = true)
        when (name) {
            "search" -> showTab(ShopTab.Search)
            "bag" -> showTab(ShopTab.Bag)
            "profile" -> showTab(ShopTab.Profile)
        }
        if (target != null) open(target)
        return true
    }

    override fun open(screen: ShopScreen) {
        supportFragmentManager.commit {
            setReorderingAllowed(true)
            setTransition(FragmentTransaction.TRANSIT_FRAGMENT_FADE)
            replace(R.id.views_host, screen.newFragment())
            addToBackStack(null)
        }
    }

    override fun back() {
        if (supportFragmentManager.backStackEntryCount > 0) supportFragmentManager.popBackStack() else finish()
    }

    override fun enter(signedIn: Boolean) {
        store().signedIn = signedIn
        setRoot(ShopScreen.Home)
    }

    override fun logOut() {
        store().signedIn = false
        setRoot(ShopScreen.Login)
    }

    override fun showTab(tab: ShopTab, expandSearch: Boolean) {
        val fragments = supportFragmentManager
        // A transaction made a moment ago, such as the one that put home first, runs now.
        fragments.executePendingTransactions()
        if (fragments.findFragmentByTag(ROOT_TAG) !is ShopHomeFragment) return
        val entries = fragments.backStackEntryCount
        if (tab == ShopTab.Home) {
            if (entries > 0) fragments.popBackStack(null, FragmentManager.POP_BACK_STACK_INCLUSIVE)
            return
        }
        val name = "tab-" + tab.name
        if (entries == 1 && fragments.getBackStackEntryAt(0).name == name) return
        val screen = when (tab) {
            ShopTab.Search -> ShopScreen.Search(expandSearch)
            ShopTab.Bag -> ShopScreen.Bag
            else -> ShopScreen.Profile
        }
        if (entries > 0) fragments.popBackStack(null, FragmentManager.POP_BACK_STACK_INCLUSIVE)
        fragments.commit {
            setReorderingAllowed(true)
            setTransition(FragmentTransaction.TRANSIT_FRAGMENT_FADE)
            replace(R.id.views_host, screen.newFragment())
            addToBackStack(name)
        }
    }

    override fun openBag() {
        if (supportFragmentManager.findFragmentById(R.id.views_host) is BagFragment) return
        open(ShopScreen.Bag)
    }

    /** Makes [screen] the shop's first screen, with nothing under it. */
    private fun setRoot(screen: ShopScreen) {
        val fragments = supportFragmentManager
        if (fragments.backStackEntryCount > 0) fragments.popBackStack(null, FragmentManager.POP_BACK_STACK_INCLUSIVE)
        fragments.commit {
            setReorderingAllowed(true)
            setTransition(FragmentTransaction.TRANSIT_FRAGMENT_FADE)
            replace(R.id.views_host, screen.newFragment(), ROOT_TAG)
        }
    }

    private fun store(): ShopStore = androidx.lifecycle.ViewModelProvider(this)[ShopStore::class.java]

    companion object {
        /** The name the shop's screen names are kept under in Recording. */
        const val OWNER = "views-shop"
        private const val ROOT_TAG = "root"
    }
}
