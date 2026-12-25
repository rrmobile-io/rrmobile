package io.rrmobile.kmp.internal

import io.rrmobile.kmp.AttachOptions
import io.rrmobile.kmp.InputKind
import io.rrmobile.kmp.InputSampling
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.Sampling
import io.rrmobile.kmp.TouchInteraction
import io.rrmobile.kmp.face.RRMobileGuestFaceProtocol
import kotlinx.cinterop.ExperimentalForeignApi
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import platform.Foundation.NSThread
import platform.darwin.DISPATCH_TIME_NOW
import platform.darwin.dispatch_after
import platform.darwin.dispatch_async
import platform.darwin.dispatch_get_main_queue
import platform.darwin.dispatch_time
import kotlin.concurrent.AtomicInt
import kotlin.concurrent.AtomicReference
import kotlin.time.Clock
import kotlin.time.ExperimentalTime

/**
 * What the Compose screens are read with while they are attached to the iOS SDK's recording
 * (feature spec 014, rules 18, 19 and 31).
 */
@RRMobileInternalApi
public class Attachment(
    /** The options that are Kotlin code. They are called for what this SDK reads, and never for native content. */
    public val functions: AttachOptions,
    /**
     * The options of a recording that Kotlin started. Null when Swift starts the recordings: the
     * iOS SDK then hands each guest the options that are data (rule 33).
     */
    public val own: RecordOptions?,
)

/**
 * Whether the Compose screens join the iOS SDK's recording. They do from `RRMobile.attach` until
 * its handle is called, and for as long as a recording runs that Kotlin started (rule 18).
 * Nothing joins because a root composable is on the screen (rule 19).
 */
@RRMobileInternalApi
@OptIn(ExperimentalForeignApi::class)
public object IosAttach {
    private class State(
        val attached: List<AttachOptions>,
        val started: RecordOptions?,
    )

    private val state = AtomicReference(State(emptyList(), null))
    private val current = MutableStateFlow<Attachment?>(null)

    // Main thread only.
    private var shown: Any? = null
    private var plugins: PluginRun? = null

    /** What the Compose screens read with now, or null while they are not attached. */
    public val attachment: StateFlow<Attachment?> get() = current

    /** `RRMobile.attach`. Returns what detaches. */
    public fun attach(options: AttachOptions): () -> Unit {
        change { State(it.attached + options, it.started) }
        return once { change { State(it.attached - options, it.started) } }
    }

    /** Kotlin is about to start a recording with [options]. Returns what to call when it stopped, or did not start. */
    public fun started(options: RecordOptions): () -> Unit {
        change { State(it.attached, options) }
        return once { change { if (it.started === options) State(it.attached, null) else it } }
    }

    private fun once(work: () -> Unit): () -> Unit {
        val done = AtomicInt(0)
        return { if (done.compareAndSet(0, 1)) work() }
    }

    private fun change(next: (State) -> State) {
        while (true) {
            val before = state.value
            if (state.compareAndSet(before, next(before))) break
        }
        onMain {
            val now = state.value
            // A recording that Kotlin started reads with its own options. Else the last `attach` counts.
            val source: Any? = now.started ?: now.attached.lastOrNull()
            if (source === shown) return@onMain
            shown = source
            val started = now.started
            val attachment =
                when {
                    started != null -> {
                        Attachment(
                            AttachOptions(
                                started.maskTextFn,
                                started.maskInputFn,
                                started.transformImageUrlFn,
                                started.plugins,
                                started.errorHandler,
                            ),
                            started,
                        )
                    }

                    else -> {
                        now.attached.lastOrNull()?.let { Attachment(it, null) }
                    }
                }
            current.value = attachment
            // A recording that Kotlin started calls the event processors itself, through the face.
            val run = attachment?.let { PluginRun.begin(it.functions, processorsRun = started != null) }
            plugins?.end()
            plugins = run
        }
    }

    /** Runs [work] on the main thread: now when this is it, else when it is next free. */
    public fun onMain(work: () -> Unit) {
        if (NSThread.isMainThread) work() else dispatch_async(dispatch_get_main_queue()) { work() }
    }
}

/**
 * The record plugins of Kotlin, while the Compose screens are attached (rule 34). An observer
 * runs in Kotlin while a recording runs, and what it reports is handed to the iOS SDK, which
 * emits the plugin event. An `eventProcessor` is called for a recording that Kotlin started, by
 * the iOS SDK through its face ([IosSdk.processor]). It is not called for a recording that Swift
 * started: that recording's plugins were set in Swift when it began.
 */
