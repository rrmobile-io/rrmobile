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

  override fun createReactActivityDelegate(): ReactActivityDelegate =
      DefaultReactActivityDelegate(this, mainComponentName)
}
