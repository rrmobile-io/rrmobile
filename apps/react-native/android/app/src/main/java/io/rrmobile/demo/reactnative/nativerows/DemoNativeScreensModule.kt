package io.rrmobile.demo.reactnative.nativerows

import android.app.Activity
import android.content.Intent
import com.facebook.react.bridge.ActivityEventListener
import com.facebook.react.bridge.Arguments
import com.facebook.react.bridge.Promise
import com.facebook.react.bridge.ReactApplicationContext
import com.facebook.react.module.annotations.ReactModule
import io.rrmobile.demo.reactnative.specs.NativeDemoNativeScreensSpec

/**
 * Catalog rows PLC-09 and NAV-21: a Turbo Module of the app's own that starts its native
 * activities. Each promise settles with how the activity was closed, from its result.
 */
@ReactModule(name = NativeDemoNativeScreensSpec.NAME)
class DemoNativeScreensModule(context: ReactApplicationContext) :
    NativeDemoNativeScreensSpec(context), ActivityEventListener {
  private val pending = mutableMapOf<Int, Promise>()

  init {
    context.addActivityEventListener(this)
  }

  override fun openSecondScreen(promise: Promise) {
    open(SecondActivity::class.java, REQUEST_SECOND, promise)
  }

  override fun openEmbeddingScreen(promise: Promise) {
    open(EmbeddingActivity::class.java, REQUEST_EMBEDDING, promise)
  }

  private fun open(screen: Class<out Activity>, requestCode: Int, promise: Promise) {
    val activity = reactApplicationContext.currentActivity
    if (activity == null) {
      promise.reject("no_activity", "There is no activity to open the screen from.")
      return
    }
    pending.remove(requestCode)?.reject("replaced", "The screen was opened again.")
    pending[requestCode] = promise
    activity.startActivityForResult(Intent(activity, screen), requestCode)
  }

  override fun onActivityResult(
      activity: Activity,
      requestCode: Int,
      resultCode: Int,
      data: Intent?,
  ) {
    val promise = pending.remove(requestCode) ?: return
    val closed =
        Arguments.createMap().apply {
          putString(
              "closedBy",
              data?.getStringExtra(NativeScreenResult.EXTRA_CLOSED_BY) ?: "the back button",
          )
          putInt("taps", data?.getIntExtra(NativeScreenResult.EXTRA_TAPS, 0) ?: 0)
        }
    promise.resolve(closed)
  }

  override fun onNewIntent(intent: Intent) = Unit

  override fun invalidate() {
    reactApplicationContext.removeActivityEventListener(this)
    pending.values.forEach { it.reject("invalidated", "React Native was reloaded.") }
    pending.clear()
    super.invalidate()
  }

  private companion object {
    const val REQUEST_SECOND = 2101
    const val REQUEST_EMBEDDING = 901
  }
}

/** The result a native screen hands back: what closed it, and its taps. */
object NativeScreenResult {
  const val EXTRA_CLOSED_BY = "closedBy"
  const val EXTRA_TAPS = "taps"

  fun of(closedBy: String, taps: Int = 0): Intent =
      Intent().putExtra(EXTRA_CLOSED_BY, closedBy).putExtra(EXTRA_TAPS, taps)
}
