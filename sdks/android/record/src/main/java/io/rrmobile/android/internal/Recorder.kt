@file:OptIn(RRMobileGuestApi::class)

package io.rrmobile.android.internal

import android.app.Activity
import android.app.Application
import android.content.Context
import android.content.ContextWrapper
import android.graphics.Rect
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.view.View
import android.view.ViewTreeObserver
import android.view.Window
import android.view.WindowInsets
import android.webkit.WebView
import io.rrmobile.android.Annotation
import io.rrmobile.android.BuildConfig
import io.rrmobile.android.Event
import io.rrmobile.android.RecordOptions
import io.rrmobile.android.RecordPlugin
import io.rrmobile.android.Sampling
import io.rrmobile.android.guest.Guest
import io.rrmobile.android.guest.RRMobileGuestApi
import java.lang.ref.WeakReference
import java.util.Collections
import java.util.WeakHashMap
import java.util.concurrent.CountDownLatch
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.RejectedExecutionException
import java.util.concurrent.TimeUnit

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
    private val emit: (Event, Boolean) -> Unit,
    screenName: String?,
    /** Called when the recorder gives up after an error it cannot recover from. Ends the recording. */
    private val onFatal: (Recorder) -> Unit,
) {
    // The order matters here: checking the options reports errors, which needs the handler and the worker.
    private val errorHandler = options.errorHandler
    private val mainHandler = Handler(Looper.getMainLooper())

    @Volatile
    private var workerThread: Thread? = null
    private val worker: ExecutorService =
        Executors.newSingleThreadExecutor { task ->
            Thread(task, "rrmobile-recorder").apply { isDaemon = true }.also { workerThread = it }
        }
    private val options = checked(options)
    private val sampling = this.options.sampling
    private val plugins =
        this.options.plugins.filter { plugin ->
            val reserved = plugin.name.startsWith("rrmobile/")
            if (reserved) report(IllegalArgumentException("Plugin names that start with rrmobile/ are reserved: ${plugin.name}"))
            !reserved
        }

    // Background thread only.
    private val pipeline =
        Pipeline(this.options, plugins, ::deliver, ::report).also { it.onTreeWanted = { guest -> Guests.wantTree(guest as Guest) } }

    /** What the guest's code that started this recording says about it, or null (feature spec 012, rule 48). */
    private val startedBy = Guests.next.also { Guests.next = null }

    /** When the first reading began to wait for a guest's subtree. */
    private val pluginStops = ArrayList<() -> Unit>()
    private val webPages = WebPages(this.options.transformImageUrlFn, ::report)

    /** The message that starts rrweb in a recorded page, with this recording's options (feature 004). Main thread. */
    val pageStart: String by lazy(LazyThreadSafetyMode.NONE) { WebPageOptions.start(this.options) }

    /** Held while emit runs, and while stop sets [stopped], so no call to emit begins after stop returns. */
    private val emitLock = Any()

    /** Orders the queue: an event's timestamp is taken while it is put on the queue. */
    private val queueLock = Any()
    private var lastTimestamp = 0L

    @Volatile
    private var stopped = false

    // Everything below is used on the main thread only.
    private val ids = IdRegistry()
    private val rules = PrivacyRules(this.options, ::report)
    private var walker: TreeWalker? = null
    private val touches =
        TouchRecorder(sampling, ::locate, { build -> enqueue { timestamp -> pipeline.interaction(build(timestamp), timestamp) } }, ::report)

    private var started = false
    private var foreground = true
    private var ticking = false
    private var tries = 0
    private var failures = 0
    private var dirty = true
    private var lastReadAt = 0L
    private var windows: List<View> = emptyList()
    private var lastTree: Wireframe? = null
    private var lastWidth = 0f
    private var lastHeight = 0f
    private var lastScreen: String? = null
    private val origin = IntArray(2)
    private val location = IntArray(2)
    private val frame = Rect()

    /** 0 for nothing, [FULL] for a full snapshot at the next reading, [CHECKOUT] for one that is a checkout. */
    private var force = 0

    /** The name given with setScreenName. It holds until another activity comes to the front. */
    private var screenName: String? = screenName
    private var screenNameFor: WeakReference<Activity>? = null

    /** The activity the platform resumed last, while it stays resumed. */
    private var resumed: WeakReference<Activity>? = null

    private var keyboardVisible = false
    private var keyboardHeight = 0f
    private val startedActivities: MutableSet<Activity> = Collections.newSetFromMap(WeakHashMap())

    private val onDraw = ViewTreeObserver.OnDrawListener { dirty = true }
    private val listening = HashSet<View>()

    private val tick =
        object : Runnable {
            override fun run() {
                ticking = false
                if (stopped || !foreground) return
                reading { onTick() }
                if (stopped) return
                if (!started && ++tries >= MAX_TRIES) return
                schedule(if (started) tickEvery else FRAME_MS)
            }
        }

    /** How often the main thread looks whether something drew. */
    private val tickEvery = maxOf(MIN_TICK_MS, minOf(sampling.mutation, sampling.scroll, sampling.touchMoveCallback))

    private val lifecycle =
        object : Application.ActivityLifecycleCallbacks {
            override fun onActivityStarted(activity: Activity) {
                startedActivities.add(activity)
                if (!foreground) {
                    foreground = true
                    if (started) {
                        lifecycle("foreground")
                        // Back in the foreground: a checkout as soon as the UI can be read.
                        force = CHECKOUT
                    }
                    dirty = true
                    tries = 0
                    schedule(0)
                }
            }

            override fun onActivityResumed(activity: Activity) {
                startedActivities.add(activity)
                resumed = WeakReference(activity)
                dirty = true
                // The app may have had no UI when record was called. Try again now that it has.
                if (!started) tries = 0
                schedule(0)
            }

            override fun onActivityStopped(activity: Activity) {
                startedActivities.remove(activity)
                // An activity that is rebuilt for a new configuration stops for a moment. That is not the background.
                if (foreground && started && startedActivities.isEmpty() && !activity.isChangingConfigurations) {
                    foreground = false
                    mainHandler.removeCallbacks(tick)
                    ticking = false
                    lifecycle("background")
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

    /** Main thread. */
    fun start() {
        application.registerActivityLifecycleCallbacks(lifecycle)
        if (plugins.isNotEmpty()) {
            enqueue {
                for (plugin in plugins) {
                    val observer = plugin.observer ?: continue
                    try {
                        pluginStops.add(observer({ payload -> plugin(plugin, payload) }, application, plugin.options))
                    } catch (error: Throwable) {
                        report(error)
                    }
                }
            }
        }
        schedule(0)
    }

    /** Any thread, also from inside emit. No call to emit begins after this returns. */
    fun stop() {
        synchronized(emitLock) {
            if (stopped) return
            stopped = true
        }
        application.unregisterActivityLifecycleCallbacks(lifecycle)
        mainHandler.post {
            mainHandler.removeCallbacks(tick)
            for (view in listening) removeDrawListener(view)
            listening.clear()
            touches.detachAll()
            lastTree = null
        }
        try {
            worker.execute {
                for (stopObserver in pluginStops) {
                    try {
                        stopObserver()
                    } catch (error: Throwable) {
                        report(error)
                    }
                }
                pluginStops.clear()
            }
        } catch (_: RejectedExecutionException) {
        }
        worker.shutdown()
    }

    /** Any thread. */
    fun takeFullSnapshot(isCheckout: Boolean) {
        mainHandler.post {
            if (!started || stopped) return@post
            force = maxOf(force, if (isCheckout) CHECKOUT else FULL)
            reading { read() }
        }
    }

    /** Any thread. */
    fun setScreenName(name: String) {
        val rename =
            Runnable {
                if (!stopped) {
                    screenName = name
                    screenNameFor = null
                }
            }
        // On the main thread the name holds at once. An app that names its first screen while
        // it builds that screen then starts its recording with the name, not with the activity's.
        // The reading itself always waits: the call may come from the middle of a composition.
        if (Looper.myLooper() == Looper.getMainLooper()) rename.run() else mainHandler.post(rename)
        mainHandler.post {
            // A new name is a new screen: this reading emits a meta event and a full snapshot.
            if (!stopped && started) reading { read() }
        }
    }

    /** Any thread. */
    fun addCustomEvent(
        tag: String,
        payload: Any?,
    ) {
        enqueue { timestamp -> pipeline.extra(Pipeline.EVENT_CUSTOM, linkedMapOf("tag" to tag, "payload" to payload), timestamp) }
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
        enqueue { timestamp -> pipeline.extra(Pipeline.EVENT_ANNOTATION, data, timestamp) }
    }

    private fun plugin(
        plugin: RecordPlugin,
        payload: Any?,
    ) {
        enqueue { timestamp ->
            pipeline.extra(Pipeline.EVENT_PLUGIN, linkedMapOf("plugin" to plugin.name, "payload" to payload), timestamp)
        }
    }

    private fun lifecycle(state: String) {
        enqueue { timestamp ->
            pipeline
                .extra(
                    Pipeline.EVENT_PLUGIN,
                    linkedMapOf("plugin" to "rrmobile/lifecycle@1", "payload" to linkedMapOf("state" to state)),
                    timestamp,
                )
        }
    }

    private fun schedule(delay: Long) {
        if (stopped || !foreground) return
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
        if (current != windows) {
            windows = current
            dirty = true
            watch(current)
        }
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
        keyboard()
        if ((dirty || force != 0) && now - lastReadAt >= sampling.mutation) {
            // So does a reading after a guest joined a recording that had begun, as when native
            // code starts the recording and Dart attaches later: its snapshot holds the guest's screen.
            if (Guests.waiting(now)) return
            read()
        } else {
            enqueue { timestamp -> pipeline.tick(timestamp) }
        }
    }

    /** Listens for draws on every window, and for touches on every window that has a callback. */
    private fun watch(current: List<View>) {
        val gone = listening.filter { it !in current }
        for (view in gone) {
            removeDrawListener(view)
            listening.remove(view)
        }
        for (view in current) {
            if (listening.add(view)) {
                val observer = view.viewTreeObserver
                if (observer.isAlive) observer.addOnDrawListener(onDraw)
            }
        }
        touches.attach(current, ::windowOf)
    }

    private fun removeDrawListener(view: View) {
        try {
            val observer = view.viewTreeObserver
            if (observer.isAlive) observer.removeOnDrawListener(onDraw)
        } catch (_: Throwable) {
            // A window that is drawing right now. It is going away, and its listener with it.
        }
    }

    /**
     * Reads the UI and queues what follows from it: the first meta event and full snapshot, a
     * checkout, or the changes since the last reading. Does nothing while there is no UI.
     */
    private fun read() {
        val current = WindowRoots.list()
        if (current != windows) {
            windows = current
            watch(current)
        }
        // The frontmost activity's window gives the root its size. A dialog's content also
        // leads back to an activity, so the test is whether the view is that activity's own window.
        val main = current.lastOrNull { activityOf(it)?.window?.decorView === it } ?: current.firstOrNull() ?: return
        val activity = activityOf(main)
        if (activity != null) startedActivities.add(activity)

        // A name set by hand belongs to one activity: the one the platform has resumed, or else
        // the one whose window is in front. The two differ for a moment when an activity closes:
        // the one below is resumed while the closing one still has its window on top. A name
        // set in that moment waits until its activity's window is in front.
        val owner = screenNameFor?.get()
        val resumedNow = resumed?.get()
        if (screenName != null) {
            if (screenNameFor == null) {
                screenNameFor = WeakReference(resumedNow ?: activity)
            } else if (owner !== activity && owner !== resumedNow) {
                // Another activity came to the front: the platform reports a new screen.
                screenName = null
                screenNameFor = null
            }
        }
        val screen = screenName?.takeIf { screenNameFor?.get() === activity } ?: activity?.javaClass?.simpleName.orEmpty()

        val metrics = application.resources.displayMetrics
        val walker =
            walker?.takeIf { it.density == metrics.density }
                ?: TreeWalker(ids, metrics.density, rules, options.inlineIconSize).also { walker = it }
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
        main.getLocationOnScreen(origin)
        lastTree = root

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
            enqueue { timestamp -> pipeline.update(root, timestamp, toolkit, guestsOnly) }
        } else {
            val meta =
                linkedMapOf<String, Any?>(
                    "href" to screen,
                    "width" to root.width,
                    "height" to root.height,
                    "rrmobile" to describeRecording(toolkit),
                )
            enqueue { timestamp ->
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

    /** Main thread. An event of the page in [webView], as the message the page sent (feature 004). */
    fun webEvent(
        webView: WebView,
        message: String,
    ) {
        val id = webId(webView)
        enqueue { timestamp -> webPages.event(id, message)?.let { web(it, timestamp) } }
    }

    /** Main thread. The page in [webView] is no longer recorded. */
    fun webLeft(webView: WebView) {
        val id = webId(webView)
        enqueue { timestamp -> web(webPages.left(id), timestamp) }
    }

    /** The wireframe a web view's page events belong to: the guest's, for a web view inside what a guest shows (feature spec 012, rule 42). */
    private fun webId(webView: WebView): Number = Guests.webId(webView) ?: ids.of(webView)

    /** A web page event: a plugin event, which does not count towards a checkout (specs/format/events.md#web-pages). */
    private fun web(
        payload: Map<String, Any?>,
        timestamp: Long,
    ) {
        pipeline.extra(Pipeline.EVENT_PLUGIN, linkedMapOf("plugin" to WEB_PLUGIN, "payload" to payload), timestamp)
    }

    /** Any thread. An error of a recorded web view, for the app's errorHandler. */
    fun reportError(error: Throwable) = report(error)

    /** The `rrmobile` object of a meta event: where the recording was made, and which toolkits the reading recorded. */
    private fun describeRecording(toolkit: String): Map<String, Any?> {
        val configuration = application.resources.configuration
        val map =
            linkedMapOf<String, Any?>(
                "version" to FORMAT_VERSION,
                "platform" to (startedBy?.platform ?: "android"),
                "toolkit" to toolkit,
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
        if (startedBy != null) {
            // What the guest's code gave wins over what the platform says (rule 50).
            startedBy.appVersion?.let { map["appVersion"] = it }
            startedBy.appBuild?.let { map["appBuild"] = it }
            map["os"] = "android"
        }
        map["osVersion"] = Build.VERSION.RELEASE.orEmpty()
        map["apiLevel"] = Build.VERSION.SDK_INT
        map["density"] = application.resources.displayMetrics.density
        map["layoutDirection"] = if (configuration.layoutDirection == View.LAYOUT_DIRECTION_RTL) "rtl" else "ltr"
        DeviceFonts.get().takeIf { it.isNotEmpty() }?.let { map["fonts"] = it }
        if (options.includePii) map["deviceModel"] = Build.MODEL.orEmpty()
        map["locale"] = configuration.locales[0].toLanguageTag()
        return map
    }

    /**
     * The topmost recorded wireframe under a point of [window], given in that window's pixels.
     * [out] receives the point measured from the root wireframe, in points.
     */
    private fun locate(
        window: View,
        x: Float,
        y: Float,
        out: FloatArray,
    ): Int {
        val density = walker?.density ?: application.resources.displayMetrics.density
        window.getLocationOnScreen(location)
        out[0] = Math.round((location[0] - origin[0] + x) / density * 10f) / 10f
        out[1] = Math.round((location[1] - origin[1] + y) / density * 10f) / 10f
        val root = lastTree ?: return IdRegistry.ROOT_ID
        val windowId = ids.peek(window) ?: return IdRegistry.ROOT_ID
        val wireframe = root.children?.firstOrNull { it.id == windowId } ?: return IdRegistry.ROOT_ID
        return try {
            val walker = walker ?: return wireframe.id
            val found = under(walker, wireframe, x, y) ?: return wireframe.id
            // A touch on the view of a guest is the guest's to hand over (feature spec 012, rule 23).
            if (found.guest != null) TouchRecorder.GUEST else found.id
        } catch (_: Throwable) {
            // The view left between the reading and the touch.
            wireframe.id
        }
    }

    /** The deepest wireframe inside [wireframe] that contains the point, looking at the frontmost child first. */
    private fun under(
        walker: TreeWalker,
        wireframe: Wireframe,
        x: Float,
        y: Float,
    ): Wireframe? {
        val children = wireframe.children ?: return null
        for (index in children.indices.reversed()) {
            val child = children[index]
            if (!walker.contains(child.box, x, y)) continue
            return under(walker, child, x, y) ?: child
        }
        return null
    }

    // The guests (feature spec 012).

    /** Main thread. The options that are data, for a guest that joins a recording native code started (rule 30). */
    fun guestOptions(): Map<String, Any?> {
        fun selectors(list: List<Any>): List<Any?> =
            list.mapNotNull { matcher ->
                when (matcher) {
                    is String -> matcher
                    is Regex -> linkedMapOf("pattern" to matcher.pattern)
                    else -> null
                }
            }
        return linkedMapOf(
            "maskAllInputs" to options.maskAllInputs,
            "maskInputOptions" to options.maskInputOptions.entries.associate { it.key.key to it.value },
            "maskTextKeywords" to options.maskTextKeywords,
            "maskTextPatterns" to options.maskTextPatterns.map { it.pattern },
            "blockSelector" to selectors(options.blockSelector),
            "ignoreSelector" to selectors(options.ignoreSelector),
            "maskTextSelector" to selectors(options.maskTextSelector),
            "inlineIconSize" to options.inlineIconSize,
            "includePii" to options.includePii,
            "sampling" to
                linkedMapOf(
                    "touchMove" to sampling.touchMove,
                    "touchMoveCallback" to sampling.touchMoveCallback,
                    "touchInteraction" to sampling.touchInteraction,
                    "touchInteractions" to sampling.touchInteractions.entries.associate { it.key.number to it.value },
                    "scroll" to sampling.scroll,
                    "input" to if (sampling.input == io.rrmobile.android.InputSampling.Last) "last" else "all",
                    "mutation" to sampling.mutation,
                ),
        )
    }

    /** Main thread. A guest got a view, lost it or joined: the next reading says so. */
    fun guestsChanged() {
        dirty = true
        schedule(0)
    }

    /** Main thread. */
    fun guestLeft(guest: Guest) {
        enqueue { timestamp -> pipeline.guestLeft(guest, timestamp) }
        guestsChanged()
    }

    /** Any thread. */
    fun guestTree(
        guest: Guest,
        node: Map<String, Any?>?,
        toolkit: String,
    ) {
        enqueue { timestamp -> pipeline.guestTree(guest, node, toolkit, timestamp) }
    }

    /** Any thread. */
    fun guestChange(
        guest: Guest,
        data: Map<String, Any?>,
    ) {
        val placed =
            try {
                place(guest, data)
            } catch (_: Throwable) {
                return
            }
        enqueue { timestamp -> pipeline.guestChange(guest, placed, timestamp) }
    }

    /** Any thread. */
    fun guestPlugin(
        name: String,
        payload: Any?,
    ) {
        enqueue { timestamp -> pipeline.extra(Pipeline.EVENT_PLUGIN, linkedMapOf("plugin" to name, "payload" to payload), timestamp) }
    }

    /**
     * The places of a guest's touches are measured in its view. In the recording they are
     * measured from the root wireframe, as every touch is.
     */
    private fun place(
        guest: Guest,
        data: Map<String, Any?>,
    ): Map<String, Any?> {
        val left = guest.originX
        val top = guest.originY
        if (left == 0f && top == 0f) return data

        fun moved(map: Map<*, *>): Map<String, Any?> {
            val out = LinkedHashMap<String, Any?>(map.size)
            for ((key, value) in map) {
                out[key.toString()] =
                    when (key) {
                        "x" -> if (value is Number) Math.round((value.toDouble() + left) * 10.0) / 10.0 else value
                        "y" -> if (value is Number) Math.round((value.toDouble() + top) * 10.0) / 10.0 else value
                        else -> value
                    }
            }
            return out
        }
        return when ((data["source"] as? Number)?.toInt()) {
            Pipeline.SOURCE_INTERACTION -> {
                if (data.containsKey("x")) moved(data) else data
            }

            Pipeline.SOURCE_TOUCH_MOVE -> {
                val out = LinkedHashMap<String, Any?>(data)
                out["positions"] = (data["positions"] as? List<*>)?.map { if (it is Map<*, *>) moved(it) else it }
                out
            }

            else -> {
                data
            }
        }
    }

    /** Emits a keyboard event when the on-screen keyboard opens, closes or changes height. */
    private fun keyboard() {
        val main = windows.lastOrNull { activityOf(it)?.window?.decorView === it } ?: return
        val insets = main.rootWindowInsets ?: return
        val pixels: Int
        if (Build.VERSION.SDK_INT >= 30) {
            pixels = if (insets.isVisible(WindowInsets.Type.ime())) insets.getInsets(WindowInsets.Type.ime()).bottom else 0
        } else {
            // Before Android 11 the system does not say where the keyboard is. It is what
            // covers the bottom of the window beyond the navigation bar.
            main.getWindowVisibleDisplayFrame(frame)
            main.getLocationOnScreen(location)
            val covered = location[1] + main.height - frame.bottom

            @Suppress("DEPRECATION")
            val bars = insets.stableInsetBottom
            pixels = if (covered - bars > main.height / 8) covered else 0
        }
        val visible = pixels > 0
        val height = Math.round(pixels / application.resources.displayMetrics.density * 10f) / 10f
        if (visible == keyboardVisible && height == keyboardHeight) return
        keyboardVisible = visible
        keyboardHeight = height
        enqueue { timestamp ->
            pipeline.extra(
                Pipeline.EVENT_PLUGIN,
                linkedMapOf("plugin" to "rrmobile/keyboard@1", "payload" to linkedMapOf("visible" to visible, "height" to height)),
                timestamp,
            )
        }
    }

    /**
     * Puts a task on the background thread's queue. The timestamp is taken here, under a lock,
     * so events are queued in the order of their timestamps whatever thread they come from.
     */
    private fun enqueue(task: (timestamp: Long) -> Unit) {
        synchronized(queueLock) {
            if (stopped) return
            lastTimestamp = maxOf(lastTimestamp, System.currentTimeMillis())
            val timestamp = lastTimestamp
            try {
                worker.execute { guarded { task(timestamp) } }
            } catch (_: RejectedExecutionException) {
                // Stopped between the check and the hand-over. Nothing to deliver.
            }
        }
    }

    /** Hands one event to emit. Background thread. */
    private fun deliver(
        event: Event,
        isCheckout: Boolean,
    ) {
        val executor = options.emitExecutor
        if (executor == null) {
            call(event, isCheckout)
            return
        }
        // Whatever the executor, events reach emit one at a time and in order.
        val done = CountDownLatch(1)
        try {
            executor.execute {
                try {
                    call(event, isCheckout)
                } finally {
                    done.countDown()
                }
            }
        } catch (error: Throwable) {
            report(error)
            return
        }
        while (!stopped && !done.await(100, TimeUnit.MILLISECONDS)) {
            // Waiting for the app's executor to run emit.
        }
    }

    private fun call(
        event: Event,
        isCheckout: Boolean,
    ) {
        synchronized(emitLock) {
            if (stopped) return
            try {
                emit(event, isCheckout)
            } catch (error: Throwable) {
                report(error)
            }
        }
    }

    /** The recorder never throws into the app. */
    private inline fun guarded(block: () -> Unit) {
        try {
            block()
        } catch (error: Throwable) {
            report(error)
        }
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
            report(error)
            if (error is LinkageError || ++failures >= MAX_FAILURES) onFatal(this)
        }
    }

    /** The error handler is called on the recorder's background thread, whichever thread the error happened on. */
    private fun report(error: Throwable) {
        val handler = errorHandler ?: return
        if (Thread.currentThread() === workerThread) {
            try {
                handler(error)
            } catch (_: Throwable) {
                // An error handler that throws must not reach the app either.
            }
            return
        }
        try {
            worker.execute {
                try {
                    handler(error)
                } catch (_: Throwable) {
                }
            }
        } catch (_: RejectedExecutionException) {
            // The recording has stopped.
        }
    }

    /** An option with an invalid value is reported and replaced by its default. */
    private fun checked(options: RecordOptions): RecordOptions {
        var result = options

        fun invalid(name: String) = report(IllegalArgumentException("Invalid value for $name; using the default"))
        options.checkoutEveryNth?.let {
            if (it <= 0) {
                invalid("checkoutEveryNth")
                result = result.copy(checkoutEveryNth = null)
            }
        }
        options.checkoutEveryNms?.let {
            if (it <= 0) {
                invalid("checkoutEveryNms")
                result = result.copy(checkoutEveryNms = null)
            }
        }
        if (options.inlineIconSize < 0) {
            invalid("inlineIconSize")
            result = result.copy(inlineIconSize = RecordOptions().inlineIconSize)
        }
        val given = options.sampling
        val defaults = Sampling()

        fun positive(
            name: String,
            value: Long,
            default: Long,
        ): Long = if (value < 0) default.also { invalid("sampling.$name") } else value
        val touchMove = given.touchMove?.let { positive("touchMove", it, defaults.touchMove ?: 50) }
        val touchMoveCallback = positive("touchMoveCallback", given.touchMoveCallback, defaults.touchMoveCallback)
        val scroll = positive("scroll", given.scroll, defaults.scroll)
        val mutation = positive("mutation", given.mutation, defaults.mutation)
        if (touchMove != given.touchMove || touchMoveCallback != given.touchMoveCallback || scroll != given.scroll ||
            mutation != given.mutation
        ) {
            result =
                result.copy(
                    sampling =
                        Sampling(
                            touchMove,
                            touchMoveCallback,
                            given.touchInteraction,
                            given.touchInteractions,
                            scroll,
                            given.input,
                            mutation,
                        ),
                )
        }
        return result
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

    /**
     * The window a root view belongs to. An activity gives its own. A dialog's is in a private
     * field of its root view; a popup has none, so touches on a popup are not recorded.
     */
    private fun windowOf(view: View): Window? {
        activityOf(view)?.window?.let { if (it.decorView === view) return it }
        var type: Class<*>? = view.javaClass
        while (type != null && type != View::class.java) {
            try {
                val field = type.getDeclaredField("mWindow")
                field.isAccessible = true
                return field.get(view) as? Window
            } catch (_: Throwable) {
                type = type.superclass
            }
        }
        return null
    }

    companion object {
        const val FORMAT_VERSION = 1

        /** `VERSION_NAME` in gradle.properties, which Gradle writes into BuildConfig. */
        const val SDK_VERSION = BuildConfig.SDK_VERSION
        const val WEB_PLUGIN = "rrmobile/web@1"
        private const val FULL = 1
        private const val CHECKOUT = 2
        private const val MAX_TRIES = 120
        private const val MAX_FAILURES = 5
        private const val FRAME_MS = 16L
        private const val MIN_TICK_MS = 16L
    }
}
