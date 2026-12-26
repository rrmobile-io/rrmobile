package io.rrmobile.reactnative.record

import io.rrmobile.android.RecordPlugin

/**
 * The record plugins of the recordings JavaScript starts (specs/platforms/react-native.md,
 * "Record plugins"). A plugin's observer runs in JavaScript; on the native side each plugin is a
 * [RecordPlugin] whose observer keeps the SDK's callback here, under the recording's number and the
 * plugin's place in the list. Each `callback(payload)` of JavaScript reaches [add], which hands the
 * payload to that callback.
 *
 * A payload that comes before the SDK has called the observer waits, up to [WAITING] of them per
 * plugin, and is handed on when it is called. The recorder and the uploader share this registry.
 */
object RecordPlugins {
    /** The most payloads that wait for the observer of one plugin. Later ones are dropped. */
    const val WAITING = 64

    private class Slot {
        var callback: ((payload: Any?) -> Unit)? = null
        val waiting = ArrayDeque<Any?>()
    }

    private val lock = Any()
    private val slots = HashMap<Pair<Int, Int>, Slot>()

    /** The native plugin for plugin [index] of the recording [recording]. */
    fun plugin(
        recording: Int,
        index: Int,
        name: String,
        options: Any?,
    ): RecordPlugin {
        val slot = Slot()
        synchronized(lock) { slots[recording to index] = slot }
        return RecordPlugin(
            name = name,
            options = options,
            observer = { callback, _, _ ->
                val waiting =
                    synchronized(lock) {
                        slot.callback = callback
                        slot.waiting.toList().also { slot.waiting.clear() }
                    }
                waiting.forEach(callback)
                val stop: () -> Unit = { synchronized(lock) { if (slot.callback === callback) slot.callback = null } }
                stop
            },
        )
    }

    /** Adds a plugin event with [payload] to plugin [index] of the recording [recording]. */
    fun add(
        recording: Int,
        index: Int,
        payload: Any?,
    ) {
        val callback =
            synchronized(lock) {
                val slot = slots[recording to index] ?: return
                slot.callback ?: run {
                    if (slot.waiting.size < WAITING) slot.waiting.addLast(payload)
                    null
                }
            }
        callback?.invoke(payload)
    }

    /** Forgets the plugins of the recording [recording]: a payload for it is dropped from now on. */
    fun forget(recording: Int) {
        synchronized(lock) { slots.keys.removeAll { it.first == recording } }
    }
}
