package io.rrmobile.demo.views.catalog.theme

import android.os.Bundle
import android.view.View
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatThmBinding
import io.rrmobile.demo.settings.AppSettings
import io.rrmobile.demo.settings.AppSettingsHolder
import io.rrmobile.demo.views.ViewsBaseActivity
import io.rrmobile.demo.views.catalog.components.SectionFragment

/**
 * Catalog section THM of the Views catalog: theme and conditions. Rows THM-01 to THM-07 show what
 * the same rows of the Compose catalog show; rows THM-V01 to THM-V03 show what only Views have:
 * a theme for one view, where a view's look comes from, and resource qualifiers.
 *
 * These are not elements: they change how every element renders. The switches of THM-01 to
 * THM-04 are the settings of the settings sheet, so a change here reaches every screen of the
 * app. A View activity takes a new setting by being made again, and the section comes back where
 * it was. Those switches do not save their own state: they always show the settings.
 *
 * What a row shows is written in its layout, views_cat_thm_01.xml and so on.
 */
class ThemeSectionFragment : SectionFragment(title = "Theme and conditions", route = "theme", content = R.layout.views_cat_thm) {

    private var conditions: ThemeConditions? = null

    // What THM-06 and THM-07 saved when the view went while the fragment stayed.
    private var kept: Bundle? = null

    override fun onSectionCreated(content: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatThmBinding.bind(content)
        val settings = AppSettingsHolder.state.settings
        ThemeSettingRows.bind(binding, settings, ::change)
        conditions = ThemeConditions(this, binding, savedInstanceState ?: kept)
        ThemeSourceRows.bind(binding)
    }

    override fun onResume() {
        super.onResume()
        conditions?.showWindow()
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        val conditions = conditions
        if (conditions != null) conditions.save(outState) else kept?.let(outState::putAll)
    }

    override fun onDestroyView() {
        kept = Bundle().also { conditions?.save(it) }
        conditions?.destroyView()
        conditions = null
        super.onDestroyView()
    }

    override fun onDestroy() {
        // THM-05 holds the orientation until the page is left. A rotation makes the page again
        // and keeps it held.
        val activity = activity
        if (activity != null && !activity.isChangingConfigurations) ThemeConditions.releaseOrientation(activity)
        super.onDestroy()
    }

    /** Changes the app's settings as the settings sheet does: the activity is made again. */
    private fun change(update: (AppSettings) -> AppSettings) {
        val state = AppSettingsHolder.state
        val next = update(state.settings)
        if (next == state.settings) return
        state.settings = next
        (activity as? ViewsBaseActivity)?.settingsChanged()
    }
}
