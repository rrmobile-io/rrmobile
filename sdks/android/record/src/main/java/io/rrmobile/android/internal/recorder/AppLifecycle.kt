package io.rrmobile.android.internal.recorder

import android.app.Activity
import android.app.Application
import android.os.Bundle
import java.lang.ref.WeakReference
import java.util.Collections
import java.util.WeakHashMap

/**
 * Follows the activities of the app: which are started, which one is resumed, and whether the app
 * is in the foreground. Main thread only.
 */
internal class AppLifecycle(
    private val onForeground: () -> Unit,
    private val onBackground: () -> Unit,
    private val onResumed: () -> Unit,
    /** Whether the recording has begun. Until then the app does not count as being in the background. */
    private val hasBegun: () -> Boolean,
) : Application.ActivityLifecycleCallbacks {
    var foreground = true
        private set

    /** The activity the platform resumed last, while it stays resumed. */
    var resumed: WeakReference<Activity>? = null
        private set
    private val startedActivities: MutableSet<Activity> = Collections.newSetFromMap(WeakHashMap())

    /** Notes an activity that was started before the recording. */
    fun add(activity: Activity) {
        startedActivities.add(activity)
    }

    override fun onActivityStarted(activity: Activity) {
        startedActivities.add(activity)
        if (!foreground) {
            foreground = true
            onForeground()
        }
    }

    override fun onActivityResumed(activity: Activity) {
        startedActivities.add(activity)
        resumed = WeakReference(activity)
        onResumed()
    }

    override fun onActivityStopped(activity: Activity) {
        startedActivities.remove(activity)
        // An activity that is rebuilt for a new configuration stops for a moment. That is not the background.
        val wasLast = startedActivities.isEmpty() && !activity.isChangingConfigurations
        if (foreground && hasBegun() && wasLast) {
            foreground = false
            onBackground()
        }
    }

    override fun onActivityCreated(
        activity: Activity,
        savedInstanceState: Bundle?,
    ) {}

    override fun onActivityPaused(activity: Activity) {
        if (resumed?.get() === activity) resumed = null
    }

    override fun onActivitySaveInstanceState(
        activity: Activity,
        outState: Bundle,
    ) {}

    override fun onActivityDestroyed(activity: Activity) {
        startedActivities.remove(activity)
    }
}
