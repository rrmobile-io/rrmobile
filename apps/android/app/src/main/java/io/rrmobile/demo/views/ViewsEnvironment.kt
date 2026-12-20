package io.rrmobile.demo.views

import android.content.Context
import android.content.res.Configuration
import androidx.appcompat.app.AppCompatActivity
import androidx.appcompat.app.AppCompatDelegate
import com.google.android.material.color.DynamicColors
import io.rrmobile.demo.R
import io.rrmobile.demo.settings.AppSettings
import io.rrmobile.demo.settings.ThemeMode

/**
 * Applies the settings sheet to an activity built with Views: theme, colors, layout direction
 * and font scale (THM-01 to THM-04). The Compose side does the same in AppTheme and
 * AppEnvironment. A View activity cannot change these while it is on the screen, so it is made
 * again when a setting changes ([ViewsBaseActivity]).
 */
object ViewsEnvironment {

    /** [base] with the font scale and the layout direction of [settings]. For attachBaseContext. */
    fun wrap(base: Context, settings: AppSettings): Context {
        if (settings.fontScale == 1f && !settings.rightToLeft) return base
        val config = Configuration(base.resources.configuration)
        config.fontScale *= settings.fontScale
        if (settings.rightToLeft) {
            config.screenLayout =
                (config.screenLayout and Configuration.SCREENLAYOUT_LAYOUTDIR_MASK.inv()) or
                Configuration.SCREENLAYOUT_LAYOUTDIR_RTL
        }
        return base.createConfigurationContext(config)
    }

    /** True when [settings] ask for the dark theme on this device. */
    fun isDark(context: Context, settings: AppSettings): Boolean = when (settings.themeMode) {
        ThemeMode.Light -> false
        ThemeMode.Dark -> true
        ThemeMode.System -> {
            val mode = context.applicationContext.resources.configuration.uiMode
            mode and Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
        }
    }

    /** Sets the theme an activity is created with. Call it before super.onCreate. */
    fun applyTheme(activity: AppCompatActivity, settings: AppSettings) {
        activity.delegate.localNightMode = when (settings.themeMode) {
            ThemeMode.System -> AppCompatDelegate.MODE_NIGHT_FOLLOW_SYSTEM
            ThemeMode.Light -> AppCompatDelegate.MODE_NIGHT_NO
            ThemeMode.Dark -> AppCompatDelegate.MODE_NIGHT_YES
        }
        if (settings.expressiveTheme) {
            activity.setTheme(R.style.Theme_RrmobileViews_Expressive)
            // Material's expressive theme has light colors of its own. In the dark the app's
            // colors go over it, as on the Compose side.
            if (isDark(activity, settings)) activity.theme.applyStyle(R.style.ThemeOverlay_Rrmobile_Colors, true)
        } else {
            activity.setTheme(R.style.Theme_RrmobileViews)
        }
        // Colors from the wallpaper, on Android 12 and newer (THM-02). They go over the theme's.
        if (settings.dynamicColor) DynamicColors.applyToActivityIfAvailable(activity)
    }
}
