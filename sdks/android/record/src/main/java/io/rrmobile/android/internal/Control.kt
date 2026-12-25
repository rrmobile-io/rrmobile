package io.rrmobile.android.internal

/**
 * A checkbox, radio button, switch, slider or progress indicator: what kind it is and the state it
 * is in. Compose's semantics give it, and so does the class of an Android view.
 */
@RRMobileInternalApi
public class Control(
    public val type: String,
    private val checked: Boolean? = null,
    public val value: Float? = null,
    private val min: Float? = null,
    private val max: Float? = null,
) {
    public fun writeTo(wireframe: Wireframe) {
        wireframe.props?.keys?.removeAll(KEYS)
        checked?.let { wireframe.put("checked", it) }
        value?.let { wireframe.put("value", it) }
        min?.let { wireframe.put("min", it) }
        max?.let { wireframe.put("max", it) }
        if (type == Wireframe.TYPE_PROGRESS) {
            // Neither toolkit says which kind of indicator this is. A round one is as wide as it is high.
            val longer = maxOf(wireframe.width, wireframe.height)
            val round = longer > 0f && Math.abs(wireframe.width - wireframe.height) <= longer * 0.2f
            wireframe.put("shape", if (round) "circular" else "linear")
        }
    }

    private companion object {
        val KEYS = setOf("checked", "value", "min", "max", "shape")
    }
}
