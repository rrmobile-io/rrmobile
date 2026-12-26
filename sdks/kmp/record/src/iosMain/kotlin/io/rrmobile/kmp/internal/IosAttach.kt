package io.rrmobile.kmp.internal

import io.rrmobile.kmp.AttachOptions
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordOptions
import kotlinx.cinterop.ExperimentalForeignApi
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import platform.Foundation.NSThread
import platform.darwin.dispatch_async
import platform.darwin.dispatch_get_main_queue
import kotlin.concurrent.AtomicInt
import kotlin.concurrent.AtomicReference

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
                            AttachOptions {
                                maskTextFn = started.maskTextFn
                                maskInputFn = started.maskInputFn
                                transformImageUrlFn = started.transformImageUrlFn
                                this.plugins = started.plugins
                                errorHandler = started.errorHandler
                            },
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