@OptIn(ExperimentalForeignApi::class, RRMobileInternalApi::class)
private class PluginRun(
    private val functions: AttachOptions,
    private val guest: IosGuest,
) {
    private val stops = ArrayList<() -> Unit>()

    fun recording(running: Boolean) {
        stop()
        if (!running) return
        for (plugin in Plugins.named(functions.plugins)) {
            val observer = plugin.observer ?: continue
            try {
                stops.add(observer({ payload -> guest.plugin(plugin.name, payload) }, null, plugin.options))
            } catch (error: Throwable) {
                IosSdk.report(functions.errorHandler, error)
            }
        }
    }

    fun end() {
        stop()
        guest.leave()
    }

    private fun stop() {
        for (stop in stops) {
            try {
                stop()
            } catch (error: Throwable) {
                IosSdk.report(functions.errorHandler, error)
            }
        }
        stops.clear()
    }

    companion object {
        const val NO_PROCESSOR: String =
            "rrmobile does not call a Kotlin plugin's eventProcessor for a recording that Swift started: " +
                "its plugins were set in Swift. It was left out."

        /** Main thread. Null when no plugin observes anything, or the app has no iOS SDK. */
        fun begin(
            functions: AttachOptions,
            processorsRun: Boolean,
        ): PluginRun? {
            // A plugin that took a name of the recorder's own is left out, and reported.
            val plugins = Plugins.allowed(functions.plugins) { IosSdk.report(functions.errorHandler, it) }
            if (!processorsRun && plugins.any { it.eventProcessor != null }) {
                IosSdk.report(functions.errorHandler, IllegalStateException(NO_PROCESSOR))
            }
            if (plugins.none { it.observer != null }) return null
            var run: PluginRun? = null
            // A guest with no view: it shows nothing, and is told when a recording starts and stops.
            val guest = IosSdk.join(recordingChanged = { options -> run?.recording(options != null) }, treeWanted = {}) ?: return null
            run = PluginRun(functions, guest)
            run.recording(guest.recording != null)
            return run
        }
    }
}

/** One guest of the iOS SDK's, as its Objective-C face shows it (specs/platforms/ios.md, "A guest"). */
@RRMobileInternalApi
@OptIn(ExperimentalForeignApi::class)
public class IosGuest internal constructor(
    private val face: RRMobileGuestFaceProtocol,
) : GuestPort {
    /** Added to every wireframe ID a guest makes, so its IDs never meet the iOS SDK's. */
    public val idBase: Long get() = face.idBase

    /** Main thread. The options that are data of the recording that runs, or null when none does. */
    public val recording: Map<String, Any?>? get() = options(face.recording)

    /** Main thread. The `UIView` that shows the guest, or null while it has none. */
    public fun setView(view: Any?) {
        face.setView(view)
    }

    override fun tree(
        node: Map<String, Any?>?,
        toolkit: String,
    ) {
        @Suppress("UNCHECKED_CAST")
        face.tree(node as Map<Any?, *>?, toolkit)
    }

    override fun change(data: Map<String, Any?>) {
        @Suppress("UNCHECKED_CAST")
        face.change(data as Map<Any?, *>)
    }

    override fun natives(views: List<Map<String, Any?>>) {
        face.setNativeViews(views)
    }

    public fun plugin(
        name: String,
        payload: Any?,
    ) {
        face.plugin(name, IosSdk.outgoing(payload))
    }

    /** Main thread. */
    public fun leave() {
        face.leave()
    }

    internal companion object {
        fun options(map: Map<Any?, *>?): Map<String, Any?>? {
            @Suppress("UNCHECKED_CAST")
            return IosSdk.incoming(map ?: return null) as? Map<String, Any?>
        }
    }
}

/** Where a guest hands things over: the iOS SDK, or a test. */
@RRMobileInternalApi
public interface GuestPort {
    /** The guest's whole subtree: one wireframe with everything inside it, or null when it shows nothing. */
    public fun tree(
        node: Map<String, Any?>?,
        toolkit: String,
    )

    /** The `data` of one incremental event about the guest's subtree. */
    public fun change(data: Map<String, Any?>)

    /** The native views inside what the guest shows, all of them: `id`, `view`, `mask` when a marker says so, and `ignore`. */
    public fun natives(views: List<Map<String, Any?>>)
}

