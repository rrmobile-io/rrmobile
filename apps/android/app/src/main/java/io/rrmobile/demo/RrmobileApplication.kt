package io.rrmobile.demo

import android.app.Application
import io.rrmobile.demo.sdk.Recording

/** Starts recording with the app, the way an app that ships the SDK would. */
class RrmobileApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        Recording.start(this)
    }
}
