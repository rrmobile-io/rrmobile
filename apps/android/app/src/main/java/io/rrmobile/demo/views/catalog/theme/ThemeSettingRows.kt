package io.rrmobile.demo.views.catalog.theme

import android.content.res.Configuration
import android.content.res.Resources
import android.graphics.RectF
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.view.LayoutInflater
import android.view.View
import android.widget.LinearLayout
import androidx.appcompat.view.ContextThemeWrapper
import androidx.core.view.doOnLayout
import com.google.android.material.button.MaterialButton
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatThm02SwatchBinding
import io.rrmobile.demo.databinding.ViewsCatThm03SampleBinding
import io.rrmobile.demo.databinding.ViewsCatThmBinding
import io.rrmobile.demo.settings.AppSettings
import io.rrmobile.demo.settings.ThemeMode
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.themeColor
import java.util.Locale
import kotlin.math.abs
import kotlin.math.roundToInt
import com.google.android.material.R as MaterialR

/** The four font scales of THM-03, the stops of the settings sheet's slider that the chips offer. */
private val SCALES = listOf(0.85f, 1f, 1.3f, 2f)

/**
 * THM-01 to THM-04: the theme, the colors, the font scale and the layout direction. Each control
 * shows the setting the activity was made with, and a change goes through [change], which makes
 * the activity again.
 */
internal object ThemeSettingRows {

    fun bind(binding: ViewsCatThmBinding, settings: AppSettings, change: ((AppSettings) -> AppSettings) -> Unit) {
        bindTheme(binding, settings, change)
        bindColors(binding, settings, change)
        bindFontScale(binding, settings, change)
        bindDirection(binding, settings, change)
    }

    private fun bindTheme(binding: ViewsCatThmBinding, settings: AppSettings, change: ((AppSettings) -> AppSettings) -> Unit) {
        val row = binding.thm01
        row.thm01Switch.isChecked = settings.expressiveTheme
        row.thm01Switch.setOnCheckedChangeListener { _, on -> change { it.copy(expressiveTheme = on) } }
        row.thm01InUse.text = "In use: " +
            if (settings.expressiveTheme) "Theme.Material3Expressive.DayNight.NoActionBar" else "Theme.Material3.DayNight.NoActionBar"
        // What the recorder sees is the result, not the theme's name: a color and a corner.
        val context = row.root.context
        // A <Button> in a Material theme is inflated as a MaterialButton.
        val button = row.thm01Button as MaterialButton
        button.doOnLayout {
            val corner = button.shapeAppearanceModel.topLeftCornerSize
                .getCornerSize(RectF(0f, 0f, button.width.toFloat(), button.height.toFloat()))
            row.thm01Resolved.text = String.format(
                Locale.US,
                "Resolved: colorPrimary %s, the button's corners %d dp",
                hex(context.themeColor(androidx.appcompat.R.attr.colorPrimary)),
                (corner / context.resources.displayMetrics.density).roundToInt(),
            )
        }
    }

