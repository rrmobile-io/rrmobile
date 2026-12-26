package io.rrmobile.android.internal.events

import io.rrmobile.android.InputSampling
import io.rrmobile.android.Sampling
import io.rrmobile.android.TouchInteraction

/**
 * The scroll positions and input values of a UI change, as events: at once, or later when
 * sampling holds them back. Background thread only.
 */
internal class HeldBack(
    private val sampling: Sampling,
    /** Whether a wireframe is in the recording. */
    private val known: (id: Int) -> Boolean,
    private val incremental: (data: Map<String, Any?>, timestamp: Long) -> Unit,
) {
    private val lastScrollAt = HashMap<Int, Long>()
    private val waitingScrolls = LinkedHashMap<Int, ScrollChange>()

    private class WaitingInput(
        val change: InputChange,
        val since: Long,
    )

    /** With `sampling.input` set to last: the latest value of each input still being edited. */
    private val waitingInputs = LinkedHashMap<Int, WaitingInput>()

    /** Forgets what waits: a snapshot holds every value as it is now. */
    fun clear() {
        waitingScrolls.clear()
        waitingInputs.clear()
    }

    /** The scrolls, the input values and the changes of focus of one comparison, after its UI change. */
    fun changed(
        changes: Changes,
        timestamp: Long,
    ) {
        for (scroll in changes.scrolls) {
            val last = lastScrollAt[scroll.id]
            if (last == null || timestamp - last >= sampling.scroll) scroll(scroll, timestamp) else waitingScrolls[scroll.id] = scroll
        }
        for (input in changes.inputs) {
            if (sampling.input == InputSampling.All || (!input.isText && !input.isSlider)) {
                input(input, timestamp)
            } else {
                waitingInputs[input.id] = WaitingInput(input, timestamp)
            }
        }
        for (id in changes.blurred) {
            // Editing ended: the last value of the input goes out before the blur.
            waitingInputs.remove(id)?.let { if (known(id)) input(it.change, timestamp) }
            if (known(id) && allowed(TouchInteraction.Blur)) {
                incremental(
                    linkedMapOf("source" to Pipeline.SOURCE_INTERACTION, "type" to TouchInteraction.Blur.number, "id" to id),
                    timestamp,
                )
            }
        }
        for (id in changes.focused) {
            if (allowed(TouchInteraction.Focus)) {
                incremental(
                    linkedMapOf("source" to Pipeline.SOURCE_INTERACTION, "type" to TouchInteraction.Focus.number, "id" to id),
                    timestamp,
                )
            }
        }
    }

    /** Emits what has waited for long enough. */
    fun tick(timestamp: Long) {
        if (waitingScrolls.isNotEmpty()) {
            val entries = waitingScrolls.entries.iterator()
            while (entries.hasNext()) {
                val (id, scroll) = entries.next()
                if (!known(id)) {
                    entries.remove()
                } else if (timestamp - (lastScrollAt[id] ?: 0L) >= sampling.scroll) {
                    entries.remove()
                    scroll(scroll, timestamp)
                }
            }
        }
        if (waitingInputs.isNotEmpty()) {
            val entries = waitingInputs.entries.iterator()
            while (entries.hasNext()) {
                val (id, waiting) = entries.next()
                if (!known(id)) {
                    entries.remove()
                } else if (waiting.change.isSlider && timestamp - waiting.since >= SLIDER_SETTLE_MS) {
                    // A slider has no focus to lose. It is done when it has stopped moving.
                    entries.remove()
                    input(waiting.change, timestamp)
                }
            }
        }
    }

    private fun scroll(
        scroll: ScrollChange,
        timestamp: Long,
    ) {
        lastScrollAt[scroll.id] = timestamp
        incremental(linkedMapOf("source" to Pipeline.SOURCE_SCROLL, "id" to scroll.id, "x" to scroll.x, "y" to scroll.y), timestamp)
    }

    private fun input(
        input: InputChange,
        timestamp: Long,
    ) {
        incremental(
            linkedMapOf("source" to Pipeline.SOURCE_INPUT, "id" to input.id, "text" to input.text, "isChecked" to input.isChecked),
            timestamp,
        )
    }

    private fun allowed(interaction: TouchInteraction): Boolean =
        sampling.touchInteraction && sampling.touchInteractions[interaction] != false

    private companion object {
        const val SLIDER_SETTLE_MS = 300L
    }
}
