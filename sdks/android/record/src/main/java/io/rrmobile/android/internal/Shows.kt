package io.rrmobile.android.internal

/**
 * Leaving out the views that show nothing, for both toolkits (feature spec 007, rule 6;
 * specs/platforms/android.md, "Views that show nothing").
 */
@RRMobileInternalApi
public object Shows {
    /** The style properties that paint something. Clipping, opacity and a transform show nothing when there is nothing to show. */
    public val PAINT: Array<String> = arrayOf("backgroundColor", "backgroundGradient", "borderWidth", "elevation")

    public fun paints(wireframe: Wireframe): Boolean {
        val style = wireframe.style ?: return false
        return PAINT.any { style.containsKey(it) }
    }

    /**
     * Leaves out a view that shows nothing. A screen is built from many views that draw nothing
     * themselves; recording each would make every event several times larger. A view with no
     * identifier and no children that paints nothing is dropped, and a view with no style and a
     * single child is replaced by that child, moved so that it stays where it is.
     */
    public fun simplify(wireframe: Wireframe): Wireframe? {
        if (wireframe.type != Wireframe.TYPE_VIEW || wireframe.identifier != null || wireframe.props != null) return wireframe
        val style = wireframe.style
        val children = wireframe.children
        if (children == null || children.isEmpty()) return if (paints(wireframe)) wireframe else null
        if (style != null || children.size > 1) return wireframe
        val child = children[0]
        child.x = round1(child.x + wireframe.x)
        child.y = round1(child.y + wireframe.y)
        return child
    }
}
