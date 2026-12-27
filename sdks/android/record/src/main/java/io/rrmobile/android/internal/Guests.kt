@file:OptIn(RRMobileGuestApi::class)

package io.rrmobile.android.internal

import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import android.view.View
import io.rrmobile.android.guest.Guest
import io.rrmobile.android.guest.GuestListener
import io.rrmobile.android.guest.GuestNativeView
import io.rrmobile.android.guest.RRMobileGuestApi
import io.rrmobile.android.internal.recorder.Recorder

/**
 * The guests that joined (feature spec 012, rule 4), and the recording they are in. A guest
 * outlives a recording: it is in each one that starts while it is here.
 */
internal object Guests {
    /** What the code that starts a recording for a guest says about it. */
    class Description(
        val platform: String,
        val appVersion: String?,
        val appBuild: String?,
    )

    private const val ID_RANGE = 1_000_000_000L
    private const val WAIT_MS = 300L
    private const val NO_GUEST_MS = 5_000L
    private const val FLUTTER_VIEW = "io.flutter.embedding.android.FlutterView"

    private val main = Handler(Looper.getMainLooper())

    /** Main thread only. */
    private val joined = ArrayList<Guest>()
    private var count = 0
    private var warned = false
    private var noGuestSince = 0L
    private var warnedHidden = false
    private val flutter = HashMap<Class<*>, Boolean>()

    @Volatile
    var recorder: Recorder? = null
        private set

    /** For the next recording, when a guest's code starts it. Main thread. */
    var next: Description? = null

    fun join(listener: GuestListener): Guest {
        count++
        val guest = Guest(count * ID_RANGE, listener)
        joined.add(guest)
        noGuestSince = 0L
        return guest
    }

    fun leave(guest: Guest) {
        if (guest.left) return
        guest.left = true
        guest.view = null
        guest.natives = emptyList()
        GuestWebs.leave(guest)
        joined.remove(guest)
        recorder?.guestLeft(guest)
    }

    fun setView(
        guest: Guest,
        view: View?,
    ) {
        if (guest.left || guest.view === view) return
        guest.view = view
        recorder?.guestsChanged()
    }

    fun options(): Map<String, Any?>? = recorder?.guests?.options()

    /**
     * Main thread. True for a window that holds a native view of a guest's and is not the window
     * of the guest's own view: Flutter draws some native views in a window of their own, which is
     * not on the screen (feature spec 012, rule 36).
     */
    fun holdsNative(window: View): Boolean {
        for (guest in joined) {
            if (guest.natives.isEmpty() || guest.view?.rootView === window) continue
            for (native in guest.natives) if (native.view.rootView === window) return true
        }
        return false
    }

    /** Main thread. True when one of the guests that joined is [wanted]. */
    fun any(wanted: (Guest) -> Boolean): Boolean {
        for (guest in joined) if (wanted(guest)) return true
        return false
    }

    /** Main thread. */
    fun setNativeViews(
        guest: Guest,
        views: List<GuestNativeView>,
    ) {
        if (guest.left) return
        guest.natives = views.toList()
        GuestWebs.named(guest, views)
        recorder?.guestsChanged()
    }

    /** The guest that [view] shows. Main thread. */
    fun of(view: View): Guest? {
        if (joined.isEmpty()) return null
        for (guest in joined) if (guest.view === view) return guest
        return null
    }

    /**
     * True for a view that shows Flutter. One with no guest is a placeholder (rule 10): nothing
     * inside it says what Flutter drew.
     */
    fun isFlutter(view: View): Boolean =
        flutter.getOrPut(view.javaClass) {
            var current: Class<*>? = view.javaClass
            var found = false
            while (current != null && current != View::class.java) {
                if (current.name == FLUTTER_VIEW) {
                    found = true
                    break
                }
                current = current.superclass
            }
            found
        }

    /**
     * One warning, when a Flutter view has been recorded with no guest for five seconds
     * (rule 10). A recording that native code starts sees the view before Dart has attached.
     */
    fun warnNoGuest() {
        if (warned) return
        val now = SystemClock.uptimeMillis()
        if (noGuestSince == 0L) noGuestSince = now
        if (now - noGuestSince < NO_GUEST_MS) return
        warned = true
        Log.w("rrmobile", "A Flutter view is recorded as a placeholder: call RRMobile.attach() in Dart to record what it shows.")
    }

    /** One warning, the first time a guest's view is hidden by a mask or an ignore of this SDK's. */
    fun warnHidden() {
        if (warnedHidden) return
        warnedHidden = true
        Log
            .w(
                "rrmobile",
                "A Flutter view under a mask or an ignore marker of the Android SDK is recorded as a placeholder: put the markers in Dart.",
            )
    }

    /**
     * True while the host waits for a guest that is on the screen and has handed over no subtree
     * yet in this recording: for at most 300 ms for each guest, from the first time it is asked
     * (feature spec 012, rule 18). Main thread.
     */
    fun waiting(now: Long): Boolean {
        var waiting = false
        for (guest in joined) {
            val view = guest.view ?: continue
            if (guest.hasTree || !view.isAttachedToWindow || !view.isShown) continue
            if (guest.waitSince == 0L) guest.waitSince = now
            if (now - guest.waitSince < WAIT_MS) waiting = true
        }
        return waiting
    }

    /** Main thread. */
    fun recordingStarted(started: Recorder) {
        recorder = started
        val options = started.guests.options()
        for (guest in joined.toList()) {
            guest.hasTree = false
            guest.waitSince = 0L
            guest.sensitiveMark.reset()
            tell(guest, options)
        }
    }

    /** Any thread. */
    fun recordingStopped(stopped: Recorder) {
        if (recorder !== stopped) return
        recorder = null
        val told =
            Runnable {
                if (recorder != null) return@Runnable
                for (guest in joined.toList()) {
                    guest.hasTree = false
                    guest.waitSince = 0L
                    tell(guest, null)
                }
            }
        if (Looper.myLooper() == Looper.getMainLooper()) told.run() else main.post(told)
    }

    /** Any thread. */
    fun wantTree(guest: Guest) {
        try {
            guest.listener.onTreeWanted()
        } catch (_: Throwable) {
            // A guest's own failure is not the recording's.
        }
    }

    private fun tell(
        guest: Guest,
        options: Map<String, Any?>?,
    ) {
        try {
            guest.listener.onRecording(options)
        } catch (_: Throwable) {
        }
    }
}
