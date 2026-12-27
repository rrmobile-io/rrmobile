package io.rrmobile.android.internal.react

import android.view.View
import io.rrmobile.android.internal.PaintGradient
import java.lang.reflect.Field

/**
 * Reads the gradient of the two libraries React Native apps fade with, react-native-linear-gradient
 * and expo-linear-gradient (feature spec 010, rules 32 and 33). Each has a view that fills itself
 * with a shader, whose colors Android keeps to itself. The view keeps what the app gave it, and
 * that is read through reflection, as all of React Native is (rule 1). Main thread only.
 */
internal class ReactGradients {
    private class Access(
        type: Class<*>,
    ) {
        val colors: Field? = field(type, "mColors")
        val locations: Field? = field(type, "mLocations")
        val radii: Field? = field(type, "mBorderRadii")
        val start: Field? = field(type, "mStartPoint") ?: field(type, "mStartPos")
        val end: Field? = field(type, "mEndPoint") ?: field(type, "mEndPos")

        // react-native-linear-gradient alone has these.
        val byAngle: Field? = field(type, "mUseAngle")
        val angle: Field? = field(type, "mAngle")
        val middle: Field? = field(type, "mAngleCenter")

        private fun field(
            type: Class<*>,
            name: String,
        ): Field? = ReactNativeViews.fieldNamed(type, name)
    }

    private val accesses = HashMap<Class<*>, Access>()

    /** The gradient of [view], a view of one of [VIEWS], in its own pixels. Null when it has none, or cannot be read. */
    fun gradient(view: View): PaintGradient? =
        try {
            val access = accesses.getOrPut(view.javaClass) { Access(view.javaClass) }
            val colors = (access.colors?.get(view) as? IntArray)?.takeIf { it.size > 1 }
            val offsets = colors?.let { offsets(view, access, it.size) }
            val (startX, startY, endX, endY) = ends(view, access)
            if (colors == null || offsets == null || !(offsets + startX + startY + endX + endY).all { it.isFinite() }) {
                null
            } else {
                PaintGradient(PaintGradient.LINEAR, colors.copyOf(), offsets, startX, startY, endX, endY)
            }
        } catch (_: Throwable) {
            null
        }

    /** The place of each of [count] colors, spread evenly when the app gave none. Null when they do not fit the colors. */
    private fun offsets(
        view: View,
        access: Access,
        count: Int,
    ): FloatArray? {
        val field = access.locations ?: return null
        val given = field.get(view) as? FloatArray ?: FloatArray(count) { it / (count - 1f) }
        return given.takeIf { it.size == count }?.copyOf()
    }

    /** Where the gradient starts and ends, x and y of each, in the view's pixels. */
    private fun ends(
        view: View,
        access: Access,
    ): FloatArray {
        val width = view.width.toFloat()
        val height = view.height.toFloat()
        if (access.byAngle?.getBoolean(view) == true) {
            val middle = access.middle?.get(view) as FloatArray
            return ends(access.angle!!.getFloat(view), middle[0] * width, middle[1] * height, width, height)
        }
        val start = access.start?.get(view) as FloatArray
        val end = access.end?.get(view) as FloatArray
        return floatArrayOf(start[0] * width, start[1] * height, end[0] * width, end[1] * height)
    }

    /** The radius of each corner of [view] in pixels: top left, top right, bottom right, bottom left. Null for square ones. */
    fun corners(view: View): FloatArray? =
        try {
            val radii = accesses[view.javaClass]?.radii?.get(view) as? FloatArray
            val corners = if (radii != null && radii.size == 8) FloatArray(4) { radii[it * 2] } else null
            corners?.takeIf { all -> all.all { it.isFinite() } && all.any { it > 0f } }
        } catch (_: Throwable) {
            null
        }

    companion object {
        /** The view of react-native-linear-gradient, and that of expo-linear-gradient. */
        val VIEWS: Set<String> = setOf("com.BV.LinearGradient.LinearGradientView", "expo.modules.lineargradient.LinearGradientView")

        /**
         * Where a gradient at [angle] degrees, clockwise from one that runs up, starts and ends
         * in a box of [width] by [height] pixels: x and y of each. Its line goes through
         * ([middleX], [middleY]) and is as long as makes the first and the last color meet the
         * corners, as in CSS.
         */
        fun ends(
            angle: Float,
            middleX: Float,
            middleY: Float,
            width: Float,
            height: Float,
        ): FloatArray {
            val turn = Math.toRadians(angle.toDouble())
            val x = Math.sin(turn)
            val y = -Math.cos(turn)
            val half = (Math.abs(width * x) + Math.abs(height * y)) / 2
            val dx = (x * half).toFloat()
            val dy = (y * half).toFloat()
            return floatArrayOf(middleX - dx, middleY - dy, middleX + dx, middleY + dy)
        }
    }
}
