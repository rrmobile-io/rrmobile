package io.rrmobile.demo.flutter

import android.content.Intent
import androidx.activity.result.contract.ActivityResultContracts
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * The app's one Flutter activity. It registers the app's own native views (catalog rows PLC-01,
 * PLC-02, PLC-F01 and SDK-F03), the channel that opens the native screen of NAV-21, and the
 * channel Dart starts and stops the recording over.
 *
 * It is a FlutterFragmentActivity, a ComponentActivity, so the Compose view of PLC-02 finds the
 * lifecycle and saved state it needs.
 */
class MainActivity : FlutterFragmentActivity() {
  /** The call of NAV-21 that waits for the native screen to close. */
  private var pendingOpen: MethodChannel.Result? = null

  private val nativeScreen =
      registerForActivityResult(ActivityResultContracts.StartActivityForResult()) { result ->
        val taps = result.data?.getIntExtra(NativeScreenActivity.EXTRA_TAPS, 0) ?: 0
        pendingOpen?.success(taps)
        pendingOpen = null
      }

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    val messenger = flutterEngine.dartExecutor.binaryMessenger
    // The live demo of www.rrmobile.io starts the app with a token as this extra.
    DemoRecording.demoToken = intent?.getStringExtra(DEMO_TOKEN_EXTRA)
    DemoRecording.listen(application, messenger)
    // One factory per view type serves both ways Flutter shows a native view on Android: as a
    // texture (AndroidView) and composed with the Flutter view (PlatformViewLink).
    flutterEngine.platformViewsController.registry.apply {
      registerViewFactory(NATIVE_LABEL, NativeLabelFactory())
      registerViewFactory(NATIVE_CIRCLES, NativeCirclesFactory(messenger))
      registerViewFactory(NATIVE_SCREEN, NativeScreenFactory(this@MainActivity))
    }
    MethodChannel(messenger, NATIVE_SCREEN_CHANNEL).setMethodCallHandler { call, result ->
      if (call.method != "open") {
        result.notImplemented()
        return@setMethodCallHandler
      }
      if (pendingOpen != null) {
        result.error("busy", "The native screen is already open.", null)
        return@setMethodCallHandler
      }
      pendingOpen = result
      val title = call.argument<String>("title") ?: "A native screen"
      nativeScreen.launch(
          Intent(this, NativeScreenActivity::class.java)
              .putExtra(NativeScreenActivity.EXTRA_TITLE, title),
      )
    }
  }

  private companion object {
    const val DEMO_TOKEN_EXTRA = "rrmobileDemo"
    const val NATIVE_LABEL = "io.rrmobile.demo/native-label"
    const val NATIVE_CIRCLES = "io.rrmobile.demo/native-circles"
    const val NATIVE_SCREEN = "io.rrmobile.demo/native-screen"
    const val NATIVE_SCREEN_CHANNEL = "io.rrmobile.demo/native-screen"
  }
}
