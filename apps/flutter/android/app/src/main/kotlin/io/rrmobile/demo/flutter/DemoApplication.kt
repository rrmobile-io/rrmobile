package io.rrmobile.demo.flutter

import android.app.Application

/**
 * Starts the recording when the app starts, before any Flutter code runs. The Flutter screen joins
 * it later, when Dart calls `RRMobile.attach()` (lib/sdk/recording.dart). A build made with
 * `--dart-define=RECORDING_START=dart` starts it in Dart instead.
 */
class DemoApplication : Application() {
  override fun onCreate() {
    super.onCreate()
    if (!BuildConfig.START_IN_DART) DemoRecording.start(this)
  }
}