/**
 * A native view inside a Compose screen (feature spec 014, rules 36 and 38): the wireframe that
 * stands for it, the `UIView`, and what Compose's markers around it say.
 */
@RRMobileInternalApi
public class NativeView(
    public val id: Int,
    public val view: Any,
    public val mask: Boolean?,
    public val ignore: Boolean,
)

/**
 * What one guest handed over in one recording, and what it hands over next (rules 24 and 25):
 * its whole subtree first, and when the iOS SDK asks for it, and after that only what changed
 * between two readings. Main thread only.
 */
@RRMobileInternalApi
public class GuestSession(
    private val port: GuestPort,
    private val idBase: Long,
    sampling: Sampling = Sampling(),
    /** The clock that sampling goes by, in milliseconds. */
    private val now: () -> Long = ::milliseconds,
    /** Calls back on the main thread after so many milliseconds. A test gives its own. */
    private val later: (Long, () -> Unit) -> Unit = ::afterOnMain,
) {
    private var last: Wireframe? = null
    private var named: List<NativeView>? = null

    /** Scrolls, input values, focus and blur, as `sampling` has them (specs/platforms/kmp.md, "How the UI is observed"). */
    private val sampler = Sampler(sampling)
    private var dueAsked = false

    /** The iOS SDK's copy of the subtree is of no use: the last reading is handed over whole again. */
    public fun resend() {
        last?.let { port.tree(crossed(it.toMap()), TOOLKIT) }
    }

    /** The guest shows [tree] now, with the native views [natives] inside it. Null when it shows nothing. */
    public fun update(
        tree: Wireframe?,
        natives: List<NativeView> = emptyList(),
    ) {
        val before = last
        last = tree
        if (tree == null) {
            sampler.reset()
            if (before != null) port.tree(null, TOOLKIT)
            name(emptyList())
            return
        }
        if (before == null || before.id != tree.id || before.type != tree.type) {
            // The whole subtree holds every value as it is now: nothing older is still owed.
            sampler.reset()
            port.tree(crossed(tree.toMap()), TOOLKIT)
        } else {
            // An ignored input stays as it was first recorded (specs/api/privacy.md, "Ignore", rule 5).
            Differ.holdIgnored(before, tree)
            val changes = Differ.diff(before, tree)
            if (changes.hasUiChange) {
                port.change(
                    crossed(
                        linkedMapOf(
                            "source" to SOURCE_MUTATION,
                            "removes" to changes.removes,
                            "adds" to changes.adds,
                            "texts" to changes.texts,
                            "attributes" to changes.attributes,
                        ),
                    ),
                )
            }
            for (data in sampler.take(changes, now())) port.change(crossed(data))
            held()
        }
        name(natives)
    }

    /** Hands over what sampling held back and is due now, and comes back for what still waits. */
    private fun held() {
        val at = now()
        val next = sampler.nextDue ?: return
        if (next <= at) {
            val tree = last ?: return
            val ids = HashSet<Int>()

            fun collect(node: Wireframe) {
                ids.add(node.id)
                for (child in node.children) collect(child)
            }
            collect(tree)
            for (data in sampler.due(at, ids::contains)) port.change(crossed(data))
        }
        val wait = (sampler.nextDue ?: return) - at
        if (dueAsked) return
        dueAsked = true
        later(wait.coerceAtLeast(1)) {
            dueAsked = false
            held()
        }
    }

    /** Names the native views again when one came, went or changed what its markers say. */
    private fun name(natives: List<NativeView>) {
        val before = named
        val same =
            before != null && natives.size == before.size &&
                natives.indices.all { index ->
                    val now = natives[index]
                    val was = before[index]
                    now.id == was.id && now.view === was.view && now.mask == was.mask && now.ignore == was.ignore
                }
        if (same) return
        named = natives
        port.natives(
            natives.map { native ->
                buildMap {
                    put("id", native.id + idBase)
                    put("view", native.view)
                    native.mask?.let { put("mask", it) }
                    put("ignore", native.ignore)
                }
            },
        )
    }

    /** A wireframe or an event's data as what crosses, with the guest's range added to every wireframe ID. */
    @Suppress("UNCHECKED_CAST")
    private fun crossed(map: Map<String, Any?>): Map<String, Any?> = cross(map) as Map<String, Any?>

    private fun cross(value: Any?): Any? =
        when (value) {
            is Map<*, *> -> {
                LinkedHashMap<String, Any?>(value.size).also { out ->
                    for ((key, item) in value) {
                        val name = key.toString()
                        out[name] = if (item is Int && name in ID_KEYS) item + idBase else cross(item)
                    }
                }
            }

            is Iterable<*> -> {
                value.map(::cross)
            }

            else -> {
                IosSdk.outgoing(value)
            }
        }

    public companion object {
        /** This SDK's part of the meta event's `toolkit` (rule 41). */
        public const val TOOLKIT: String = "compose"
        private const val SOURCE_MUTATION = 0
        private val ID_KEYS = setOf("id", "parentId", "nextId")
    }
}

