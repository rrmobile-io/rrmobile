package io.rrmobile.kmp.internal

import io.rrmobile.kmp.InputSampling
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.Sampling
import io.rrmobile.kmp.TouchInteraction

/**
 * What one comparison found beside its UI change, as the events to emit and when: scrolls,
 * input values, and inputs that gained and lost focus (specs/platforms/kmp.md, "How the UI is
 * observed", rules 3 and 4; specs/platforms/android.md, "How the UI is observed", rules 3 to 5).
 *
 * With `sampling.input` set to `last`, the value of a text input waits until the input loses
 * focus and goes out just before the blur, and a slider's waits until it has not moved for 300 ms.
 * A check box, a radio button and a switch are emitted at once. A scroll position is emitted at
 * most once per `sampling.scroll`, and the last one is never lost.
 *
 * It is used by one thread at a time.
 */
@RRMobileInternalApi
public class Sampler(
    private val sampling: Sampling,
) {
    private class Waiting(
        val data: Map<String, Any?>,
        val since: Long,
        val slider: Boolean,
    )

    private val inputs = LinkedHashMap<Int, Waiting>()
    private val scrolls = LinkedHashMap<Int, Map<String, Any?>>()
    private val scrolledAt = HashMap<Int, Long>()

    /**
     * The `data` of the incremental events for [changes], in the order they are emitted: the
     * scrolls, the input values, each blur with the value that waited for it before it, and the
     * focuses.
     */
    public fun take(
        changes: Changes,
        timestamp: Long,
    ): List<Map<String, Any?>> {
        val out = ArrayList<Map<String, Any?>>()
        for (scroll in changes.scrolls) {
            val id = scroll["id"] as? Int ?: continue
            val last = scrolledAt[id]
            if (last == null || timestamp - last >= sampling.scroll) {
                scrolls.remove(id)
                out.add(scroll(id, scroll, timestamp))
            } else {
                scrolls[id] = scroll
            }
        }
        for (input in changes.inputs) {
            val id = input["id"] as? Int ?: continue
            val text = id in changes.textInputs
            val slider = id in changes.sliders
            if (sampling.input == InputSampling.All || (!text && !slider)) {
                inputs.remove(id)
                out.add(input(input))
            } else {
                inputs[id] = Waiting(input, timestamp, slider)
            }
        }
        for (id in changes.blurred) {
            // Editing ended: the last value of the input goes out before the blur.
            inputs.remove(id)?.let { out.add(input(it.data)) }
            if (allowed(TouchInteraction.Blur)) out.add(interaction(TouchInteraction.Blur, id))
        }
        for (id in changes.focused) {
            if (allowed(TouchInteraction.Focus)) out.add(interaction(TouchInteraction.Focus, id))
        }
        return out
    }

    /**
     * The `data` of the events that were held back and are due at [timestamp]. [known] says
     * whether a wireframe is still on the screen: what waited for one that left is dropped.
     */
    public fun due(
        timestamp: Long,
        known: (Int) -> Boolean,
    ): List<Map<String, Any?>> {
        val out = ArrayList<Map<String, Any?>>()
        val waitingScrolls = scrolls.entries.iterator()
        while (waitingScrolls.hasNext()) {
            val (id, scroll) = waitingScrolls.next()
            if (!known(id)) {
                waitingScrolls.remove()
            } else if (timestamp - (scrolledAt[id] ?: 0L) >= sampling.scroll) {
                waitingScrolls.remove()
                out.add(scroll(id, scroll, timestamp))
            }
        }
        val waitingInputs = inputs.entries.iterator()
        while (waitingInputs.hasNext()) {
            val (id, waiting) = waitingInputs.next()
            if (!known(id)) {
                waitingInputs.remove()
            } else if (waiting.slider && timestamp - waiting.since >= SLIDER_SETTLE_MS) {
                // A slider has no focus to lose. It is done when it has stopped moving.
                waitingInputs.remove()
                out.add(input(waiting.data))
            }
        }
        return out
    }

    /** When [due] next has something to give, or null when nothing waits for the clock. */
    public val nextDue: Long?
        get() {
            var next: Long? = null
            for (id in scrolls.keys) {
                val at = (scrolledAt[id] ?: 0L) + sampling.scroll
                if (next == null || at < next) next = at
            }
            for (waiting in inputs.values) {
                if (!waiting.slider) continue
                val at = waiting.since + SLIDER_SETTLE_MS
                if (next == null || at < next) next = at
            }
            return next
        }

    /** A full snapshot holds every value as it is now, so nothing older is still owed. */
    public fun reset() {
        inputs.clear()
        scrolls.clear()
    }

    private fun scroll(
        id: Int,
        scroll: Map<String, Any?>,
        timestamp: Long,
    ): Map<String, Any?> {
        scrolledAt[id] = timestamp
        return linkedMapOf<String, Any?>("source" to SOURCE_SCROLL) + scroll
    }

    private fun input(input: Map<String, Any?>): Map<String, Any?> = linkedMapOf<String, Any?>("source" to SOURCE_INPUT) + input

    private fun interaction(
        kind: TouchInteraction,
        id: Int,
    ): Map<String, Any?> = linkedMapOf("source" to SOURCE_INTERACTION, "type" to kind.number, "id" to id)

    private fun allowed(kind: TouchInteraction): Boolean = sampling.touchInteraction && sampling.touchInteractions[kind] != false

    @RRMobileInternalApi
    public companion object {
        /** A slider's value is emitted when it has not changed for this long, with `sampling.input` set to `last`. */
        public const val SLIDER_SETTLE_MS: Long = 300
        private const val SOURCE_INTERACTION = 2
        private const val SOURCE_SCROLL = 3
        private const val SOURCE_INPUT = 5
    }
}
