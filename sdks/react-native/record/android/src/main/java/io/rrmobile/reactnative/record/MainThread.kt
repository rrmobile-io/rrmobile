package io.rrmobile.reactnative.record

import android.os.Handler
import android.os.Looper

/**
 * Runs the calls of both packages' modules on the main thread, in the order JavaScript made them
 * (specs/platforms/react-native.md, "Recording", rule 2). Every call is posted, even one made on
 * the main thread, so that no call overtakes an earlier one. The uploader's module posts here too,
 * so the calls of the two modules keep their order between them.
 */
object MainThread {
    private val handler = Handler(Looper.getMainLooper())

    /** Posts [block]. A throwable it throws goes to [onError], never to the app. */
    fun post(
        onError: (Throwable) -> Unit,
        block: () -> Unit,
    ) {
        handler.post {
            try {
                block()
            } catch (error: Throwable) {
                try {
                    onError(error)
                } catch (_: Throwable) {
                    // Reporting failed too. Nothing reaches the app (principle 5).
                }
            }
        }
    }
}
