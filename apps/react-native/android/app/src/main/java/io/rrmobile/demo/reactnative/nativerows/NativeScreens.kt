package io.rrmobile.demo.reactnative.nativerows

import android.view.View
import androidx.activity.ComponentActivity
import androidx.activity.enableEdgeToEdge
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import com.facebook.react.modules.i18nmanager.I18nUtil

/**
 * What the native screens of PLC-09 and NAV-21 share: they draw edge to edge like the rest of the
 * app, keep their content clear of the system bars, and take the app's layout direction, which
 * React Native keeps apart from the phone's.
 */
internal fun ComponentActivity.prepareNativeScreen(root: View) {
  enableEdgeToEdge()
  if (I18nUtil.instance.isRTL(this)) {
    window.decorView.layoutDirection = View.LAYOUT_DIRECTION_RTL
  }
  ViewCompat.setOnApplyWindowInsetsListener(root) { view, insets ->
    val bars =
        insets.getInsets(
            WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.displayCutout(),
        )
    view.setPadding(bars.left, bars.top, bars.right, bars.bottom)
    insets
  }
}
