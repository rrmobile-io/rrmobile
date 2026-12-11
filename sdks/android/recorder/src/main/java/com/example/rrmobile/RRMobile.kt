package com.example.rrmobile

import android.app.Application
import android.os.Looper
import com.example.rrmobile.internal.Recorder

/** The recorder's entry point. The contract is in specs/api/recorder.md. */
object RRMobile {
    private val lock = Any()
    private var active: Recorder? = null

    /**
     * Starts a recording and returns the handle that stops it.
     *
     * Must be called on the main thread. [emit] receives every event, one at a
     * time and in order, on the recorder's background thread.
     */
    @JvmStatic
    @JvmOverloads
    fun record(
        application: Application,
        options: RecordOptions = RecordOptions(),
        emit: (event: Event, isCheckout: Boolean) -> Unit,
    ): StopHandle {
        if (Looper.myLooper() != Looper.getMainLooper()) {
            report(options, IllegalStateException("RRMobile.record must be called on the main thread"))
            return StopHandle {}
        }
        val recorder = synchronized(lock) {
            if (active != null) {
                null
            } else {
                Recorder(application, options, emit).also { active = it }
            }
        }
        if (recorder == null) {
            report(options, IllegalStateException("A recording is already active"))
            return StopHandle {}
        }
        recorder.start()
        return StopHandle {
            synchronized(lock) { if (active === recorder) active = null }
            recorder.stop()
        }
    }

    /**
     * Emits a meta event and a full snapshot now. Does nothing when no
     * recording is active or its first snapshot has not been taken yet.
     */
    @JvmStatic
    @JvmOverloads
    fun takeFullSnapshot(isCheckout: Boolean = false) {
        synchronized(lock) { active }?.takeFullSnapshot(isCheckout)
    }

    private fun report(options: RecordOptions, error: Throwable) {
        try {
            options.errorHandler?.invoke(error)
        } catch (_: Throwable) {
            // An error handler that throws must not reach the app either.
        }
    }
}
