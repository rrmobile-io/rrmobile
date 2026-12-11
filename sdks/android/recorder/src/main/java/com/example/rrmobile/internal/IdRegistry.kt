package com.example.rrmobile.internal

import java.util.WeakHashMap

/**
 * Gives every recorded view its wireframe ID. A view keeps its ID for as long
 * as it exists, and an ID is never given to a second view in one recording.
 * Used on the main thread only.
 */
internal class IdRegistry {
    private val ids = WeakHashMap<Any, Int>()
    private var next = ROOT_ID + 1

    /** [view] is an Android view or a Compose layout node; identity is what counts. */
    fun of(view: Any): Int = ids.getOrPut(view) { next++ }

    companion object {
        const val ROOT_ID = 1
    }
}
