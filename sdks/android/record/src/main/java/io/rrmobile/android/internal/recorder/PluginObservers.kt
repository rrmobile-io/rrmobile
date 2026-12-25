package io.rrmobile.android.internal.recorder

import android.app.Application
import io.rrmobile.android.RecordPlugin
import io.rrmobile.android.internal.events.Pipeline

/** Runs the observers of the app's plugins, and records what they hand over. */
internal class PluginObservers(
    private val plugins: List<RecordPlugin>,
    private val application: Application,
    private val queue: EventQueue,
    private val pipeline: Pipeline,
) {
    private val stops = ArrayList<() -> Unit>()

    fun start() {
        if (plugins.isEmpty()) return
        queue.enqueue {
            for (plugin in plugins) {
                val observer = plugin.observer ?: continue
                try {
                    stops.add(observer({ payload -> plugin(plugin, payload) }, application, plugin.options))
                } catch (error: Throwable) {
                    queue.report(error)
                }
            }
        }
    }

    /** Background thread. */
    fun stop() {
        for (stopObserver in stops) {
            try {
                stopObserver()
            } catch (error: Throwable) {
                queue.report(error)
            }
        }
        stops.clear()
    }

    private fun plugin(
        plugin: RecordPlugin,
        payload: Any?,
    ) {
        queue.enqueue { timestamp ->
            pipeline.extra(Pipeline.EVENT_PLUGIN, linkedMapOf("plugin" to plugin.name, "payload" to payload), timestamp)
        }
    }
}
