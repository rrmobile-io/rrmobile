package io.rrmobile.demo.views.catalog

import androidx.fragment.app.Fragment

/** How a catalog screen opens another. [ViewsCatalogActivity] is the navigator. */
interface CatalogNavigator {
    /** Opens [fragment] on top of the screen in front: a section, or a demo with a screen of its own. */
    fun open(fragment: Fragment)

    /** One screen back, or out of the catalog from the section list. */
    fun back()
}
