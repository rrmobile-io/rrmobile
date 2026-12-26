@file:OptIn(RRMobileGuestApi::class)

package io.rrmobile.android.internal.recorder

import io.rrmobile.android.RecordOptions
import io.rrmobile.android.guest.Guest
import io.rrmobile.android.guest.RRMobileGuestApi
import io.rrmobile.android.internal.events.Pipeline

/** Records what guests hand over (feature spec 012). */
internal class GuestEvents(
    private val options: RecordOptions,
    private val queue: EventQueue,
    private val pipeline: Pipeline,
) {
    /** Main thread. The options that are data, for a guest that joins a recording native code started (rule 30). */
    fun options(): Map<String, Any?> {
        val sampling = options.sampling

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
            "maxInlineIconLength" to options.maxInlineIconLength,
            "maxDrawingLength" to options.maxDrawingLength,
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

    /** Main thread. */
    fun left(guest: Guest) {
        queue.enqueue { timestamp -> pipeline.guestLeft(guest, timestamp) }
    }

    /** Any thread. */
    fun tree(
        guest: Guest,
        node: Map<String, Any?>?,
        toolkit: String,
    ) {
        queue.enqueue { timestamp -> pipeline.guestTree(guest, node, toolkit, timestamp) }
    }

    /** Any thread. */
    fun change(
        guest: Guest,
        data: Map<String, Any?>,
    ) {
        val placed =
            try {
                place(guest, data)
            } catch (_: Throwable) {
                return
            }
        queue.enqueue { timestamp -> pipeline.guestChange(guest, placed, timestamp) }
    }

    /** Any thread. */
    fun plugin(
        name: String,
        payload: Any?,
    ) {
        queue.enqueue { timestamp -> pipeline.extra(Pipeline.EVENT_PLUGIN, linkedMapOf("plugin" to name, "payload" to payload), timestamp) }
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
}
