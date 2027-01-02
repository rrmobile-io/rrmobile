package io.rrmobile.kmp.internal

import io.rrmobile.kmp.RRMobileInternalApi

@RRMobileInternalApi
public enum class PointerAction { Press, Release, Move, Cancel }

/**
 * What a target saw of one pointer. [x] and [y] are in points from the top left corner of the
 * app's window, [device] is rrweb's pointer type (0 for a mouse, 1 for a pen, 2 for a finger),
 * and [key] tells the pointers of one device apart, as the system numbers them.
 */
@RRMobileInternalApi
public class PointerSample(
    public val action: PointerAction,
    public val device: Int,
    public val key: Long,
    public val x: Double,
    public val y: Double,
) {
    @RRMobileInternalApi
    public companion object {
        public const val MOUSE: Int = 0
        public const val PEN: Int = 1
        public const val FINGER: Int = 2
    }
}

/** Which wireframe is under a point (specs/format/events.md, "Touch interaction", rule 1). */
@RRMobileInternalApi
public object HitTest {
    /**
     * The topmost recorded wireframe at [x], [y] of the root, or `null` when the point is outside
     * everything that was recorded. A rotation or a scale of a view is not followed.
     */
    public fun at(
        root: Wireframe,
        x: Double,
        y: Double,
    ): Int? = find(root, x, y)

    private fun hasContentSize(wireframe: Wireframe) = "contentWidth" in wireframe.props || "contentHeight" in wireframe.props

    /** [x] and [y] are measured from the top left corner of [wireframe]. */
    private fun find(
        wireframe: Wireframe,
        x: Double,
        y: Double,
    ): Int? {
        val inside = x >= 0 && y >= 0 && x <= wireframe.width && y <= wireframe.height
        val scrollX = (wireframe.props["scrollX"] as? Number)?.toDouble()
        val scrollY = (wireframe.props["scrollY"] as? Number)?.toDouble()
        val scrolls = scrollX != null || scrollY != null || hasContentSize(wireframe)
        // What a view cuts off cannot be touched there.
        if (!inside && (scrolls || wireframe.style["clip"] == true)) return null
        // The children of a scrolling view are in the coordinates of its content.
        val innerX = x + (scrollX ?: 0.0)
        val innerY = y + (scrollY ?: 0.0)
        for (index in wireframe.children.indices.reversed()) {
            val child = wireframe.children[index]
            find(child, innerX - child.x, innerY - child.y)?.let { return it }
        }
        return if (inside) wireframe.id else null
    }
}
