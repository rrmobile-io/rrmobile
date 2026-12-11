package com.example.rrmobile.internal

/**
 * One wireframe, as specs/format/wireframes.md defines it. Positions and sizes
 * are in points (dp), rounded to one decimal place.
 */
internal class Wireframe(
    val id: Int,
    val type: String,
    val x: Float,
    val y: Float,
    val width: Float,
    val height: Float,
) {
    var identifier: String? = null
    var text: String? = null
    var children: MutableList<Wireframe>? = null

    fun add(child: Wireframe) {
        (children ?: ArrayList<Wireframe>().also { children = it }).add(child)
    }

    /** The JSON shape. An optional property with no value is left out. */
    fun toMap(): Map<String, Any?> {
        val map = LinkedHashMap<String, Any?>()
        map["id"] = id
        map["type"] = type
        if (type != TYPE_ROOT) {
            map["x"] = x
            map["y"] = y
        }
        map["width"] = width
        map["height"] = height
        identifier?.let { map["identifier"] = it }
        text?.let { map["text"] = it }
        children?.takeIf { it.isNotEmpty() }?.let { list -> map["children"] = list.map { it.toMap() } }
        return map
    }

    companion object {
        const val TYPE_ROOT = "root"
        const val TYPE_VIEW = "view"
        const val TYPE_TEXT = "text"
    }
}
