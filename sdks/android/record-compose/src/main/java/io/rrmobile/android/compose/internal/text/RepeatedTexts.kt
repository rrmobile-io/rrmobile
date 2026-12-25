package io.rrmobile.android.compose.internal.text

import androidx.compose.ui.layout.LayoutInfo
import io.rrmobile.android.internal.Wireframe

/** Finds the texts inside an input that repeat what was typed there. */
internal class RepeatedTexts {
    /** A text that repeated what was typed when it was last read. */
    private class Repeated(
        val text: String,
        val seen: Int,
    )

    /**
     * The texts that repeated what was typed when they were last read, by their view. Emptied of
     * the views a reading did not reach, in [end].
     */
    private val repeated = HashMap<LayoutInfo, Repeated>()

    /** How many readings this one has seen. */
    private var walks = 0

    fun begin() {
        walks++
    }

    fun end() {
        repeated.values.removeAll { it.seen != walks }
    }

    /**
     * True for a text inside an input that repeats what was typed there, where the input's value is
     * masked. An unmask marker inside the input shows such a text, but never a password's.
     *
     * A text found to repeat the value stays so for as long as it is the same: a digit that was
     * deleted can be on the screen for a moment after the value has let go of it.
     */
    fun repeats(
        node: LayoutInfo,
        text: String,
        input: TypedText,
        scope: Int,
    ): Boolean {
        if (!input.masked || (scope == Wireframe.MASK_NEVER && !input.password)) return false
        val repeats = repeated[node]?.text == text || input.isRepeatedBy(text)
        if (repeats) repeated[node] = Repeated(text, walks)
        return repeats
    }
}
