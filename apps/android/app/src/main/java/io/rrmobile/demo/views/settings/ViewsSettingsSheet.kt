package io.rrmobile.demo.views.settings

import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import com.google.android.material.bottomsheet.BottomSheetBehavior
import com.google.android.material.bottomsheet.BottomSheetDialog
import com.google.android.material.bottomsheet.BottomSheetDialogFragment
import com.google.android.material.slider.Slider
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsSettingsSheetBinding
import io.rrmobile.demo.sdk.Recording
import io.rrmobile.demo.settings.AppSettings
import io.rrmobile.demo.settings.AppSettingsHolder
import io.rrmobile.demo.settings.ThemeMode
import io.rrmobile.demo.views.ViewsBaseActivity
import io.rrmobile.demo.views.ViewsLink
import io.rrmobile.demo.views.catalog.ViewsCatalogActivity
import java.util.Locale

/**
 * Settings and SDK panel of the Views side, reachable from every screen. It changes the same
 * settings as the Compose sheet ([AppSettingsHolder]). A View activity is made again to take a
 * new theme, direction or font scale; the sheet comes back open on the new one.
 */
class ViewsSettingsSheet : BottomSheetDialogFragment() {

    private var binding: ViewsSettingsSheetBinding? = null

    override fun onCreateView(inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?): View {
        val binding = ViewsSettingsSheetBinding.inflate(inflater, container, false)
        this.binding = binding
        return binding.root
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = binding ?: return
        // Opens straight to full height: the half-open stop is left out.
        (dialog as? BottomSheetDialog)?.behavior?.apply {
            skipCollapsed = true
            state = BottomSheetBehavior.STATE_EXPANDED
        }
        val settings = AppSettingsHolder.state.settings

        binding.settingsTheme.check(
            when (settings.themeMode) {
                ThemeMode.System -> R.id.settings_theme_system
                ThemeMode.Light -> R.id.settings_theme_light
                ThemeMode.Dark -> R.id.settings_theme_dark
            },
        )
        binding.settingsTheme.addOnButtonCheckedListener { _, id, checked ->
            if (!checked) return@addOnButtonCheckedListener
            val mode = when (id) {
                R.id.settings_theme_light -> ThemeMode.Light
                R.id.settings_theme_dark -> ThemeMode.Dark
                else -> ThemeMode.System
            }
            change { it.copy(themeMode = mode) }
        }

        binding.thm01Expressive.isChecked = settings.expressiveTheme
        binding.thm01Expressive.setOnCheckedChangeListener { _, on -> change { it.copy(expressiveTheme = on) } }
        binding.thm02Dynamic.isChecked = settings.dynamicColor
        binding.thm02Dynamic.isEnabled = Build.VERSION.SDK_INT >= Build.VERSION_CODES.S
        binding.thm02Dynamic.setOnCheckedChangeListener { _, on -> change { it.copy(dynamicColor = on) } }
        binding.thm04Rtl.isChecked = settings.rightToLeft
        binding.thm04Rtl.setOnCheckedChangeListener { _, on -> change { it.copy(rightToLeft = on) } }

        showFontScale(settings.fontScale)
        binding.thm03FontScale.value = settings.fontScale.coerceIn(0.85f, 2f)
        binding.thm03FontScale.addOnChangeListener { _, value, _ -> showFontScale(value) }
        // The whole activity is made again for a new font scale, so it changes when the thumb
        // is let go, not while it moves.
        binding.thm03FontScale.addOnSliderTouchListener(object : Slider.OnSliderTouchListener {
            override fun onStartTrackingTouch(slider: Slider) = Unit
            override fun onStopTrackingTouch(slider: Slider) = change { it.copy(fontScale = slider.value) }
        })

        RecordingControls.bind(binding.settingsRecording)
        binding.sdk04CustomEvent.setOnClickListener { Recording.sendDemoEvent() }
        binding.settingsSdkControls.setOnClickListener {
            dismiss()
            startActivity(
                Intent(requireContext(), ViewsCatalogActivity::class.java)
                    .putExtra(ViewsLink.EXTRA_SECTION, "SDK")
                    .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP),
            )
        }
    }

    override fun onDestroyView() {
        binding = null
        super.onDestroyView()
    }

    private fun showFontScale(value: Float) {
        binding?.settingsFontScaleLabel?.text = "Font scale: " + String.format(Locale.US, "%.2f", value) + "x"
    }

    private fun change(update: (AppSettings) -> AppSettings) {
        val state = AppSettingsHolder.state
        val next = update(state.settings)
        if (next == state.settings) return
        state.settings = next
        (activity as? ViewsBaseActivity)?.settingsChanged()
    }
}