    private fun bindColors(binding: ViewsCatThmBinding, settings: AppSettings, change: ((AppSettings) -> AppSettings) -> Unit) {
        val row = binding.thm02
        val context = row.root.context
        row.thm02Mode.check(
            when (settings.themeMode) {
                ThemeMode.System -> R.id.thm_02_mode_system
                ThemeMode.Light -> R.id.thm_02_mode_light
                ThemeMode.Dark -> R.id.thm_02_mode_dark
            },
        )
        row.thm02Mode.addOnButtonCheckedListener { _, id, checked ->
            if (!checked) return@addOnButtonCheckedListener
            val mode = when (id) {
                R.id.thm_02_mode_light -> ThemeMode.Light
                R.id.thm_02_mode_dark -> ThemeMode.Dark
                else -> ThemeMode.System
            }
            change { it.copy(themeMode = mode) }
        }
        row.thm02Wallpaper.isChecked = settings.dynamicColor
        row.thm02Wallpaper.isEnabled = Build.VERSION.SDK_INT >= Build.VERSION_CODES.S
        row.thm02Wallpaper.setOnCheckedChangeListener { _, on -> change { it.copy(dynamicColor = on) } }

        val night = context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
        val phone = context.applicationContext.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK ==
            Configuration.UI_MODE_NIGHT_YES
        row.thm02Now.text = "Now: ${if (night) "dark" else "light"}; the phone is ${if (phone) "dark" else "light"}" +
            if (settings.dynamicColor && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) "; colors from the wallpaper" else ""

        val swatches = listOf(
            "primary" to androidx.appcompat.R.attr.colorPrimary,
            "secondary" to MaterialR.attr.colorSecondary,
            "tertiary" to MaterialR.attr.colorTertiary,
            "error" to androidx.appcompat.R.attr.colorError,
            "surface" to MaterialR.attr.colorSurface,
            "container" to MaterialR.attr.colorSurfaceContainerHigh,
            "outline" to MaterialR.attr.colorOutline,
            "on surface" to MaterialR.attr.colorOnSurface,
        )
        val inflater = LayoutInflater.from(context)
        swatches.chunked(4).forEachIndexed { index, line ->
            val lineView = LinearLayout(context).apply {
                orientation = LinearLayout.HORIZONTAL
                if (index > 0) setPadding(0, context.dp(8), 0, 0)
            }
            line.forEachIndexed { position, (name, attr) ->
                val swatch = ViewsCatThm02SwatchBinding.inflate(inflater, lineView, false)
                val color = context.themeColor(attr)
                swatch.thm02SwatchColor.background = GradientDrawable().apply {
                    cornerRadius = context.dp(10f)
                    setColor(color)
                    setStroke(context.dp(1), context.themeColor(MaterialR.attr.colorOutlineVariant))
                }
                swatch.thm02SwatchName.text = name
                swatch.thm02SwatchValue.text = hex(color)
                if (position > 0) (swatch.root.layoutParams as LinearLayout.LayoutParams).marginStart = context.dp(8)
                lineView.addView(swatch.root)
            }
            row.thm02Swatches.addView(lineView)
        }
    }

    private fun bindFontScale(binding: ViewsCatThmBinding, settings: AppSettings, change: ((AppSettings) -> AppSettings) -> Unit) {
        val row = binding.thm03
        val context = row.root.context
        val chips = listOf(row.thm03Scale085, row.thm03Scale100, row.thm03Scale130, row.thm03Scale200)
        // The sheet's slider can stop between the chips' scales: then no chip is chosen.
        val chosen = SCALES.indexOfFirst { abs(it - settings.fontScale) < 0.01f }
        if (chosen >= 0) row.thm03Scale.check(chips[chosen].id) else row.thm03Scale.clearCheck()
        row.thm03Scale.setOnCheckedStateChangeListener { _, ids ->
            val index = chips.indexOfFirst { it.id == ids.firstOrNull() }
            if (index >= 0) change { it.copy(fontScale = SCALES[index]) }
        }

        val phone = Resources.getSystem().configuration.fontScale
        val drawn = context.resources.configuration.fontScale
        row.thm03Now.text = "The phone's scale ${format(phone)} times the app's ${format(settings.fontScale)}: text is drawn at ${format(drawn)}"

        // Each card is inflated with a context of its own font scale, so its text in sp is drawn
        // at that scale whatever the app's is. Its theme is a copy of the activity's.
        SCALES.forEach { scale ->
            val config = Configuration(context.resources.configuration).apply { fontScale = phone * scale }
            val scaled = ContextThemeWrapper(context, 0)
            scaled.applyOverrideConfiguration(config)
            scaled.theme.setTo(context.theme)
            val sample = ViewsCatThm03SampleBinding.inflate(LayoutInflater.from(scaled), row.thm03Columns, false)
            sample.thm03SampleScale.text = label(scale)
            row.thm03Columns.addView(sample.root)
        }
    }

    private fun bindDirection(binding: ViewsCatThmBinding, settings: AppSettings, change: ((AppSettings) -> AppSettings) -> Unit) {
        val row = binding.thm04
        row.thm04Switch.isChecked = settings.rightToLeft
        row.thm04Switch.setOnCheckedChangeListener { _, on -> change { it.copy(rightToLeft = on) } }
        val rtl = row.root.context.resources.configuration.layoutDirection == View.LAYOUT_DIRECTION_RTL
        row.thm04Now.text = "Layout direction: " + if (rtl) "right to left" else "left to right"
    }

    private fun label(scale: Float): String =
        String.format(Locale.US, "%.2f", scale).trimEnd('0').trimEnd('.') + "x"

    private fun format(value: Float): String = String.format(Locale.US, "%.2f", value)
}

/** A color as #RRGGBB. */
internal fun hex(color: Int): String = String.format(Locale.US, "#%06X", color and 0xFFFFFF)
