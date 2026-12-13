package io.rrmobile.demo.sdk

import android.content.Intent
import android.os.Handler
import android.os.Looper
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue

/**
 * The live demo of www.rrmobile.io. The website runs this app in an online emulator and passes
 * it a one-time token, which reaches the app as the string extra [EXTRA] of its launch intent:
 * 32 lowercase hex characters. With it, the app opens the shop, puts the token in its
 * recording's metadata as `demo`, so the website can find the visitor's own replay by it, and
 * stops recording after [SECONDS]. Any other value is ignored, and without the extra the app
 * is unchanged.
 *
 * Demo mode is app code: the SDK and the uploader gain nothing for it.
 */
object DemoMode {
    const val EXTRA = "rrmobileDemo"

    /** How long a demo records. The website's config holds the same length: change both together. */
    const val SECONDS = 60L

    private val TOKEN = Regex("[0-9a-f]{32}")

    /** The token of the demo in progress, or null when the app is not in demo mode. */
    var token by mutableStateOf<String?>(null)
        private set

    /** The demo's minute is over and recording has stopped. The app shows a message until it is dismissed. */
    var timeUp by mutableStateOf(false)
        private set

    private val handler = Handler(Looper.getMainLooper())

    /**
     * Reads the launch intent and starts demo mode when it holds a token. Returns true in demo
     * mode. An activity recreated with the same intent, after a rotation for instance, carries
     * on with the demo in progress. Main thread.
     */
    fun begin(intent: Intent?): Boolean {
        val value = intent?.getStringExtra(EXTRA)?.takeIf(TOKEN::matches) ?: return false
        if (value == token) return true
        token = value
        timeUp = false
        Recording.joinDemo(value)
        handler.removeCallbacksAndMessages(null)
        handler.postDelayed(::end, SECONDS * 1000)
        return true
    }

    /** Hides the message that the demo is over. Nothing more is recorded. */
    fun dismiss() {
        timeUp = false
    }

    private fun end() {
        Recording.stop()
        timeUp = true
    }
}
