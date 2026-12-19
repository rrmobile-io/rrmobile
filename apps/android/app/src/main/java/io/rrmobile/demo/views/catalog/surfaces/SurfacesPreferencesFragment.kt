package io.rrmobile.demo.views.catalog.surfaces

import android.os.Bundle
import android.view.View
import androidx.core.content.edit
import androidx.fragment.app.commit
import androidx.preference.MultiSelectListPreference
import androidx.preference.Preference
import androidx.preference.PreferenceFragmentCompat
import androidx.preference.PreferenceGroup
import io.rrmobile.demo.R
import io.rrmobile.demo.views.catalog.components.DemoScreenFragment
import io.rrmobile.demo.views.ui.themeColor
import com.google.android.material.R as MaterialR

/**
 * SRF-V04: a settings screen made by the Preference library, under the app's top bar. The rows
 * are in the list of a PreferenceFragmentCompat, which this screen holds as a child.
 */
class SurfacesPreferencesFragment : DemoScreenFragment(
    title = "Preferences",
    route = "surfaces/preferences",
    content = R.layout.views_cat_srf_v04_screen,
) {

    override fun onDemoCreated(content: View, savedInstanceState: Bundle?) {
        if (childFragmentManager.findFragmentById(R.id.srf_v04_preferences) == null) {
            childFragmentManager.commit { replace(R.id.srf_v04_preferences, Preferences()) }
        }
    }

    /** The rows, built from xml/views_cat_srf_v04_preferences. */
    class Preferences : PreferenceFragmentCompat() {

        override fun onCreatePreferences(savedInstanceState: Bundle?, rootKey: String?) {
            // A file of the demo's own, so its values never mix with the app's settings.
            preferenceManager.sharedPreferencesName = FILE
            setPreferencesFromResource(R.xml.views_cat_srf_v04_preferences, rootKey)
            tintIcons(preferenceScreen)

            // A plain preference does nothing by itself: this one counts its taps.
            val profile = checkNotNull(findPreference<Preference>("srf_v04_profile"))
            val values = checkNotNull(preferenceManager.sharedPreferences)
            fun showTaps() {
                profile.summary = "Robin Ashby. Taps: ${values.getInt(KEY_TAPS, 0)}"
            }
            profile.setOnPreferenceClickListener {
                values.edit { putInt(KEY_TAPS, values.getInt(KEY_TAPS, 0) + 1) }
                showTaps()
                true
            }
            showTaps()

            // The library writes a summary for a list with one choice, but not for one with many.
            findPreference<MultiSelectListPreference>("srf_v04_sizes")?.summaryProvider =
                Preference.SummaryProvider<MultiSelectListPreference> { sizes ->
                    sizes.entries.filter { it in sizes.values }.joinToString().ifEmpty { "None" }
                }
        }

        /** The app's icons are black: each gets the color of an icon in a list. */
        private fun tintIcons(group: PreferenceGroup) {
            val color = requireContext().themeColor(MaterialR.attr.colorOnSurfaceVariant)
            for (index in 0 until group.preferenceCount) {
                val preference = group.getPreference(index)
                preference.icon?.mutate()?.setTint(color)
                if (preference is PreferenceGroup) tintIcons(preference)
            }
        }
    }

    private companion object {
        const val FILE = "views_cat_srf_v04"
        const val KEY_TAPS = "srf_v04_profile_taps"
    }
}
