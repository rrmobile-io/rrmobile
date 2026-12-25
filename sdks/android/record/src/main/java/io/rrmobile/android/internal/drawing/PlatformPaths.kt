package io.rrmobile.android.internal.drawing

import android.graphics.Path
import android.graphics.PathIterator
import android.os.Build
import androidx.annotation.RequiresApi
import io.rrmobile.android.internal.PathSegments
import io.rrmobile.android.internal.PathWriter
import java.lang.reflect.Method

/**
 * Reads the outline of a path with what Android itself gives, so that a view is recorded the same
 * in an app with Compose and in one without.
 *
 * Android 14 (API 34) and newer hand out a path's own lines and curves. Older versions hand out
 * only the path as short straight lines (`Path.approximate`), close enough that a curve still
 * looks like one: that is public from Android 8 (API 26), and on Android 7 the same method is
 * there under the same name, not yet public, and is called by name. Where it cannot be called the
 * path is left out.
 */
internal object PlatformPaths : PathSegments {
    private val points = FloatArray(8)
    private var approximate: Method? = null
    private var looked = false

    override fun write(
        path: Path,
        writer: PathWriter,
    ): Boolean = if (Build.VERSION.SDK_INT >= 34) exact(path, writer) else approximated(path, writer)

    @RequiresApi(34)
    private fun exact(
        path: Path,
        writer: PathWriter,
    ): Boolean {
        val iterator = path.pathIterator
        val p = points
        while (iterator.hasNext()) {
            when (iterator.next(p, 0)) {
                PathIterator.VERB_MOVE -> {
                    writer.move(p[0], p[1])
                }

                PathIterator.VERB_LINE -> {
                    writer.line(p[2], p[3])
                }

                PathIterator.VERB_QUAD -> {
                    writer.quad(p[2], p[3], p[4], p[5])
                }

                PathIterator.VERB_CONIC -> {
                    conic(p[0], p[1], p[2], p[3], p[4], p[5], p[6], writer)
                }

                PathIterator.VERB_CUBIC -> {
                    writer.cubic(p[2], p[3], p[4], p[5], p[6], p[7])
                }

                PathIterator.VERB_CLOSE -> {
                    writer.close()
                }

                PathIterator.VERB_DONE -> {}
            }
        }
        return true
    }

    /**
     * A conic, the curve Android makes arcs and round corners of, as quadratic curves. It is cut
     * in half until each half is within a quarter of a pixel of a quadratic curve, at most four
     * times, the way Android's own drawing code does it.
     */
    private fun conic(
        x0: Float,
        y0: Float,
        x1: Float,
        y1: Float,
        x2: Float,
        y2: Float,
        weight: Float,
        writer: PathWriter,
    ) {
        val a = weight - 1f
        val k = a / (4f * (2f + a))
        val ex = k * (x0 - 2f * x1 + x2)
        val ey = k * (y0 - 2f * y1 + y2)
        var error = Math.sqrt((ex * ex + ey * ey).toDouble()).toFloat()
        var halvings = 0
        while (halvings < 4 && error > CONIC_TOLERANCE) {
            error *= 0.25f
            halvings++
        }
        halve(x0, y0, x1, y1, x2, y2, weight, halvings, writer)
    }

    private fun halve(
        x0: Float,
        y0: Float,
        x1: Float,
        y1: Float,
        x2: Float,
        y2: Float,
        weight: Float,
        times: Int,
        writer: PathWriter,
    ) {
        if (times == 0 || !weight.isFinite() || weight <= 0f) {
            writer.quad(x1, y1, x2, y2)
            return
        }
        val scale = 1f / (1f + weight)
        val ax = (x0 + weight * x1) * scale
        val ay = (y0 + weight * y1) * scale
        val bx = (weight * x1 + x2) * scale
        val by = (weight * y1 + y2) * scale
        val mx = (ax + bx) / 2f
        val my = (ay + by) / 2f
        val half = Math.sqrt((0.5f + weight * 0.5f).toDouble()).toFloat()
        halve(x0, y0, ax, ay, mx, my, half, times - 1, writer)
        halve(mx, my, bx, by, x2, y2, half, times - 1, writer)
    }

    /** The path as straight lines. Used below Android 14, and by a test on every version. */
    fun approximated(
        path: Path,
        writer: PathWriter,
    ): Boolean {
        val lines =
            try {
                if (Build.VERSION.SDK_INT >= 26) path.approximate(LINE_TOLERANCE) else approximateByName(path)
            } catch (_: Throwable) {
                null
            } ?: return false
        // Three numbers for each point: how far along the path it is, as a fraction, then x and y.
        // A point as far along as the one before it starts a new outline.
        var startX = 0f
        var startY = 0f
        var open = false
        var i = 0
        while (i + 2 < lines.size) {
            val x = lines[i + 1]
            val y = lines[i + 2]
            if (i == 0 || lines[i] == lines[i - 3]) {
                startX = x
                startY = y
                writer.move(x, y)
                open = true
            } else if (open && x == startX && y == startY) {
                // Back where the outline began: Android closed it.
                writer.close()
                open = false
            } else {
                writer.line(x, y)
            }
            i += 3
        }
        return true
    }

    private fun approximateByName(path: Path): FloatArray? {
        if (!looked) {
            looked = true
            approximate =
                try {
                    Path::class.java.getMethod("approximate", Float::class.javaPrimitiveType)
                } catch (_: Throwable) {
                    null
                }
        }
        return approximate?.invoke(path, LINE_TOLERANCE) as? FloatArray
    }

    /** How far, in pixels, a straight line may be from the curve it stands for. */
    private const val LINE_TOLERANCE = 0.25f
    private const val CONIC_TOLERANCE = 0.25f
}
