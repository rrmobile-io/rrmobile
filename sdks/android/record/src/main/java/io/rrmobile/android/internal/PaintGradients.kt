package io.rrmobile.android.internal

import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Matrix
import android.graphics.RadialGradient
import android.graphics.Shader
import android.os.Build
import java.lang.reflect.Field

/**
 * A gradient that fills what a paint draws, as its shader holds it, in pixels of the space the
 * paint draws in. [colors] and [offsets] have the same size, at least two, and the offsets run
 * from 0 to 1 in order. A [LINEAR] gradient runs from ([x0], [y0]) to ([x1], [y1]). A [RADIAL]
 * one has its middle at ([x0], [y0]) and reaches [radius] pixels from it. A gradient of [OTHER]
 * kind, such as one between two circles, has only its first color recorded
 * (specs/format/wireframes.md#gradients, rule 3).
 */
@RRMobileInternalApi
public class PaintGradient(
    public val kind: Int,
    public val colors: IntArray,
    public val offsets: FloatArray,
    public val x0: Float,
    public val y0: Float,
    public val x1: Float = 0f,
    public val y1: Float = 0f,
    public val radius: Float = 0f,
) {
    /** The color the format gives a gradient where it has no place for one: its first. */
    public val first: Int get() = colors[0]

    /** The same gradient, every color as see-through as [opacity] makes it, from 0 to 1. */
    public fun faded(opacity: Float): PaintGradient {
        if (opacity >= 1f) return this
        val faded =
            IntArray(colors.size) { (colors[it] and 0xFFFFFF) or (Math.round((colors[it] ushr 24) * opacity).coerceIn(0, 255) shl 24) }
        return PaintGradient(kind, faded, offsets, x0, y0, x1, y1, radius)
    }

    /**
     * The gradient as the format writes it, for a wireframe whose box is [width] by [height]
     * pixels at ([left], [top]) of the paint's space. Positions are fractions of the box, and lie
     * below 0 or above 1 where the paint spreads the gradient over more than the box (rule 1 of
     * the format's gradients). Null for a gradient of [OTHER] kind, or a box of no size.
     */
    public fun format(
        left: Float,
        top: Float,
        width: Float,
        height: Float,
        density: Float,
    ): Map<String, Any?>? {
        if (kind == OTHER || !(width > 0f) || !(height > 0f)) return null
        val stops = ArrayList<Map<String, Any?>>(colors.size)
        for (index in colors.indices) {
            val color = colors[index]
            stops.add(linkedMapOf("offset" to round3(offsets[index]), "color" to PathData.hex(color, color ushr 24)))
        }

        fun x(value: Float) = round3((value - left) / width)

        fun y(value: Float) = round3((value - top) / height)
        return if (kind == RADIAL) {
            linkedMapOf(
                "type" to "radial",
                "stops" to stops,
                "center" to listOf(x(x0), y(y0)),
                "radius" to Math.round(radius / density * 10f) / 10f,
            )
        } else {
            linkedMapOf("type" to "linear", "stops" to stops, "from" to listOf(x(x0), y(y0)), "to" to listOf(x(x1), y(y1)))
        }
    }

    /** The same gradient in the space [matrix] maps the paint's space to. */
    public fun mapped(matrix: Matrix): PaintGradient {
        if (matrix.isIdentity) return this
        val points = floatArrayOf(x0, y0, x1, y1)
        matrix.mapPoints(points)
        return PaintGradient(
            kind,
            colors,
            offsets,
            points[0],
            points[1],
            points[2],
            points[3],
            if (kind == RADIAL) matrix.mapRadius(radius) else radius,
        )
    }

    private fun round3(value: Float): Float = Math.round(value * 1000f) / 1000f + 0f

    @RRMobileInternalApi
    public companion object {
        public const val LINEAR: Int = 0
        public const val RADIAL: Int = 1
        public const val OTHER: Int = 2
    }
}

/**
 * Reads the gradient of a paint's shader: a `LinearGradient` or a `RadialGradient` (feature
 * spec 007, rule 43). Android has no getter for a shader's colors, so they are read
 * from the shader's private fields, by name, as each Android version lays them out. Up to Android
 * 9 a shader keeps its colors as ints; from Android 10 on as longs, in a field that Android does
 * not let apps read. A field Android hides is not among a class's declared fields, so it is found
 * missing without being asked for, and the shader is then not read: what it fills is recorded as
 * it would be with no gradient. The fields are looked up once for each class. Main thread only.
 */
internal object PaintGradients {
    private val layouts = HashMap<Class<*>, Layout?>()
    private val local = Matrix()

