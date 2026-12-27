package io.rrmobile.android.internal.react

import android.graphics.Paint
import android.graphics.Path
import android.view.View
import android.view.ViewGroup
import java.lang.reflect.Field
import java.lang.reflect.Method

/**
 * Finds the color of a shape of react-native-svg that is filled or outlined with a gradient, where
 * Android keeps a shader's colors to itself (feature spec 010, rule 29). The library's view of a
 * shape keeps the path it draws and the name of its gradient, and the `<Svg>` around it knows the
 * gradient by that name. Asked while the library draws, when each view has the values it draws with.
 * Read through reflection: what cannot be read is null. Main thread only.
 */
internal class ReactSvgPaints {
    private val fields = HashMap<Pair<Class<*>, String>, Field?>()
    private var brushOf: Method? = null

    /** The first color of the gradient that [paint] draws [path] with in [svg], or null. */
    fun first(
        svg: View,
        path: Path,
        paint: Paint,
    ): Int? =
        try {
            val shape = shape(svg, path)
            val stroke = paint.style == Paint.Style.STROKE
            val source = shape?.let { value(it, if (stroke) "stroke" else "fill") }
            // The kind of paint, 1 for one with a name, and the name.
            if (shape == null || source == null || item(source, "getInt", 0) != 1) {
                null
            } else {
                val name = item(source, "getString", 1) as String
                val find =
                    brushOf ?: classOf(svg).getDeclaredMethod("getDefinedBrush", String::class.java).also {
                        it.isAccessible = true
                        brushOf = it
                    }
                // Each stop is its place and its color.
                val stops = find.invoke(svg, name)?.let { value(it, "mColors") }
                val color = stops?.let { item(it, "getInt", 1) } as Int?
                val opacity = (number(shape, "mOpacity") * number(shape, if (stroke) "strokeOpacity" else "fillOpacity")).coerceIn(0f, 1f)
                color?.let { (it and RGB) or (Math.round((it ushr ALPHA) * opacity) shl ALPHA) }
            }
        } catch (_: Throwable) {
            null
        }

    private fun shape(
        view: View,
        path: Path,
    ): View? =
        when {
            value(view, "mPath") === path -> view
            view is ViewGroup -> (0 until view.childCount).firstNotNullOfOrNull { index -> view.getChildAt(index)?.let { shape(it, path) } }
            else -> null
        }

    private fun value(
        of: Any,
        name: String,
    ): Any? = fields.getOrPut(of.javaClass to name) { ReactNativeViews.fieldNamed(of.javaClass, name) }?.get(of)

    private fun number(
        of: Any,
        name: String,
    ): Float = (value(of, name) as? Number)?.toFloat() ?: 1f

    /** An item of React Native's `ReadableArray`, by the interface's own methods. */
    private fun item(
        array: Any,
        getter: String,
        index: Int,
    ): Any? =
        array.javaClass
            .getMethod(getter, Int::class.javaPrimitiveType)
            .also { it.isAccessible = true }
            .invoke(array, index)

    private fun classOf(svg: View): Class<*> {
        var current: Class<*> = svg.javaClass
        while (current.name != ReactSvgDrawings.SVG) current = current.superclass
        return current
    }

    private companion object {
        const val RGB = 0xFFFFFF

        /** Where a color's opacity starts, in bits. */
        const val ALPHA = 24
    }
}
