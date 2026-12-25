@file:OptIn(RRMobileInternalApi::class)

package io.rrmobile.kmp.internal

import io.rrmobile.kmp.Event
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordPlugin

/** The app's plugins in one recording, without the ones that took a name of the recorder's own. */
internal class SessionPlugins(
    given: List<RecordPlugin>,
    private val report: (Throwable) -> Unit,
) {
    private val plugins = Plugins.allowed(given, report)
    private val stops = ArrayList<() -> Unit>()

    /** Starts the observers. What one reports goes to [send], with the plugin's name. */
    fun observe(send: (String, Any?) -> Unit) {
        for (plugin in plugins) {
            val observer = plugin.observer ?: continue
            try {
                stops.add(observer({ payload -> send(plugin.name, payload) }, null, plugin.options))
            } catch (error: Throwable) {
                report(error)
            }
        }
    }

    fun stop() {
        for (stop in stops) {
            try {
                stop()
            } catch (error: Throwable) {
                report(error)
            }
        }
    }

    /** [event] as the event processors leave it. */
    fun process(event: Event): Event {
        var processed = event
        for (plugin in plugins) {
            val processor = plugin.eventProcessor ?: continue
            try {
                processed = processor(processed)
            } catch (error: Throwable) {
                report(error)
            }
        }
        return processed
    }
}
