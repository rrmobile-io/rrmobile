package io.rrmobile.demo.views.catalog.surfaces

import android.os.Bundle
import android.view.View
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatSrfBinding
import io.rrmobile.demo.views.catalog.components.SectionFragment

/**
 * Catalog section SRF of the Views side: surfaces, cards, list rows, dividers, badges, icons
 * and the frame of a screen. Rows SRF-01 to SRF-11 are those of the Compose catalog, built with
 * the View widget that does the same job; SRF-V01 to SRF-V05 show what only Views have.
 *
 * Each row has a layout of its own (views_cat_srf_01 and so on), which says what the row shows.
 * What the rows do is in the files of this package: ContainerRows.kt (SRF-01, SRF-02, SRF-07 to
 * SRF-09), ListRows.kt (SRF-03, SRF-04, SRF-V02, SRF-V05) and ScreenFrameRows.kt (SRF-10,
 * SRF-11). SRF-V04 opens SurfacesPreferencesFragment. The other rows are layouts only.
 */
class SurfacesSectionFragment : SectionFragment(
    title = "Surfaces and containers",
    route = "surfaces",
    content = R.layout.views_cat_srf,
) {

    /**
     * What the rows keep while the section's view is away and when the activity is made again:
     * the counters, the checked and selected surfaces, and the result lines.
     */
    private var state = Bundle()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        savedInstanceState?.getBundle(KEY_STATE)?.let { state = it }
    }

    override fun onSectionCreated(content: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatSrfBinding.bind(content)
        // The bars of SRF-10 stand inside the page, away from the screen edges, and would
        // otherwise each leave room for the system bars.
        stopWindowInsets(content)
        setUpSurfaces(binding.srf01, state)
        setUpCards(binding.srf02, state)
        setUpListItems(binding.srf03, state)
        setUpSegmentedList(binding.srf04, state)
        setUpBadges(binding.srf07)
        setUpIcons(binding.srf08)
        setUpSliderLabels(binding.srf09)
        setUpScreenFrame(binding.srf10, state)
        setUpScrim(binding.srf11, state)
        setUpSwipeRows(binding.srfV02, state)
        binding.srfV04.srfV04Open.setOnClickListener { navigator.open(SurfacesPreferencesFragment()) }
        setUpPlatformRows(binding.srfV05, state)
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        // A copy: the rows go on changing the bundle they were given.
        outState.putBundle(KEY_STATE, Bundle(state))
    }

    private companion object {
        const val KEY_STATE = "srf"
    }
}
