package io.rrmobile.demo.views

import android.content.Context
import android.graphics.Color
import android.os.Bundle
import android.view.View
import androidx.activity.SystemBarStyle
import androidx.activity.enableEdgeToEdge
import androidx.appcompat.app.AppCompatActivity
import io.rrmobile.demo.sdk.Recording
import io.rrmobile.demo.settings.AppSettings
import io.rrmobile.demo.settings.AppSettingsHolder
import io.rrmobile.demo.views.settings.ViewsSettingsSheet

/**
 * What every activity built with Views extends. It reads the same settings as the Compose side
 * ([AppSettingsHolder]), so the theme, the layout direction and the font scale are the same on
 * both, and it opens the settings and SDK panel.
 */
abstract class ViewsBaseActivity : AppCompatActivity() {

    /** The name the recorder's screen names of this activity are kept under ([Recording.screen]). */
    protected abstract val screenOwner: String

    /** The settings this activity was created with. */
    private var applied: AppSettings? = null

    override fun attachBaseContext(newBase: Context) {
        super.attachBaseContext(ViewsEnvironment.wrap(newBase, AppSettingsHolder.state.settings))
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        val settings = AppSettingsHolder.state.settings
        applied = settings
        ViewsEnvironment.applyTheme(this, settings)
        super.onCreate(savedInstanceState)
        // The system bars follow the app's theme setting, not the phone's.
        val dark = ViewsEnvironment.isDark(this, settings)
        enableEdgeToEdge(
            statusBarStyle = SystemBarStyle.auto(Color.TRANSPARENT, Color.TRANSPARENT) { dark },
            navigationBarStyle = SystemBarStyle.auto(LIGHT_NAVIGATION_SCRIM, DARK_NAVIGATION_SCRIM) { dark },
        )
        if (settings.rightToLeft) window.decorView.layoutDirection = View.LAYOUT_DIRECTION_RTL
    }

    override fun onResume() {
        super.onResume()
        // Another activity in front gave the recorder its own name as the screen name.
        Recording.screenReturned(screenOwner)
        // A setting changed while another activity was in front.
        if (applied != AppSettingsHolder.state.settings) recreate()
    }

    /** Opens the settings and SDK panel. Every top bar has a button for it. */
    fun openSettings() {
        if (supportFragmentManager.findFragmentByTag(SETTINGS_TAG) != null) return
        ViewsSettingsSheet().show(supportFragmentManager, SETTINGS_TAG)
    }

    /** A setting changed: the activity is made again with it. The settings sheet stays open. */
    fun settingsChanged() {
        if (applied != AppSettingsHolder.state.settings) recreate()
    }

    private companion object {
        const val SETTINGS_TAG = "settings"

        // The scrims enableEdgeToEdge uses by default behind three-button navigation.
        val LIGHT_NAVIGATION_SCRIM = Color.argb(0xe6, 0xFF, 0xFF, 0xFF)
        val DARK_NAVIGATION_SCRIM = Color.argb(0x80, 0x1b, 0x1b, 0x1b)
    }
}
