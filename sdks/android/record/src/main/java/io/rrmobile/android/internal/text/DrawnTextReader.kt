package io.rrmobile.android.internal.text

import android.graphics.Color
import io.rrmobile.android.internal.DrawnText
import io.rrmobile.android.internal.Wireframe
import io.rrmobile.android.internal.toPoints

/** Reads a text that drawing code drew (feature spec 007, rule 30). */
internal class DrawnTextReader(
    private val density: Float,
    private val letters: LetterStyle,
) {
    /** One line of a text drawn in code: the runs of letters that stand on one baseline. */
    private class DrawnLine(
        val first: DrawnText,
        var right: Float,
    ) {
        val text = StringBuilder(first.text)
    }

    /**
     * Fills [wireframe] with a text that drawing code drew, from the [runs] of letters the
     * recorder's canvas kept (feature spec 007, rule 30), and places it where it was drawn, in
     * points. [whole] is the text before the code cut it short. False when there is none.
     *
     * Runs on one baseline are one line, from left to right. Material draws a title that is
     * changing its size twice, one fading into the other: of two runs in one place, the one
     * that is easier to see stays.
     */
    fun drawn(
        runs: List<DrawnText>,
        whole: CharSequence?,
        wireframe: Wireframe,
    ): Boolean {
        val lines = ArrayList<DrawnLine>(2)
        for (run in runs) {
            val right = run.left + run.paint.measureText(run.text) * run.scale
            val index = lines.indexOfFirst { Math.abs(it.first.baseline - run.baseline) < 0.5f }
            if (index < 0) {
                lines.add(DrawnLine(run, right))
                continue
            }
            val line = lines[index]
            if (run.left >= line.right - 0.5f) {
                line.text.append(run.text)
                line.right = right
            } else {
                val shows = Color.alpha(run.color) - Color.alpha(line.first.color)
                if (shows > 0 || (shows == 0 && run.text.length > line.text.length)) lines[index] = DrawnLine(run, right)
            }
        }
        if (lines.isEmpty()) return false
        lines.sortBy { it.first.baseline }

        // Android does not draw the space a line ends with. It is put back between two lines, so
        // that the words stay apart.
        val text = StringBuilder()
        val breaks = ArrayList<Int>(lines.size - 1)
        for ((index, line) in lines.withIndex()) {
            if (index > 0) {
                if (text.isNotEmpty() && !text.last().isWhitespace()) text.append(' ')
                breaks.add(text.length)
            }
            text.append(line.text)
        }
        val first = lines[0].first
        val paint = first.paint
        val scale = first.scale
        val metrics = paint.fontMetrics
        val left = lines.minOf { it.first.left }
        val right = lines.maxOf { it.right }
        val top = first.baseline + metrics.ascent * scale
        val bottom = lines.last().first.baseline + metrics.descent * scale

        wireframe.text = text.toString()
        if (whole != null && whole.toString() != wireframe.text) wireframe.wholeText = whole.toString()
        wireframe.lineBreaks = breaks
        wireframe.x = points(left)
        wireframe.y = points(top)
        wireframe.width = points(right - left)
        wireframe.height = points(bottom - top)

        val style = LinkedHashMap<String, Any?>()
        val size = paint.textSize * scale
        letters.font(paint, first.color, size, style)
        if (lines.size > 1) {
            // Lines that do not all start at the same place sit in the middle, or on the right.
            if (lines.any {
                    Math.abs(it.first.left - left) > 0.5f
                }
            ) {
                style["textAlign"] = if (lines.all { Math.abs(it.right - right) <= 0.5f }) "right" else "center"
            }
            style["lineHeight"] = points((lines.last().first.baseline - first.baseline) / (lines.size - 1))
        } else {
            style["lineHeight"] = points((metrics.descent - metrics.ascent) * scale)
        }
        letters.spacing(paint.letterSpacing, size).takeIf { it != 0f }?.let { style["letterSpacing"] = it }
        letters.decoration(paint)?.let { style["textDecoration"] = it }
        wireframe.style = style
        return true
    }

    /** Pixels to points, rounded to one decimal place. */
    private fun points(pixels: Float): Float = toPoints(pixels, density)
}
