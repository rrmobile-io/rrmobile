package io.rrmobile.demo.kmp

import android.app.Application
import io.rrmobile.demo.kmp.sdk.Recording

/**
 * The Android entry point, and the one place on Android where the SDK's uploader is started,
 * through [AndroidRecorder]: it takes the Application, which only Android code has.
 *
 * The recording starts with the app, the way an app that ships the SDK would start it.
 */
class KmpApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        Recording.recorder = AndroidRecorder(this)
        Recording.start()
    }
}
