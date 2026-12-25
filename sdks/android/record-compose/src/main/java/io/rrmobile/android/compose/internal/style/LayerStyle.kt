package io.rrmobile.android.compose.internal.style

import androidx.compose.ui.geometry.Rect

/**
 * The style one box of a view is drawn with. A Compose view can have several:
 * each layout modifier, such as padding, starts a new box further in.
 */
internal class LayerStyle {
    var backgroundColor: String? = null
    var backgroundGradient: Map<String, Any?>? = null
    var borderWidth: Float? = null
    var borderColor: String? = null

    /** One number, or four: top left, top right, bottom right, bottom left. */
    var borderRadius: Any? = null
    var clip = false

    /**
     * The part of the box, in pixels from its top left corner, that a clip leaves when its shape
     * covers less than the whole box, as Material's carousels do with their items. The box is
     * recorded as that part, and what is inside stays where it is on the screen.
     */
    var clipPart: Rect? = null
    var opacity = 1f
    var elevation: Float? = null
    var transform: Map<String, Any?>? = null

    /**
     * True when this box comes from a graphics layer. Its opacity, clip and
     * transform then apply to what is inside the box, not to anything drawn
     * by modifiers that come before it.
     */
    var hasLayer = false

    /**
     * True when this box scrolls what is inside it and lays that content out whole, as
     * `verticalScroll` does. The content then sits between this box and the next box in.
     */
    var scroll = false
    var scrollVertical = true

    /** Something is painted in this box itself. */
    val hasPaint: Boolean
        get() = backgroundColor != null || backgroundGradient != null || borderWidth != null || elevation != null

    val isEmpty: Boolean
        get() = !hasPaint && !clip && opacity == 1f && transform == null && !scroll

    /** Whether [inner], a box of the same size directly inside this one, can be recorded as the same wireframe. */
    fun canMerge(inner: LayerStyle): Boolean {
        // What is inside a scrolling box moves with its content.
        if (scroll) return false
        if ((backgroundColor != null || backgroundGradient != null) &&
            (inner.backgroundColor != null || inner.backgroundGradient != null)
        ) {
            return false
        }
        if (borderWidth != null && inner.borderWidth != null) return false
        if (elevation != null && inner.elevation != null) return false
        if (transform != null && inner.transform != null) return false
        if (borderRadius != null && inner.borderRadius != null && borderRadius != inner.borderRadius) return false
        // A clip that leaves part of the inner box moves the wireframe in to that part, and what
        // this box paints or cuts off would move with it.
        if (inner.clipPart != null && (hasPaint || clip)) return false
        // What this box paints sits outside the inner layer's opacity and transform.
        if (hasPaint && (inner.opacity != 1f || inner.transform != null)) return false
        return true
    }

    fun merge(inner: LayerStyle) {
        backgroundColor = backgroundColor ?: inner.backgroundColor
        backgroundGradient = backgroundGradient ?: inner.backgroundGradient
        borderWidth = borderWidth ?: inner.borderWidth
        borderColor = borderColor ?: inner.borderColor
        borderRadius = borderRadius ?: inner.borderRadius
        clip = clip || inner.clip
        clipPart = clipPart ?: inner.clipPart
        opacity *= inner.opacity
        elevation = elevation ?: inner.elevation
        transform = transform ?: inner.transform
        hasLayer = hasLayer || inner.hasLayer
        if (inner.scroll) {
            scroll = true
            scrollVertical = inner.scrollVertical
        }
    }

    /** Adds the style properties of specs/format/wireframes.md to [map]. A default is left out. */
    fun writeTo(map: MutableMap<String, Any?>) {
        backgroundColor?.let { map["backgroundColor"] = it }
        backgroundGradient?.let { map["backgroundGradient"] = it }
        if (opacity != 1f) map["opacity"] = Math.round(opacity * 100f) / 100f
        borderWidth?.let { map["borderWidth"] = it }
        borderColor?.let { map["borderColor"] = it }
        borderRadius?.let { map["borderRadius"] = it }
        if (clip) map["clip"] = true
        elevation?.let { map["elevation"] = it }
        transform?.let { map["transform"] = it }
    }
}
