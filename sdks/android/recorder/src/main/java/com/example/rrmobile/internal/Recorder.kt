package com.example.rrmobile.internal

import android.app.Activity
import android.app.Application
import android.content.Context
import android.content.ContextWrapper
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.Choreographer
import android.view.View
import com.example.rrmobile.Event
import com.example.rrmobile.RecordOptions
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.RejectedExecutionException

/**
 * One recording. The UI is read on the main thread; events are built and
 * handed to emit on one background thread, one at a time and in order.
 */
internal class Recorder(
    private val application: Application,
    private val options: RecordOptions,
    private val emit: (Event, Boolean) -> Unit,
) {
    private val mainHandler = Handler(Looper.getMainLooper())
    private val worker: ExecutorService = Executors.newSingleThreadExecutor { task ->
        Thread(task, "rrmobile-recorder").apply { isDaemon = true }
    }
    private val ids = IdRegistry()

    @Volatile
    private var stopped = false

    // Main thread only.
    private var started = false
    private var framesTried = 0
    private var lastTimestamp = 0L

    private val firstSnapshot = Choreographer.FrameCallback { tryFirstSnapshot() }

    private val lifecycle = object : Application.ActivityLifecycleCallbacks {
        override fun onActivityResumed(activity: Activity) {
            // The app may have had no UI when record was called. Try again now that it has.
            if (!started && !stopped) {
                framesTried = 0
                scheduleFirstSnapshot()
            }
        }

        override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) {}
        override fun onActivityStarted(activity: Activity) {}
        override fun onActivityPaused(activity: Activity) {}
        override fun onActivityStopped(activity: Activity) {}
        override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) {}
        override fun onActivityDestroyed(activity: Activity) {}
    }

    /** Main thread. */
    fun start() {
        application.registerActivityLifecycleCallbacks(lifecycle)
        scheduleFirstSnapshot()
    }

    /** Any thread. No call to emit begins after this returns. */
    fun stop() {
        if (stopped) return
        stopped = true
        application.unregisterActivityLifecycleCallbacks(lifecycle)
        mainHandler.post { Choreographer.getInstance().removeFrameCallback(firstSnapshot) }
        worker.shutdown()
    }

    /** Any thread. */
    fun takeFullSnapshot(isCheckout: Boolean) {
        mainHandler.post {
            if (started && !stopped) guarded { snapshot(isCheckout) }
        }
    }

    private fun scheduleFirstSnapshot() {
        Choreographer.getInstance().removeFrameCallback(firstSnapshot)
        Choreographer.getInstance().postFrameCallback(firstSnapshot)
    }

    /**
     * The first two events are a meta event and a full snapshot. Until a window
     * is laid out there is nothing to record, so this tries again on the next
     * frames, and after that waits for an activity to resume.
     */
    private fun tryFirstSnapshot() {
        if (started || stopped) return
        var done = false
        guarded { done = snapshot(isCheckout = false) }
        if (done) {
            started = true
        } else if (++framesTried < MAX_FRAMES_TRIED) {
            Choreographer.getInstance().postFrameCallback(firstSnapshot)
        }
    }

    /** Reads the UI and emits a meta event and a full snapshot. False when there is no UI to read. */
    private fun snapshot(isCheckout: Boolean): Boolean {
        val windows = WindowRoots.list()
        // The frontmost activity's window gives the root its size. A dialog's content also
        // leads back to an activity, so the test is whether the view is that activity's own window.
        val main = windows.lastOrNull { activityOf(it)?.window?.decorView === it } ?: windows.firstOrNull() ?: return false
        val metrics = application.resources.displayMetrics
        val root = TreeWalker(ids, metrics.density).walk(windows, main)
        val screen = activityOf(main)?.javaClass?.simpleName.orEmpty()
        val meta = linkedMapOf<String, Any?>(
            "href" to screen,
            "width" to root.width,
            "height" to root.height,
            "rrmobile" to describeRecording(),
        )
        val timestamp = now()
        deliver(isCheckout) {
            listOf(
                Event(EVENT_META, meta, timestamp),
                Event(
                    EVENT_FULL_SNAPSHOT,
                    linkedMapOf(
                        "node" to root.toMap(),
                        "initialOffset" to linkedMapOf("top" to 0, "left" to 0),
                    ),
                    timestamp,
                ),
            )
        }
        return true
    }

    /** The `rrmobile` object of a meta event: where the recording was made. */
    private fun describeRecording(): Map<String, Any?> {
        val configuration = application.resources.configuration
        val map = linkedMapOf<String, Any?>(
            "version" to FORMAT_VERSION,
            "platform" to "android",
            "toolkit" to "compose",
            "sdk" to SDK_VERSION,
        )
        try {
            val info = application.packageManager.getPackageInfo(application.packageName, 0)
            map["appVersion"] = info.versionName.orEmpty()
            @Suppress("DEPRECATION")
            map["appBuild"] = (if (Build.VERSION.SDK_INT >= 28) info.longVersionCode else info.versionCode.toLong()).toString()
        } catch (_: Exception) {
            map["appVersion"] = ""
            map["appBuild"] = ""
        }
        map["osVersion"] = Build.VERSION.RELEASE.orEmpty()
        map["apiLevel"] = Build.VERSION.SDK_INT
        map["density"] = application.resources.displayMetrics.density
        map["layoutDirection"] = if (configuration.layoutDirection == View.LAYOUT_DIRECTION_RTL) "rtl" else "ltr"
        if (options.includePii) {
            map["deviceModel"] = Build.MODEL.orEmpty()
            map["locale"] = configuration.locales[0].toLanguageTag()
        }
        return map
    }

    /** Builds the events on the background thread and hands each to emit. */
    private fun deliver(isCheckout: Boolean, build: () -> List<Event>) {
        try {
            worker.execute {
                guarded {
                    for (event in build()) {
                        if (stopped) return@guarded
                        try {
                            emit(event, isCheckout)
                        } catch (error: Throwable) {
                            report(error)
                        }
                    }
                }
            }
        } catch (_: RejectedExecutionException) {
            // Stopped between the check and the hand-over. Nothing to deliver.
        }
    }

    /** An event's timestamp is never lower than the one before it. Main thread. */
    private fun now(): Long {
        lastTimestamp = maxOf(lastTimestamp, System.currentTimeMillis())
        return lastTimestamp
    }

    /** The recorder never throws into the app. LinkageError covers a Compose release this SDK cannot read. */
    private inline fun guarded(block: () -> Unit) {
        try {
            block()
        } catch (error: Throwable) {
            report(error)
        }
    }

    private fun report(error: Throwable) {
        try {
            options.errorHandler?.invoke(error)
        } catch (_: Throwable) {
        }
    }

    /** The activity a window's content was created in. A dialog shown by an activity has one too. */
    private fun activityOf(window: View): Activity? {
        var context: Context? = window.findViewById<View>(android.R.id.content)?.context ?: window.context
        while (context is ContextWrapper) {
            if (context is Activity) return context
            context = context.baseContext
        }
        return null
    }

    companion object {
        const val FORMAT_VERSION = 1
        const val SDK_VERSION = "0.1.0"
        const val EVENT_FULL_SNAPSHOT = 2
        const val EVENT_META = 4
        private const val MAX_FRAMES_TRIED = 120
    }
}