@OptIn(ExperimentalTime::class)
private fun milliseconds(): Long = Clock.System.now().toEpochMilliseconds()

private fun afterOnMain(
    milliseconds: Long,
    work: () -> Unit,
) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, milliseconds * NANOSECONDS_IN_A_MILLISECOND), dispatch_get_main_queue()) { work() }
}

private const val NANOSECONDS_IN_A_MILLISECOND = 1_000_000L

/** The options of a recording that Swift started, as the iOS SDK hands them to a guest (rule 33). */
@RRMobileInternalApi
public object GuestOptions {
    /**
     * The options that are data, from [map], with the Kotlin code of [functions]. A pattern that
     * Kotlin's `Regex` does not take cannot say what is safe to record: in its place stands one
     * that matches everything, so a mask pattern masks every text and a selector takes every node
     * that has an identifier (rule 33). It is reported to `errorHandler` and written to the log.
     * Its text is not written out: it can say what an app looks for.
     */
    public fun from(
        map: Map<String, Any?>,
        functions: AttachOptions,
    ): RecordOptions {
        val defaults = RecordOptions()
        val report = functions.errorHandler
        return RecordOptions(
            plugins = functions.plugins,
            errorHandler = report,
            maskAllInputs = bool(map["maskAllInputs"]) ?: defaults.maskAllInputs,
            maskInputOptions =
                (map["maskInputOptions"] as? Map<*, *>)
                    ?.entries
                    ?.mapNotNull { (key, value) ->
                        val kind = InputKind.entries.firstOrNull { it.key == key } ?: return@mapNotNull null
                        kind to (bool(value) ?: return@mapNotNull null)
                    }?.toMap() ?: defaults.maskInputOptions,
            maskInputFn = functions.maskInputFn,
            maskTextFn = functions.maskTextFn,
            maskTextKeywords = (map["maskTextKeywords"] as? List<*>)?.filterIsInstance<String>() ?: defaults.maskTextKeywords,
            maskTextPatterns =
                (map["maskTextPatterns"] as? List<*>)?.mapIndexedNotNull { index, pattern ->
                    regex(
                        pattern,
                        (map["maskTextPatternFlags"] as? List<*>)?.getOrNull(index),
                        "maskTextPatterns[$index]",
                        "masks every text",
                        report,
                    )
                } ?: defaults.maskTextPatterns,
            blockSelector = selector(map["blockSelector"], "blockSelector", report),
            ignoreSelector = selector(map["ignoreSelector"], "ignoreSelector", report),
            maskTextSelector = selector(map["maskTextSelector"], "maskTextSelector", report),
            transformImageUrlFn = functions.transformImageUrlFn,
            includePii = bool(map["includePii"]) ?: defaults.includePii,
            sampling = sampling(map["sampling"] as? Map<*, *>),
            inlineIconSize = (map["inlineIconSize"] as? Number)?.toInt() ?: defaults.inlineIconSize,
        )
    }

    /**
     * The options a Compose screen is read with in the recording that runs, whose options that are
     * data are [map]. [own] is what Kotlin started a recording with, when it started one: it is
     * used only while it says the same as [map] about what is recorded and what is masked. A
     * recording that Swift started since, with other options, is read with its own (rule 54).
     */
    public fun reading(
        map: Map<String, Any?>,
        functions: AttachOptions,
        own: RecordOptions?,
    ): RecordOptions {
        val host = from(map, functions)
        return if (own != null && agree(own, host)) own else host
    }

