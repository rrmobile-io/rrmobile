package io.rrmobile.demo.reactnative.nativerows

import android.os.Bundle
import android.view.ViewGroup
import android.widget.Button
import android.widget.FrameLayout
import androidx.activity.addCallback
import androidx.appcompat.app.AppCompatActivity
import androidx.appcompat.widget.Toolbar
import com.facebook.react.ReactApplication
import com.facebook.react.ReactHost
import com.facebook.react.interfaces.fabric.ReactSurface
import io.rrmobile.demo.reactnative.R

/**
 * Catalog row PLC-09: an activity of Android views with a second React Native root inside it.
 * The root is a surface of the app's own React host, so it runs in the same JavaScript as the
 * app; index.js registers its component.
 */
class EmbeddingActivity : AppCompatActivity() {
  private var surface: ReactSurface? = null

  private val reactHost: ReactHost
    get() = checkNotNull((application as ReactApplication).reactHost)

  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)
    setContentView(R.layout.plc_09_embedding)
    prepareNativeScreen(findViewById(R.id.plc_09_screen))

    val started = reactHost.createSurface(this, EMBEDDED_ROOT, null)
    started.start()
    findViewById<FrameLayout>(R.id.plc_09_root_host)
        .addView(
            started.view,
            ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            ),
        )
    surface = started

    findViewById<Toolbar>(R.id.plc_09_toolbar).setNavigationOnClickListener {
      close("the close icon")
    }
    findViewById<Button>(R.id.plc_09_close).setOnClickListener { close("the Close button") }
    // The back button closes this screen. It is not handed to React Native, whose handler would
    // move the app's own navigation behind this activity.
    onBackPressedDispatcher.addCallback(this) { close("the back button") }
  }

  // React Native runs its timers and animations only while its host activity is resumed, so this
  // activity is the host while it shows. The app's MainActivity takes it back when it resumes.
  override fun onResume() {
    super.onResume()
    reactHost.onHostResume(this)
  }

  override fun onPause() {
    reactHost.onHostPause(this)
    super.onPause()
  }

  override fun onDestroy() {
    surface?.stop()
    surface?.detach()
    surface = null
    super.onDestroy()
  }

  private fun close(closedBy: String) {
    setResult(RESULT_OK, NativeScreenResult.of(closedBy))
    finish()
  }

  private companion object {
    /** The component index.js registers for this root, as embeddedRootName. */
    const val EMBEDDED_ROOT = "RRMobileDemoEmbedded"
  }
}
