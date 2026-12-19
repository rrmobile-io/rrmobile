package io.rrmobile.demo.views.catalog.progress

import android.graphics.Rect
import android.os.Bundle
import android.view.View
import android.view.ViewGroup
import androidx.core.view.ViewCompat
import androidx.core.view.descendants
import androidx.core.view.doOnLayout
import com.google.android.material.progressindicator.BaseProgressIndicator
import com.google.android.material.slider.Slider
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatPrgBinding
import io.rrmobile.demo.views.catalog.components.SectionFragment
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.themeColor
import kotlin.math.min
import kotlin.math.roundToInt
import com.google.android.material.R as MaterialR

private const val KEY_LOAD_RESULT = "prg_v02_result"

/**
 * Catalog section PRG of the Views catalog: progress and loading indicators. Rows PRG-01 to
 * PRG-04 show what the same rows of the Compose catalog show; rows PRG-V01 to PRG-V04 show the
 * platform's ProgressBar and the indicators that are drawables of other views.
 *
 * One slider at the top sets the value of every determinate sample, so a value can be held still
 * and compared across the indicators. One switch brings the endless samples to the page and
 * lets the waves of PRG-03 travel: they animate for as long as they are shown, and with the
 * switch off, as it is at first, nothing on this page moves.
 *
 * What a row shows is written in its layout, views_cat_prg_01.xml and so on. The slider and the
 * switch keep their own state when the activity is made again; everything else follows them.
 */
class ProgressSectionFragment : SectionFragment(title = "Progress and loading", route = "progress", content = R.layout.views_cat_prg) {

    private var binding: ViewsCatPrgBinding? = null
    private var places: List<EndlessPlace> = emptyList()
    private var drawables: ProgressDrawables? = null
    private var loading: ContentLoading? = null

    // The outcome of the last load of PRG-V02, for a view that is made again.
    private var loadResult: String? = null

    // A step by a button of PRG-01 moves the bars with an animation; the slider does not.
    private var animateNextValue = false

    override fun onSectionCreated(content: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatPrgBinding.bind(content)
        this.binding = binding
        places = (content as ViewGroup).descendants.filterIsInstance<EndlessPlace>().toList()
        drawables = ProgressDrawables(binding)
        loading = ContentLoading(binding.prgV02, savedInstanceState?.getString(KEY_LOAD_RESULT) ?: loadResult)

        // The layout names the app's fixed colors; these are the ones of the theme in use.
        val context = content.context
        binding.prg01.prg01Contiguous.setIndicatorColor(
            context.themeColor(androidx.appcompat.R.attr.colorPrimary),
            context.themeColor(MaterialR.attr.colorTertiary),
            context.themeColor(MaterialR.attr.colorSecondary),
        )

        val slider = binding.prgControls.prgSlider
        slider.keepFromBackGesture()
        slider.addOnChangeListener { _, value, _ ->
            showValue(value.roundToInt(), animated = animateNextValue)
            animateNextValue = false
        }
        binding.prg01.prg01Less.setOnClickListener { step(slider, -10f) }
        binding.prg01.prg01More.setOnClickListener { step(slider, 10f) }
        binding.prgControls.prgRunning.setOnCheckedChangeListener { _, running -> showRunning(running) }
    }

    override fun onViewStateRestored(savedInstanceState: Bundle?) {
        super.onViewStateRestored(savedInstanceState)
        // The slider and the switch have their state back now.
        val controls = binding?.prgControls ?: return
        showValue(controls.prgSlider.value.roundToInt(), animated = false)
        showRunning(controls.prgRunning.isChecked)
    }

    override fun onResume() {
        super.onResume()
        drawables?.resume()
    }

    override fun onPause() {
        drawables?.pause()
        super.onPause()
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putString(KEY_LOAD_RESULT, loading?.result ?: loadResult)
    }

    override fun onDestroyView() {
        loadResult = loading?.result
        loading?.destroy()
        drawables?.pause()
        loading = null
        drawables = null
        places = emptyList()
        binding = null
        super.onDestroyView()
    }

    private fun step(slider: Slider, by: Float) {
        val next = (slider.value + by).coerceIn(slider.valueFrom, slider.valueTo)
        if (next == slider.value) return
        animateNextValue = true
        slider.value = next
    }

    /** Puts [value], 0 to 100, on every determinate sample and into the captions that name it. */
    private fun showValue(value: Int, animated: Boolean) {
        val binding = binding ?: return
        val second = min(100, value + 20)
        binding.prgControls.prgValue.text = "Value of the determinate samples: $value percent"
        binding.prg01.prg01DeterminateCaption.text = "Determinate, at $value percent"
        binding.prg03.prg03LinearCaption.text = "Linear, determinate, at $value percent"
        binding.prgV01.prgV01Caption.text = "Horizontal, at $value percent, with a second value at $second percent"

        val indicators: List<BaseProgressIndicator<*>> = listOf(
            binding.prg01.prg01Determinate,
            binding.prg01.prg01Legacy,
            binding.prg02.prg02Determinate,
            binding.prg02.prg02DeterminateLarge,
            binding.prg02.prg02ExtraSmall,
            binding.prg02.prg02Small,
            binding.prg02.prg02Medium,
            binding.prg03.prg03LinearDeterminate,
            binding.prg03.prg03CircularDeterminate,
        )
        indicators.forEach { it.setProgressCompat(value, animated) }
        listOf(binding.prgV01.prgV01Horizontal, binding.prgV01.prgV01Custom).forEach { bar ->
            bar.progress = value
            bar.secondaryProgress = second
        }
        drawables?.showValue(value)
    }

    /** Brings the endless samples to the page, or takes them off it and stops the waves. */
    private fun showRunning(running: Boolean) {
        val binding = binding ?: return
        places.forEach { it.running = running }
        // The wave of a determinate indicator travels along the bar without end too: one
        // wavelength a second, as in the Compose section, and not at all while switched off.
        val context = binding.root.context
        binding.prg03.prg03LinearDeterminate.waveSpeed = if (running) context.dp(40) else 0
        binding.prg03.prg03CircularDeterminate.waveSpeed = if (running) context.dp(15) else 0
        drawables?.showRunning(running)
    }
}

/**
 * Keeps a sideways drag on this slider from starting the system's back gesture: the slider
 * starts close to the screen edge.
 */
private fun Slider.keepFromBackGesture() {
    doOnLayout { ViewCompat.setSystemGestureExclusionRects(this, listOf(Rect(0, 0, width, height))) }
}