    /**
     * True when [own] blocks, ignores and masks what [host] does. The iOS SDK may hold fewer
     * patterns than Kotlin gave, since it leaves out no pattern but may stand another in its
     * place: every pattern and selector of [host] must be one of [own], and the rest must be the same.
     */
    internal fun agree(
        own: RecordOptions,
        host: RecordOptions,
    ): Boolean =
        own.maskAllInputs == host.maskAllInputs &&
            InputKind.entries.all { (own.maskInputOptions[it] == true) == (host.maskInputOptions[it] == true) } &&
            own.maskTextKeywords == host.maskTextKeywords &&
            texts(own.maskTextPatterns).containsAll(texts(host.maskTextPatterns)) &&
            texts(own.blockSelector).containsAll(texts(host.blockSelector)) &&
            texts(own.ignoreSelector).containsAll(texts(host.ignoreSelector)) &&
            texts(own.maskTextSelector).containsAll(texts(host.maskTextSelector)) &&
            own.includePii == host.includePii

    /** Each text or pattern as its text, with a mark for a pattern, so two lists can be compared. */
    private fun texts(list: List<Any>): List<String> =
        list.map { entry ->
            if (entry !is Regex) return@map "=$entry"
            val made = listOf(RegexOption.IGNORE_CASE to 'i', RegexOption.MULTILINE to 'm', RegexOption.DOT_MATCHES_ALL to 's')
            made.filter { it.first in entry.options }.map { it.second }.joinToString("") + "/" + entry.pattern
        }

    private fun sampling(map: Map<*, *>?): Sampling {
        val defaults = Sampling()
        if (map == null) return defaults
        return Sampling(
            // The iOS SDK says its null for "no movement". A missing key keeps the default.
            touchMove = if ("touchMove" in map) (map["touchMove"] as? Number)?.toLong() else defaults.touchMove,
            touchMoveCallback = (map["touchMoveCallback"] as? Number)?.toLong() ?: defaults.touchMoveCallback,
            touchInteraction = bool(map["touchInteraction"]) ?: defaults.touchInteraction,
            touchInteractions =
                (map["touchInteractions"] as? Map<*, *>)
                    ?.entries
                    ?.mapNotNull { (key, value) ->
                        val number = key.toString().toIntOrNull()
                        val kind = TouchInteraction.entries.firstOrNull { it.number == number } ?: return@mapNotNull null
                        kind to (bool(value) ?: return@mapNotNull null)
                    }?.toMap() ?: defaults.touchInteractions,
            scroll = (map["scroll"] as? Number)?.toLong() ?: defaults.scroll,
            input = if (map["input"] == "last") InputSampling.Last else InputSampling.All,
            mutation = (map["mutation"] as? Number)?.toLong() ?: defaults.mutation,
        )
    }

    /** Each entry is a text, matched whole, or a map with the `pattern` of a regular expression. */
    private fun selector(
        value: Any?,
        option: String,
        report: ((Throwable) -> Unit)?,
    ): List<Any> =
        (value as? List<*>)?.mapIndexedNotNull { index, entry ->
            when (entry) {
                is String -> {
                    entry
                }

                is Map<*, *> -> {
                    regex(
                        entry["pattern"],
                        entry["flags"],
                        "$option[$index]",
                        "takes every node that has an identifier",
                        report,
                    )
                }

                else -> {
                    null
                }
            }
        } ?: emptyList()

    /**
     * [flags] says what the pattern was made with in Swift, so that it matches here as it does
     * there: `i` ignores case, `m` matches `^` and `$` at each line, `s` lets `.` match a line's end.
     */
    private fun regex(
        pattern: Any?,
        flags: Any?,
        option: String,
        effect: String,
        report: ((Throwable) -> Unit)?,
    ): Regex? {
        if (pattern !is String) return null
        return try {
            val options = HashSet<RegexOption>()
            val letters = flags as? String ?: ""
            if ('i' in letters) options.add(RegexOption.IGNORE_CASE)
            if ('m' in letters) options.add(RegexOption.MULTILINE)
            if ('s' in letters) options.add(RegexOption.DOT_MATCHES_ALL)
            Regex(pattern, options)
        } catch (_: Throwable) {
            val problem =
                "$option is a pattern that Kotlin's Regex does not take. " +
                    "For Compose screens it $effect, until the pattern is one Kotlin takes."
            IosSdk.log("rrmobile: $problem")
            IosSdk.report(report, IllegalArgumentException(problem))
            EVERYTHING
        }
    }

    /** Stands for a pattern that could not be made: it matches every text, the empty one too. */
    internal val EVERYTHING: Regex = Regex("")

    /** A boolean that crossed from Objective-C, which has it as a number. */
    private fun bool(value: Any?): Boolean? =
        when (value) {
            is Boolean -> value
            is Number -> value.toInt() != 0
            else -> null
        }
}