    /** The gradient of [shader] in the space its paint draws in, or null when it cannot be read. */
    fun of(shader: Shader?): PaintGradient? {
        if (shader == null) return null
        // A sweep has no place in the format, and a shader of any other kind holds no colors of its own.
        val type =
            when (shader) {
                is LinearGradient -> LinearGradient::class.java
                is RadialGradient -> RadialGradient::class.java
                else -> return null
            }
        val gradient =
            try {
                val layout =
                    if (layouts.containsKey(type)) {
                        layouts[type]
                    } else {
                        Layout.of(type, LONG_COLORS, FOCAL).also {
                            layouts[type] = it
                        }
                    }
                layout?.read(shader, ::argb)
            } catch (_: Throwable) {
                null
            } ?: return null
        // A shader may be moved, turned or scaled by a matrix of its own.
        return try {
            if (shader.getLocalMatrix(local)) gradient.mapped(local) else gradient
        } catch (_: Throwable) {
            null
        }
    }

    /** Android 10 keeps a shader's colors as longs. */
    private val LONG_COLORS = Build.VERSION.SDK_INT >= 29

    /** Android 12 lets a radial gradient start from a second circle. */
    private val FOCAL = Build.VERSION.SDK_INT >= 31

    /** A color long as an ARGB int, in sRGB. */
    private fun argb(color: Long): Int =
        if (color and 0x3FL == 0L) {
            (color ushr 32).toInt()
        } else if (Build.VERSION.SDK_INT >= 26) {
            Color.toArgb(color)
        } else {
            0
        }

    /**
     * Where one shader class keeps what the recorder reads, found by name among the class's
     * declared fields. The names are those of Android's sources from Android 7 on.
     */
    internal class Layout private constructor(
        private val radial: Boolean,
        private val points: Array<Field>,
        private val colors: Field?,
        private val longs: Field?,
        private val pair: Array<Field>?,
        private val positions: Field?,
        private val focal: Array<Field>?,
    ) {
        /** The gradient [shader] holds. [argb] turns a color long into an int. Null when it holds none that can be read. */
        fun read(
            shader: Any,
            argb: (Long) -> Int,
        ): PaintGradient? {
            val colors: IntArray =
                when {
                    longs != null -> {
                        (longs.get(shader) as? LongArray)?.let { list -> IntArray(list.size) { argb(list[it]) } }
                    }

                    else -> {
                        (colors?.get(shader) as? IntArray)?.clone()
                            ?: pair?.let { intArrayOf(it[0].getInt(shader), it[1].getInt(shader)) }
                    }
                } ?: return null
            if (colors.size < 2) return null
            val positions = positions?.get(shader) as? FloatArray
            if (positions != null && positions.size != colors.size) return null
            val offsets =
                FloatArray(colors.size) { index -> positions?.get(index)?.coerceIn(0f, 1f) ?: (index.toFloat() / (colors.size - 1)) }
            // Android draws positions that go back as if each were at least the one before it.
            for (index in 1 until offsets.size) if (offsets[index] < offsets[index - 1]) offsets[index] = offsets[index - 1]
            val values = FloatArray(points.size) { points[it].getFloat(shader) }
            if (!radial) return PaintGradient(PaintGradient.LINEAR, colors, offsets, values[0], values[1], values[2], values[3])
            if (!(values[2] > 0f)) return null
            // A gradient that starts from a circle of its own, or from another point, is not a plain radial one.
            val kind = if (focal != null && startsElsewhere(focal, shader, values)) PaintGradient.OTHER else PaintGradient.RADIAL
            return PaintGradient(kind, colors, offsets, values[0], values[1], radius = values[2])
        }

        private fun startsElsewhere(
            focal: Array<Field>,
            shader: Any,
            values: FloatArray,
        ): Boolean = focal[0].getFloat(shader) != values[0] || focal[1].getFloat(shader) != values[1] || focal[2].getFloat(shader) != 0f

        companion object {
            /**
             * The layout of [type]: a linear gradient's when it has `mX0`, a radial one's when it
             * has `mRadius`. With [longColors] the colors are in `mColorLongs`, and the int fields
             * that Android 10 still declares are left unused, never read as colors. With [focal] a
             * radial gradient must also say where it starts. Null when a field is missing.
             */
            fun of(
                type: Class<*>,
                longColors: Boolean,
                focal: Boolean,
            ): Layout? {
                val fields = HashMap<String, Field>()
                for (field in type.declaredFields) fields[field.name] = field

                fun get(name: String): Field? = fields[name]?.also { it.isAccessible = true }

                fun all(vararg names: String): Array<Field>? {
                    val found = names.map { get(it) ?: return null }
                    return found.toTypedArray()
                }
                val radial = fields.containsKey("mRadius")
                val points = (if (radial) all("mX", "mY", "mRadius") else all("mX0", "mY0", "mX1", "mY1")) ?: return null
                val positions = get("mPositions") ?: return null
                if (longColors) {
                    val longs = get("mColorLongs") ?: return null
                    val starts = if (radial && focal) all("mFocalX", "mFocalY", "mFocalRadius") ?: return null else null
                    return Layout(radial, points, null, longs, null, positions, starts)
                }
                val colors = get("mColors") ?: return null
                val pair = (if (radial) all("mCenterColor", "mEdgeColor") else all("mColor0", "mColor1")) ?: return null
                return Layout(radial, points, colors, null, pair, positions, null)
            }
        }
    }
}
