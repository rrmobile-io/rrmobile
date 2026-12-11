package com.example.rrmobile.internal

import java.util.WeakHashMap

/**
 * Gives every recorded view its wireframe ID. A view keeps its ID for as long
 * as it exists, and an ID is never given to a second view in one recording.
 * Used on the main thread only.
 */
internal class IdRegistry {
    private val ids = WeakHashMap<Any, Int>()
    private val layerIds = WeakHashMap<Any, ArrayList<Int>>()
    private val imageIds = WeakHashMap<Any, Int>()
    private var next = ROOT_ID + 1

    /** [view] is an Android view or a Compose layout node; identity is what counts. */
    fun of(view: Any): Int = ids.getOrPut(view) { next++ }

    /** The ID [view] already has, or null. */
    fun peek(view: Any): Int? = ids[view]

    /**
     * One Compose view can be recorded as several nested wireframes, one per box it draws in.
     * This is the ID of the [index]th extra one; it stays the same for as long as the view exists.
     */
    fun layer(view: Any, index: Int): Int {
        val list = layerIds.getOrPut(view) { ArrayList() }
        while (list.size <= index) list.add(next++)
        return list[index]
    }

    /** The ID of the image wireframe added to a view that paints a picture behind its children. */
    fun image(view: Any): Int = imageIds.getOrPut(view) { next++ }

    companion object {
        const val ROOT_ID = 1
    }
}
