@file:OptIn(RRMobileGuestApi::class)

package io.rrmobile.android.internal.recorder

import android.app.Application
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import io.rrmobile.android.Annotation
import io.rrmobile.android.BuildConfig
import io.rrmobile.android.Event
import io.rrmobile.android.RecordOptions
import io.rrmobile.android.guest.Guest
import io.rrmobile.android.guest.RRMobileGuestApi
import io.rrmobile.android.internal.Guests
import io.rrmobile.android.internal.IdRegistry
import io.rrmobile.android.internal.PrivacyRules
import io.rrmobile.android.internal.TreeWalker
import io.rrmobile.android.internal.events.Pipeline
import io.rrmobile.android.internal.views.windowOnScreen
import io.rrmobile.android.internal.web.WebViewRegistry

/**
 * One recording. The UI is read on the main thread; events are built and
 * handed to emit on one background thread, one at a time and in order.
 *
 * The recorder does not get told what changed. Every window reports when it draws, and a timer
 * on the main thread reads the whole UI again when something drew since the last reading. The
 * background thread compares the two readings and emits the difference.
 */
internal class Recorder(
    private val application: Application,
    options: RecordOptions,
    emit: (Event, Boolean) -> Unit,
    screenName: String?,
    /** Called when the recorder gives up after an error it cannot recover from. Ends the recording. */
    private val onFatal: (Recorder) -> Unit,
) {
    // The order matters here: checking the options reports errors, which needs the queue.
    private val mainHandler = Handler(Looper.getMainLooper())
    private val queue = EventQueue(options.errorHandler, options.emitExecutor, emit)
    private val options = checkedOptions(options, queue::report)
    private val sampling = this.options.sampling
    private val plugins =
        this.options.plugins.filter { plugin ->
            val reserved = plugin.name.startsWith("rrmobile/")
            if (reserved) queue.report(IllegalArgumentException("Plugin names that start with rrmobile/ are reserved: ${plugin.name}"))
            !reserved
        }

    // Background thread only.
    private val pipeline =
        Pipeline(this.options, plugins, queue::deliver, queue::report)
            .also { it.onTreeWanted = { guest -> Guests.wantTree(guest as Guest) } }
    private val observers = PluginObservers(plugins, application, queue, pipeline)
    private val description = RecordingDescription(application, this.options)

    /** What the guests of this recording hand over. */
    val guests = GuestEvents(this.options, queue, pipeline)

    // Everything below is used on the main thread only.
    private val ids = IdRegistry()
    private val rules = PrivacyRules(this.options, queue::report)

    /** What the pages of the recording's web views send. */
    val web = WebEvents(this.options, ids, queue, pipeline)
    private val targets = TouchTargets(application, ids)
    private val touches =
        TouchRecorder(
            sampling,
            targets::locate,
            { build -> queue.enqueue { timestamp -> pipeline.interaction(build(timestamp), timestamp) } },
            queue::report,
        )
    private val watcher = WindowWatcher(touches) { dirty = true }
    private val keyboard = KeyboardWatcher(application, ::keyboard)
    private val screenNames = ScreenNames(screenName)
    private val appLifecycle = AppLifecycle(::toForeground, ::toBackground, ::activityResumed) { started }

    private var started = false
    private var ticking = false
    private var tries = 0
    private var failures = 0
    private var dirty = true
    private var lastReadAt = 0L
    private var lastWidth = 0f
    private var lastHeight = 0f
    private var lastScreen: String? = null

    /** 0 for nothing, [FULL] for a full snapshot at the next reading, [CHECKOUT] for one that is a checkout. */
    private var force = 0

    private val tick =
        object : Runnable {
            override fun run() {
                ticking = false
                if (queue.stopped || !appLifecycle.foreground) return
                reading { onTick() }
                if (queue.stopped) return
                if (!started && ++tries >= MAX_TRIES) return
                schedule(if (started) tickEvery else FRAME_MS)
            }
        }

    /** How often the main thread looks whether something drew. */
    private val tickEvery = maxOf(MIN_TICK_MS, minOf(sampling.mutation, sampling.scroll, sampling.touchMoveCallback))

    /** Main thread. */
    fun start() {
        application.registerActivityLifecycleCallbacks(appLifecycle)
        observers.start()
        schedule(0)
    }

    /** Any thread, also from inside emit. No call to emit begins after this returns. */
    fun stop() {
        if (!queue.stop()) return
        application.unregisterActivityLifecycleCallbacks(appLifecycle)
        mainHandler.post {
            mainHandler.removeCallbacks(tick)
            watcher.stop()
            targets.tree = null
        }
        queue.close { observers.stop() }
    }

    /** Any thread. */
    fun takeFullSnapshot(isCheckout: Boolean) {
        mainHandler.post {
            if (!started || queue.stopped) return@post
            force = maxOf(force, if (isCheckout) CHECKOUT else FULL)
            reading { read() }
        }
    }

    /** Any thread. */
    fun setScreenName(name: String) {
        val rename =
            Runnable {
                if (!queue.stopped) screenNames.give(name)
            }
        // On the main thread the name holds at once. An app that names its first screen while
        // it builds that screen then starts its recording with the name, not with the activity's.
        // The reading itself always waits: the call may come from the middle of a composition.
        if (Looper.myLooper() == Looper.getMainLooper()) rename.run() else mainHandler.post(rename)
        mainHandler.post {
            // A new name is a new screen: this reading emits a meta event and a full snapshot.
            if (!queue.stopped && started) reading { read() }
        }
    }

    /** Any thread. */
    fun addCustomEvent(
        tag: String,
        payload: Any?,
    ) {
        queue.enqueue { timestamp -> pipeline.extra(Pipeline.EVENT_CUSTOM, linkedMapOf("tag" to tag, "payload" to payload), timestamp) }
    }

    /** Any thread. */
    fun addAnnotation(annotation: Annotation) {
        val data =
            when (annotation) {
                is Annotation.Caption -> {
                    linkedMapOf<String, Any?>("type" to "caption").also { map ->
                        annotation.text?.let { map["text"] = it }
                    }
                }

                // A timeline marker with no text is ignored.
                is Annotation.TimelineMarker -> {
                    if (annotation.text.isEmpty()) {
                        return
                    } else {
                        linkedMapOf<String, Any?>(
                            "type" to "timelineMarker",
                            "text" to annotation.text,
                        )
                    }
                }
            }
        queue.enqueue { timestamp -> pipeline.extra(Pipeline.EVENT_ANNOTATION, data, timestamp) }
    }

    private fun toForeground() {
        if (started) {
            lifecycle("foreground")
            // Back in the foreground: a checkout as soon as the UI can be read.
            force = CHECKOUT
        }
        dirty = true
        tries = 0
        schedule(0)
    }

    private fun toBackground() {
        mainHandler.removeCallbacks(tick)
        ticking = false
        lifecycle("background")
    }

    private fun activityResumed() {
        dirty = true
        // The app may have had no UI when record was called. Try again now that it has.
        if (!started) tries = 0
        schedule(0)
    }

    private fun lifecycle(state: String) {
        queue.enqueue { timestamp ->
            pipeline
                .extra(
                    Pipeline.EVENT_PLUGIN,
                    linkedMapOf("plugin" to "rrmobile/lifecycle@1", "payload" to linkedMapOf("state" to state)),
                    timestamp,
                )
        }
    }

    private fun keyboard(
        visible: Boolean,
        height: Float,
        language: String?,
    ) {
        val payload = linkedMapOf<String, Any?>("visible" to visible, "height" to height)
        if (language != null) payload["language"] = language
        queue.enqueue { timestamp ->
            pipeline.extra(
                Pipeline.EVENT_PLUGIN,
                linkedMapOf("plugin" to "rrmobile/keyboard@1", "payload" to payload),
                timestamp,
            )
        }
    }

    private fun schedule(delay: Long) {
        if (queue.stopped || !appLifecycle.foreground) return
        if (ticking) {
            if (delay > 0) return
            mainHandler.removeCallbacks(tick)
        }
        ticking = true
        if (delay <= 0) mainHandler.post(tick) else mainHandler.postDelayed(tick, delay)
    }

    private fun onTick() {
        val now = SystemClock.uptimeMillis()
        val current = WindowRoots.list()
        if (current != watcher.windows) dirty = true
        watcher.look(current)
        if (!started) {
            // The recording does not begin with an empty Flutter screen: the reading waits for
            // the subtree of a guest that is on the screen, for at most 300 ms.
            if (Guests.waiting(now)) {
                tries--
                return
            }
            read()
            return
        }
        touches.tick(System.currentTimeMillis())
        keyboard.look(watcher.windows)
        if ((dirty || force != 0) && now - lastReadAt >= sampling.mutation) {
            // So does a reading after a guest joined a recording that had begun, as when native
            // code starts the recording and Dart attaches later: its snapshot holds the guest's screen.
            if (Guests.waiting(now)) return
            read()
        } else {
            queue.enqueue { timestamp -> pipeline.tick(timestamp) }
        }
    }

    /**
     * Reads the UI and queues what follows from it: the first meta event and full snapshot, a
     * checkout, or the changes since the last reading. Does nothing while there is no UI.
     */
    private fun read() {
        val current = WindowRoots.list()
        watcher.look(current)
        // The frontmost activity's window gives the root its size. A dialog's content also
        // leads back to an activity, so the test is whether the view is that activity's own window.
        val main = current.lastOrNull { activityOf(it)?.window?.decorView === it } ?: current.firstOrNull() ?: return
        val activity = activityOf(main)
        if (activity != null) appLifecycle.add(activity)

        val screen = screenNames.of(activity, appLifecycle.resumed?.get())

        val metrics = application.resources.displayMetrics
        val walker =
            targets.walker?.takeIf { it.density == metrics.density }
                ?: TreeWalker(ids, metrics.density, rules, options).also { targets.walker = it }
        // A full snapshot that was asked for makes every PNG again: a tint set on a drawable
        // itself, and not through its view, is not seen otherwise (feature spec 005, rule 17).
        if (force != 0) walker.pictures.forget()
        dirty = false
        lastReadAt = SystemClock.uptimeMillis()
        val root = walker.walk(current, main)
        // Which toolkits this reading recorded. It goes into the meta event of the snapshot
        // that holds this tree, also one the pipeline writes later as a checkout.
        val toolkit = walker.toolkit
        val guestsOnly = walker.guestsOnly
        windowOnScreen(main, targets.origin)
        targets.tree = root

        val resized = started && (root.width != lastWidth || root.height != lastHeight)
        val renamed = started && screen != lastScreen
        val full = !started || resized || renamed || force != 0
        val isCheckout = started && (resized || renamed || force == CHECKOUT)
        lastWidth = root.width
        lastHeight = root.height
        lastScreen = screen
        force = 0
        started = true
        if (!full) {
            queue.enqueue { timestamp -> pipeline.update(root, timestamp, toolkit, guestsOnly) }
        } else {
            val meta =
                linkedMapOf<String, Any?>(
                    "href" to screen,
                    "width" to root.width,
                    "height" to root.height,
                    "rrmobile" to description.of(toolkit),
                )
            queue.enqueue { timestamp ->
                if (resized) {
                    pipeline
                        .interaction(
                            linkedMapOf("source" to Pipeline.SOURCE_RESIZE, "width" to root.width, "height" to root.height),
                            timestamp,
                        )
                }
                pipeline.snapshot(root, meta, timestamp, isCheckout, guestsOnly)
            }
        }
        // After the UI it read, so a web view's events follow its wireframe.
        WebViewRegistry.afterRead(this, walker.webViews)
    }

    /** Any thread. An error of a recorded web view, for the app's errorHandler. */
    fun reportError(error: Throwable) = queue.report(error)

    /** Main thread. */
    fun guestLeft(guest: Guest) {
        guests.left(guest)
        guestsChanged()
    }

    /** Main thread. A guest got a view, lost it or joined: the next reading says so. */
    fun guestsChanged() {
        dirty = true
        schedule(0)
    }

    /**
     * Reads the UI. A reading that fails is reported and tried again at the next tick. When it
     * keeps failing, or fails in a way that will not change (a Compose release whose insides
     * this SDK cannot read gives a LinkageError), the recording stops as if stop had been called.
     */
    private inline fun reading(block: () -> Unit) {
        try {
            block()
            failures = 0
        } catch (error: Throwable) {
            queue.report(error)
            if (error is LinkageError || ++failures >= MAX_FAILURES) onFatal(this)
        }
    }

    companion object {
        const val FORMAT_VERSION = 1

        /** `VERSION_NAME` in gradle.properties, which Gradle writes into BuildConfig. */
        const val SDK_VERSION = BuildConfig.SDK_VERSION
        private const val FULL = 1
        private const val CHECKOUT = 2
        private const val MAX_TRIES = 120
        private const val MAX_FAILURES = 5
        private const val FRAME_MS = 16L
        private const val MIN_TICK_MS = 16L
    }
}
