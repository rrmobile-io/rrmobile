package io.rrmobile.demo.views

import android.app.Activity
import android.content.Intent
import io.rrmobile.demo.catalog.CatalogSections
import io.rrmobile.demo.navigation.Routes
import io.rrmobile.demo.views.catalog.ViewsCatalogActivity
import io.rrmobile.demo.views.shop.ViewsShopActivity

/**
 * Opens a screen of the Views side straight from the launch intent, for testing: the Views
 * activities are not exported, so `adb` cannot start them itself.
 *
 * ```
 * adb shell am start -n io.rrmobile.demo/.MainActivity --es rrmobileOpen views/catalog/TXT
 * ```
 *
 * The value is one of:
 * - `views/shop`: the shop, at its log-in screen;
 * - `views/shop/` and a screen: the shop with the demo customer signed in, at `home`, `listing`,
 *   `listing/shoes` (a category), `details/7` (a product number), `search`, `photo-search`, `bag`,
 *   `checkout`, `profile` or `store-locator`; or, signed out, at `sign-up` or `forgot-password`;
 * - `views/catalog`: the section list;
 * - `views/catalog/` and a section code, such as `TXT`;
 * - `compose/catalog`, or `compose/catalog/` and a section code: the same in the Compose catalog.
 *
 * Any other value is ignored.
 */
object ViewsLink {
    const val EXTRA = "rrmobileOpen"

    /** Extra of [ViewsCatalogActivity]: the code of the section to open, such as "TXT". */
    const val EXTRA_SECTION = "section"

    /** Extra of [ViewsShopActivity]: the screen to open, such as "details/7". */
    const val EXTRA_SCREEN = "screen"

    private val SECTION = Regex("[A-Z]{3}")
    private val SCREEN = Regex("[a-z-]+(/[a-z0-9-]+)?")

    /** The route of the Compose catalog screen the launch intent names, or null when it names none. */
    fun composeRoute(intent: Intent?): String? {
        val value = intent?.getStringExtra(EXTRA) ?: return null
        if (value == "compose/catalog") return Routes.Catalog
        val code = value.removePrefix("compose/catalog/")
        if (code == value || !SECTION.matches(code)) return null
        return CatalogSections.firstOrNull { it.code == code }?.route
    }

    /** Starts the screen the launch intent of [activity] names. Returns true when it named one. */
    fun open(activity: Activity, intent: Intent?): Boolean {
        val value = intent?.getStringExtra(EXTRA) ?: return false
        when {
            value == "views/shop" -> activity.startActivity(Intent(activity, ViewsShopActivity::class.java))
            value.startsWith("views/shop/") -> {
                val screen = value.removePrefix("views/shop/")
                if (!SCREEN.matches(screen)) return false
                activity.startActivity(
                    Intent(activity, ViewsShopActivity::class.java).putExtra(EXTRA_SCREEN, screen),
                )
            }
            value == "views/catalog" -> activity.startActivity(Intent(activity, ViewsCatalogActivity::class.java))
            value.startsWith("views/catalog/") -> {
                val code = value.removePrefix("views/catalog/")
                if (!SECTION.matches(code)) return false
                activity.startActivity(
                    Intent(activity, ViewsCatalogActivity::class.java).putExtra(EXTRA_SECTION, code),
                )
            }
            else -> return false
        }
        return true
    }
}
