package io.rrmobile.android.internal

import android.graphics.Path

/** Reads the outline of a platform path into path data. */
@RRMobileInternalApi
public interface PathSegments {
    /** Writes [path] to [writer]. False when the path cannot be read: it is then left out. */
    public fun write(
        path: Path,
        writer: PathWriter,
    ): Boolean
}

/** Writes SVG path data from coordinates in pixels, multiplied by [scale]. */
@RRMobileInternalApi
public class PathWriter(
    private val scale: Float,
) {
    private val out = StringBuilder()
    private var minX = Float.POSITIVE_INFINITY
    private var minY = Float.POSITIVE_INFINITY
    private var maxX = Float.NEGATIVE_INFINITY
    private var maxY = Float.NEGATIVE_INFINITY

    /**
     * How far the points written reach, scaled, or null when none was. The points of a curve
     * count, and of an arc only its end: what it bulges past them is not counted.
     */
    public fun reach(): Reach? = if (minX > maxX || !minX.isFinite() || !maxY.isFinite()) null else Reach(minX, minY, maxX, maxY)

    private fun point(
        x: Float,
        y: Float,
    ) {
        val sx = x * scale
        val sy = y * scale
        if (sx < minX) minX = sx
        if (sx > maxX) maxX = sx
        if (sy < minY) minY = sy
        if (sy > maxY) maxY = sy
    }

    public fun move(
        x: Float,
        y: Float,
    ): Unit = command('M', x, y)

    public fun line(
        x: Float,
        y: Float,
    ): Unit = command('L', x, y)

    public fun quad(
        x1: Float,
        y1: Float,
        x: Float,
        y: Float,
    ): Unit = command('Q', x1, y1, x, y)

    public fun cubic(
        x1: Float,
        y1: Float,
        x2: Float,
        y2: Float,
        x: Float,
        y: Float,
    ): Unit = command('C', x1, y1, x2, y2, x, y)

    public fun close() {
        out.append('Z')
    }

    public fun arc(
        rx: Float,
        ry: Float,
        large: Boolean,
        sweep: Boolean,
        x: Float,
        y: Float,
    ) {
        command('A', rx, ry, 0f)
        point(x, y)
        out.append(if (large) " 1" else " 0").append(if (sweep) " 1 " else " 0 ")
        PathData.number(out, x * scale)
        out.append(' ')
        PathData.number(out, y * scale)
    }

    private fun command(
        letter: Char,
        vararg numbers: Float,
    ) {
        // An arc's first three numbers are its radii and its turn, not a point.
        if (letter != 'A') for (index in 0 until numbers.size / 2) point(numbers[index * 2], numbers[index * 2 + 1])
        out.append(letter)
        numbers.forEachIndexed { index, value ->
            if (index > 0) out.append(' ')
            PathData.number(out, value * scale)
        }
    }

    override fun toString(): String = out.toString()
}
