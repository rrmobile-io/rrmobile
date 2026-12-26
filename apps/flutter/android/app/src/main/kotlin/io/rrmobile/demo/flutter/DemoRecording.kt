package io.rrmobile.demo.flutter

import android.app.Application
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import io.rrmobile.android.RecordOptions
import io.rrmobile.android.upload.RRMobileUpload
import io.rrmobile.android.upload.UploadOptions

/**
 * The app's recording. Native code owns it: the Android SDK's uploader and recorder are started
 * here, in Kotlin, and send each recording to the collector service of this repo. Dart only joins,
 * with `RRMobile.attach()`, and asks this object over a channel of the app's own when the SDK
 * section's buttons start or stop a recording.
 */
object DemoRecording {
  private const val CHANNEL = "io.rrmobile.demo/recording"

  /** The app's name in a recording's metadata, and in its made-up key. */
  private const val APP = "flutter"

  private val main = Handler(Looper.getMainLooper())
  private var channel: MethodChannel? = null
  private var recording = false
  private var problem: String? = null

  /**
   * The demo token the app was started with, if any: what www.rrmobile.io passes in the launch
   * intent. Dart asks for it, checks it and runs the demo (lib/sdk/demo_mode.dart).
   */
  var demoToken: String? = null

  /**
   * Where the uploader sends each recording: the collector service's address the build was given
   * with `--dart-define=COLLECTOR_URL=…`, or else the service on this machine.
   */
  private val serverUrl: String
    get() = BuildConfig.COLLECTOR_URL.trim().trimEnd('/') + "/recordings/{recordingId}/events/ws"

  /** Starts a recording, or carries on with a paused one under the same ID. Main thread. */
  fun start(application: Application) {
    if (recording) return
    problem = null
    if (BuildConfig.BUILD_TYPE == "release" && !serverUrl.startsWith("https://")) {
      // A release build sends to HTTPS addresses only.
      problem = "Not recording: a release build needs an https COLLECTOR_URL."
      return
    }
    RRMobileUpload.start(
        application,
        UploadOptions(
            serverUrl = serverUrl,
            // Made up. The collector service stores which key a recording used and does not check it.
            publicApiKey = "public_key_$APP",
        ) {
            meta = mapOf("app" to APP)
            record = RecordOptions { errorHandler = { error -> failed(error.message ?: error.toString()) } }
        },
    )
    recording = true
  }

  /** Stops recording. With [reset] the next start begins a new recording. Main thread. */
  fun stop(reset: Boolean) {
    RRMobileUpload.stop(reset)
    recording = false
  }

  /** The channel Dart asks over. Called for each Flutter engine the app makes. */
  fun listen(application: Application, messenger: BinaryMessenger) {
    channel =
        MethodChannel(messenger, CHANNEL).also {
          it.setMethodCallHandler { call, result ->
            when (call.method) {
              "demoToken" -> return@setMethodCallHandler result.success(demoToken)
              "start" -> start(application)
              "stop" -> stop(call.arguments == true)
              "state" -> Unit
              else -> return@setMethodCallHandler result.notImplemented()
            }
            result.success(mapOf("recording" to recording, "problem" to problem))
          }
        }
  }

  /** The SDK reports from any thread. Dart shows the last problem in the SDK section. */
  private fun failed(message: String) {
    main.post {
      problem = message
      channel?.invokeMethod("problem", message)
    }
  }
}
