package io.rrmobile.demo.reactnative.nativerows

import android.os.Bundle
import android.widget.Button
import android.widget.TextView
import androidx.activity.addCallback
import androidx.appcompat.app.AppCompatActivity
import androidx.appcompat.widget.Toolbar
import io.rrmobile.demo.reactnative.R

/**
 * Catalog row NAV-21: an activity React Native does not own, with an XML layout of Android views
 * and a window of its own. React Navigation knows nothing about it. It hands back what closed it
 * and how many taps it counted.
 */
class SecondActivity : AppCompatActivity() {
  private var taps = 0

  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)
    setContentView(R.layout.nav_21_second)
    prepareNativeScreen(findViewById(R.id.nav_21_screen))
    taps = savedInstanceState?.getInt(KEY_TAPS) ?: 0

    val tapsText = findViewById<TextView>(R.id.nav_21_taps)
    tapsText.text = getString(R.string.native_taps, taps)
    findViewById<Button>(R.id.nav_21_count).setOnClickListener {
      taps += 1
      tapsText.text = getString(R.string.native_taps, taps)
    }
    findViewById<Toolbar>(R.id.nav_21_toolbar).setNavigationOnClickListener {
      close("the close icon")
    }
    findViewById<Button>(R.id.nav_21_close).setOnClickListener { close("the Close button") }
    onBackPressedDispatcher.addCallback(this) { close("the back button") }
  }

  override fun onSaveInstanceState(outState: Bundle) {
    super.onSaveInstanceState(outState)
    outState.putInt(KEY_TAPS, taps)
  }

  private fun close(closedBy: String) {
    setResult(RESULT_OK, NativeScreenResult.of(closedBy, taps))
    finish()
  }

  private companion object {
    const val KEY_TAPS = "taps"
  }
}
