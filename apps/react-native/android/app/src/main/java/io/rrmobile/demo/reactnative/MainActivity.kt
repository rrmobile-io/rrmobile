package io.rrmobile.demo.reactnative

import android.os.Bundle
import com.facebook.react.ReactActivity
import com.facebook.react.ReactActivityDelegate
import com.facebook.react.defaults.DefaultReactActivityDelegate

class MainActivity : ReactActivity() {

  /** The name of the main component registered from JavaScript, in index.js. */
  override fun getMainComponentName(): String = "RRMobileDemo"

  /**
   * react-native-screens asks for no saved state: Android would otherwise restore the fragments
   * of its screens before React Native can show them.
   */
  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(null)
  }

  /**
   * The app's root gets two properties from here (src/App.tsx): `collectorUrl`, where recordings
   * are sent, from the build, and `rrmobileDemo`, the token of the website's live demo, which
   * reaches the app as a string extra of its launch intent.
   */
  override fun createReactActivityDelegate(): ReactActivityDelegate =
      object : DefaultReactActivityDelegate(this, mainComponentName) {
        override fun getLaunchOptions(): Bundle =
            Bundle().apply {
              putString("collectorUrl", BuildConfig.COLLECTOR_URL)
              intent?.getStringExtra(DEMO_EXTRA)?.let { putString(DEMO_EXTRA, it) }
            }
      }

  private companion object {
    const val DEMO_EXTRA = "rrmobileDemo"
  }
}
