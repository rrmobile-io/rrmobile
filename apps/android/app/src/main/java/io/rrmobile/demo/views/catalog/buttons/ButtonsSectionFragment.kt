package io.rrmobile.demo.views.catalog.buttons

import android.os.Bundle
import android.view.View
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatBtnBinding
import io.rrmobile.demo.views.catalog.components.SectionFragment

/**
 * Catalog section BTN of the Views side: every button Views have. Rows BTN-01 to BTN-11 are
 * those of the Compose catalog, built with MaterialButton and the floating action buttons;
 * BTN-V01 to BTN-V05 show the buttons only Views have.
 *
 * Each row has a layout of its own (views_cat_btn_01 and so on), which says what the row shows.
 * What the rows do is in the files of this package: CommonButtonRows.kt (BTN-01 to BTN-04 and
 * BTN-08 to BTN-11), FloatingButtonRows.kt (BTN-05 to BTN-07 and BTN-V04) and OldButtonRows.kt
 * (BTN-V01, BTN-V02 and BTN-V05).
 */
class ButtonsSectionFragment : SectionFragment(title = "Buttons", route = "buttons", content = R.layout.views_cat_btn) {

    /**
     * What the rows keep while the section's view is away and when the activity is made again:
     * the counters, the checked buttons, the choices and the result lines.
     */
    private var state = Bundle()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        savedInstanceState?.getBundle(KEY_STATE)?.let { state = it }
    }

    override fun onSectionCreated(content: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatBtnBinding.bind(content)
        countTaps(binding.btn01.root, binding.btn01.btn01Taps, state, "btn01Taps")
        countTaps(binding.btn02.root, binding.btn02.btn02Taps, state, "btn02Taps")
        setUpIconToggles(binding.btn03, state)
        setUpToggles(binding.btn04, state)
        setUpFloatingButtons(binding.btn05, state)
        setUpExtendedButton(binding.btn06)
        setUpFabMenu(binding.btn07, state)
        setUpButtonGroups(binding.btn08, state)
        setUpSplitButtons(binding.btn09, state)
        setUpToggleGroups(binding.btn10, state)
        setUpTouchTargets(binding.btn11, state)
        setUpImageButtons(binding.btnV01, state)
        setUpOldToggles(binding.btnV02, state)
        countTaps(binding.btnV03.root, binding.btnV03.btnV03Taps, state, "btnV03Taps")
        setUpTransformation(binding.btnV04, state)
        setUpZoomButtons(binding.btnV05, state)
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        // A copy: the rows go on changing the bundle they were given.
        outState.putBundle(KEY_STATE, Bundle(state))
    }

    private companion object {
        const val KEY_STATE = "btn"
    }
}
