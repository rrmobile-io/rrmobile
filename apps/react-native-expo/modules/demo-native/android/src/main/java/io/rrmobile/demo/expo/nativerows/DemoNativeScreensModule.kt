package io.rrmobile.demo.expo.nativerows

import android.app.Activity
import android.content.Intent
import expo.modules.kotlin.Promise
import expo.modules.kotlin.functions.Queues
import expo.modules.kotlin.modules.Module
import expo.modules.kotlin.modules.ModuleDefinition

/**
 * Catalog rows PLC-09 and NAV-21: an Expo module of the app's own that starts its native
 * activities. Each promise settles with how the activity was closed, from its result.
 */
class DemoNativeScreensModule : Module() {
  private val pending = mutableMapOf<Int, Promise>()

  override fun definition() = ModuleDefinition {
    Name("DemoNativeScreens")

    AsyncFunction("openSecondScreen") { promise: Promise ->
          open(SecondActivity::class.java, REQUEST_SECOND, promise)
        }
        .runOnQueue(Queues.MAIN)

    AsyncFunction("openEmbeddingScreen") { promise: Promise ->
          open(EmbeddingActivity::class.java, REQUEST_EMBEDDING, promise)
        }
        .runOnQueue(Queues.MAIN)

    OnActivityResult { _, payload ->
      val promise = pending.remove(payload.requestCode) ?: return@OnActivityResult
      val data = payload.data
      promise.resolve(
          mapOf(
              "closedBy" to
                  (data?.getStringExtra(NativeScreenResult.EXTRA_CLOSED_BY) ?: "the back button"),
              "taps" to (data?.getIntExtra(NativeScreenResult.EXTRA_TAPS, 0) ?: 0),
          ),
      )
    }

    OnDestroy {
      pending.values.forEach { it.reject("invalidated", "React Native was reloaded.", null) }
      pending.clear()
    }
  }

  private fun open(screen: Class<out Activity>, requestCode: Int, promise: Promise) {
    val activity = appContext.currentActivity
    if (activity == null) {
      promise.reject("no_activity", "There is no activity to open the screen from.", null)
      return
    }
    pending.remove(requestCode)?.reject("replaced", "The screen was opened again.", null)
    pending[requestCode] = promise
    activity.startActivityForResult(Intent(activity, screen), requestCode)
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
