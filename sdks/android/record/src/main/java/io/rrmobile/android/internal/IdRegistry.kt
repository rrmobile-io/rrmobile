package io.rrmobile.android.internal

import io.rrmobile.android.internal.views.ViewSlots
import java.util.WeakHashMap

/**
 * Gives every recorded view its wireframe ID. A view keeps its ID for as long
 * as it exists, and an ID is never given to a second view in one recording.
 * Used on the main thread only.
 */
@RRMobileInternalApi
public class IdRegistry {
    private val ids = WeakHashMap<Any, Int>()
    private val layerIds = WeakHashMap<Any, ArrayList<Int>>()
    private val imageIds = WeakHashMap<Any, Int>()
    private val drawingIds = WeakHashMap<Any, ArrayList<Int>>()
    private val lookIds = WeakHashMap<Any, Int>()
    private val partIds = WeakHashMap<Any, IntArray>()
    private val paragraphIds = WeakHashMap<Any, ArrayList<Int>>()
    private val markIds = WeakHashMap<Any, ArrayList<Int>>()
    private var next = ROOT_ID + 1

    /** [view] is an Android view or a Compose layout node; identity is what counts. */
    public fun of(view: Any): Int = ids.getOrPut(view) { next++ }

    /**
     * Forgets the IDs of [view] and of its parts: from now on it is a new view, and gets new
     * ones. A React Native view that React Native hands out again for another element is one
     * (feature spec 010, rule 22). An ID that was given stays given: none goes to a second view.
     */
    public fun forget(view: Any) {
        ids.remove(view)
        layerIds.remove(view)
        imageIds.remove(view)
        drawingIds.remove(view)
        lookIds.remove(view)
        partIds.remove(view)
        paragraphIds.remove(view)
        markIds.remove(view)
    }

    /** The ID [view] already has, or null. */
    public fun peek(view: Any): Int? = ids[view]

    /**
     * One Compose view can be recorded as several nested wireframes, one per box it draws in.
     * This is the ID of the [index]th extra one; it stays the same for as long as the view exists.
     */
    public fun layer(
        view: Any,
        index: Int,
    ): Int = nth(layerIds, view, index)

    /** The ID of the image wireframe added to a view that paints a picture behind its children. */
    public fun image(view: Any): Int = imageIds.getOrPut(view) { next++ }

    /** The ID of the [index]th image wireframe that holds what [view] draws in code behind or over its children. */
    public fun drawing(
        view: Any,
        index: Int,
    ): Int = nth(drawingIds, view, index)

    /**
     * The ID of what a control shows, when the view that is the control is itself a picture or a
     * drawing: the control keeps the view's ID, and the image inside it has this one.
     */
    public fun look(view: Any): Int = lookIds.getOrPut(view) { next++ }

    /**
     * One Android view can be recorded as several wireframes: the layers of its background, its
     * text beside them, a drawable at each side of the text. This is the ID of the part in [slot],
     * one of the numbers in [ViewSlots]; it stays the same for as long as the view exists.
     */
    public fun part(
        view: Any,
        slot: Int,
    ): Int {
        var list = partIds[view]
        if (list == null || list.size <= slot) {
            list = list?.copyOf(slot + 1) ?: IntArray(slot + 1)
            partIds[view] = list
        }
        if (list[slot] == 0) list[slot] = next++
        return list[slot]
    }

    /**
     * The ID of the [index]th paragraph of a text view whose text is recorded paragraph by
     * paragraph, counted from the top; it stays the same for as long as the view exists.
     */
    public fun paragraph(
        view: Any,
        index: Int,
    ): Int = nth(paragraphIds, view, index)

    /** The ID of the [index]th bullet or quote stripe of such a text, counted from the top. */
    public fun mark(
        view: Any,
        index: Int,
    ): Int = nth(markIds, view, index)

    private fun nth(
        map: WeakHashMap<Any, ArrayList<Int>>,
        view: Any,
        index: Int,
    ): Int {
        val list = map.getOrPut(view) { ArrayList() }
        while (list.size <= index) list.add(next++)
        return list[index]
    }

    @RRMobileInternalApi
    public companion object {
        public const val ROOT_ID: Int = 1
    }
}
