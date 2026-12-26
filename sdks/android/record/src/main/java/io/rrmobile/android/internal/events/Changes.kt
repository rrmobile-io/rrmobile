package io.rrmobile.android.internal.events

/** What changed between two readings of the UI, sorted by the event each change goes into. */
internal class Changes {
    val removes = ArrayList<Map<String, Any?>>()
    val adds = ArrayList<Map<String, Any?>>()
    val texts = ArrayList<Map<String, Any?>>()
    val attributes = ArrayList<Map<String, Any?>>()
    val inputs = ArrayList<InputChange>()
    val scrolls = ArrayList<ScrollChange>()

    /** Inputs that gained and lost focus. */
    val focused = ArrayList<Int>()
    val blurred = ArrayList<Int>()

    /** The ID of every wireframe in the new reading. */
    var ids: Set<Int> = emptySet()

    val hasMutation: Boolean
        get() = removes.isNotEmpty() || adds.isNotEmpty() || texts.isNotEmpty() || attributes.isNotEmpty()

    /** The `data` of a UI change event. All four lists are always present. */
    fun mutation(): Map<String, Any?> =
        linkedMapOf(
            "source" to 0,
            "removes" to removes,
            "adds" to adds,
            "texts" to texts,
            "attributes" to attributes,
        )
}

internal class InputChange(
    val id: Int,
    val text: String,
    val isChecked: Boolean,
    /** True for a text input, whose editing ends when it loses focus. False for a control. */
    val isText: Boolean,
    /** True for a slider, which passes through many values while it is dragged. */
    val isSlider: Boolean,
)

internal class ScrollChange(
    val id: Int,
    val x: Float,
    val y: Float,
)
