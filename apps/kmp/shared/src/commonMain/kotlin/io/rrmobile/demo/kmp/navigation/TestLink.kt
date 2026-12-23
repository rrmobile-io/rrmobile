package io.rrmobile.demo.kmp.navigation

import io.rrmobile.demo.kmp.catalog.CatalogSections

/**
 * Where the app should open, named from outside: a check can start the app on one screen without
 * tapping its way there. Each target reads the name its own way (a launch extra or a link on
 * Android, a link on iOS, an argument on desktop, the address's fragment on web) and gives it here.
 *
 * Only screens of the app's own list are opened: `shop`, `catalog`, and `catalog/<CODE>` with a
 * section code such as `TXT`.
 */
data class TestLink(val openShop: Boolean = false, val openRoute: String? = null) {
    companion object {
        private val Section = Regex("[A-Z]{3}")

        /** Reads a name such as `catalog/TXT`. Anything else opens the home screen. */
        fun parse(value: String?): TestLink {
            val name = value?.trim()?.trim('/') ?: return TestLink()
            if (name == "shop") return TestLink(openShop = true)
            if (name == "catalog") return TestLink(openRoute = Routes.Catalog)
            val code = name.removePrefix("catalog/")
            if (code == name || !Section.matches(code)) return TestLink()
            return TestLink(openRoute = CatalogSections.firstOrNull { it.code == code }?.route)
        }
    }
}
