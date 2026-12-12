package com.example.rrmobile.compose

import android.app.Application
import com.example.rrmobile.compose.sdk.Recording

/** Starts recording with the app, the way an app that ships the SDK would. */
class RrmobileApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        Recording.start(this)
    }
}
