package io.rrmobile.demo.views.catalog

import android.content.Intent
import android.os.Bundle
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentTransaction
import androidx.fragment.app.commit
import io.rrmobile.demo.R
import io.rrmobile.demo.views.ViewsBaseActivity
import io.rrmobile.demo.views.ViewsLink

/**
 * The catalog built with Views: every widget of the framework, AppCompat and Material
 * Components, one section at a time. The sections are those of the Compose catalog.
 *
 * One activity holds the section list, each section and each demo that needs the whole window,
 * as fragments on a back stack.
 */
class ViewsCatalogActivity : ViewsBaseActivity(), CatalogNavigator {

    override val screenOwner: String get() = OWNER

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.views_host)
        if (savedInstanceState == null) {
            supportFragmentManager.commit {
                setReorderingAllowed(true)
                replace(R.id.views_host, CatalogListFragment())
            }
            openSection(intent)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        openSection(intent)
    }

    override fun open(fragment: Fragment) {
        supportFragmentManager.commit {
            setReorderingAllowed(true)
            setTransition(FragmentTransaction.TRANSIT_FRAGMENT_FADE)
            replace(R.id.views_host, fragment)
            addToBackStack(null)
        }
    }

    override fun back() {
        if (supportFragmentManager.backStackEntryCount > 0) supportFragmentManager.popBackStack() else finish()
    }

    /** Opens the section an intent names with [ViewsLink.EXTRA_SECTION], unless it is in front. */
    private fun openSection(intent: Intent?) {
        val code = intent?.getStringExtra(ViewsLink.EXTRA_SECTION) ?: return
        val section = ViewsCatalogSections.firstOrNull { it.code == code } ?: return
        val fragment = section.create()
        val front = supportFragmentManager.findFragmentById(R.id.views_host)
        if (front != null && front::class == fragment::class) return
        open(fragment)
    }

    companion object {
        /** The name the catalog's screen names are kept under in Recording. */
        const val OWNER = "views-catalog"
    }
}
