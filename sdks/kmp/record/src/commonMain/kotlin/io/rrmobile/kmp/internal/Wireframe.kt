package io.rrmobile.kmp.internal

import io.rrmobile.kmp.RRMobileInternalApi
import kotlin.math.round

/**
 * One wireframe of a reading (specs/format/wireframes.md), as a reader builds it.
 *
 * [props] holds what a type adds to the common properties, by the format's names: `text`,
 * `lineBreaks`, `value`, `checked`, `scrollY`, `identifier` and so on. [style] holds the style.
 * A reader does not change a reading after it has handed it over.
 */
@RRMobileInternalApi
public class Wireframe(
    public val id: Int,
    public val type: String,
) {
    public var x: Double = 0.0
    public var y: Double = 0.0
    public var width: Double = 0.0
    public var height: Double = 0.0
    public val props: MutableMap<String, Any?> = LinkedHashMap()
    public val style: MutableMap<String, Any?> = LinkedHashMap()
    public val children: MutableList<Wireframe> = ArrayList()

    /**
     * True for an input that carries the ignore control: once it has been recorded, only its
     * place and size change in the recording, until the next full snapshot (specs/api/privacy.md, "Ignore").
     */
    public var ignored: Boolean = false

    /**
     * True for an input that has the focus. It is not part of the wireframe as the format writes
     * it: a change of it is a focus or a blur (specs/format/events.md, "Touch interaction").
     */
    public var focused: Boolean = false

    /** The wireframe as the format writes it, with everything inside it. */
    public fun toMap(isRoot: Boolean = false): Map<String, Any?> {
        val map = LinkedHashMap<String, Any?>()
        map["id"] = id
        map["type"] = type
        if (!isRoot) {
            map["x"] = point(x)
            map["y"] = point(y)
        }
        map["width"] = point(width)
        map["height"] = point(height)
        map.putAll(props)
        if (style.isNotEmpty()) map["style"] = LinkedHashMap(style)
        if (children.isNotEmpty()) map["children"] = children.map { it.toMap() }
        return map
    }

    @RRMobileInternalApi
    public companion object {
        /** A position or a size, rounded to one decimal place (specs/format/wireframes.md, "Units"). */
        public fun point(value: Double): Double = if (value.isNaN() || value.isInfinite()) 0.0 else round(value * 10) / 10
    }
}

/**
 * A node of a reading that shows a view of the platform's own, where another SDK reads that view
 * (feature spec 014, rules 36 and 38): the wireframe that stands for it, the view, what this
 * SDK's markers around it say about masking and ignoring, and which window of the reading it is
 * in, the main one being 0.
 */
@RRMobileInternalApi
public class NativeRead(
    public val wireframe: Wireframe,
    public val view: Any,
    /** True to mask, false to unmask, null when no marker says either. */
    public val mask: Boolean?,
    public val ignore: Boolean,
    public val window: Int,
)

/** One reading of the UI: the root wireframe and what the meta event says of the window. */
@RRMobileInternalApi
public class Reading(
    public val root: Wireframe,
    public val density: Double,
    public val rightToLeft: Boolean,
    /** The window's own name for the screen, used until the app sets one. */
    public val defaultScreenName: String,
    /** True when the reader could not use Compose's internal declarations and read without text. */
    public val limited: Boolean = false,
    /** The Compose Multiplatform release the reader was built with, said in a limited recording. */
    public val builtWith: String = "",
    /** The native views the reading found, on a target where another SDK reads them. */
    public val natives: List<NativeRead> = emptyList(),
    /** The IDs of the root's children that are the scrim behind a dialog: each covers the whole screen. */
    public val scrims: Set<Int> = emptySet(),
)
