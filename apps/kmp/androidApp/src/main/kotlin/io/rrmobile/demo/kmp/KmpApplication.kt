package io.rrmobile.demo.kmp

import android.app.Application

/**
 * The Android entry point, and the one place on Android where the SDK's `record()` will be
 * called: it takes the Application, which only Android code has.
 *
 * sdks/kmp does not exist yet, so nothing is recorded. When it does, this class gives
 * `Recording.recorder` a PlatformRecorder that calls the SDK's uploader with this Application,
 * and starts recording with the app, the way an app that ships the SDK would.
 */
class KmpApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        // Recording.recorder = AndroidRecorder(this); Recording.start()
    }
}
