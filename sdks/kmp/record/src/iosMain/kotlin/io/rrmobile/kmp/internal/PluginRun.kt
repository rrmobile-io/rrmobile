package io.rrmobile.kmp.internal

import io.rrmobile.kmp.AttachOptions
import io.rrmobile.kmp.RRMobileInternalApi
import kotlinx.cinterop.ExperimentalForeignApi

/**
 * The record plugins of Kotlin, while the Compose screens are attached (rule 34). An observer
 * runs in Kotlin while a recording runs, and what it reports is handed to the iOS SDK, which
 * emits the plugin event. An `eventProcessor` is called for a recording that Kotlin started, by
 * the iOS SDK through its face ([IosSdk.processor]). It is not called for a recording that Swift
 * started: that recording's plugins were set in Swift when it began.
 */
@OptIn(ExperimentalForeignApi::class, RRMobileInternalApi::class)
internal class PluginRun(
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
