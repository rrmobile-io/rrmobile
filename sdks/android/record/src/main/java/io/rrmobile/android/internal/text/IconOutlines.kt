package io.rrmobile.android.internal.text

import android.graphics.Path
import android.text.Layout
import android.text.Spanned
import android.text.TextPaint
import android.text.style.CharacterStyle
import io.rrmobile.android.internal.Glyphs
import io.rrmobile.android.internal.PathData
import io.rrmobile.android.internal.PathWriter
import io.rrmobile.android.internal.Reach
import io.rrmobile.android.internal.Wireframe
import io.rrmobile.android.internal.drawing.PlatformPaths
import java.util.WeakHashMap

/** Reads the outlines of the letters of an icon font (feature spec 007, rule 44). Main thread only. */
internal class IconOutlines(
    private val density: Float,
) {
    private val work = TextPaint()
    private val glyphPath = Path()
    private val icons = WeakHashMap<Layout, Icon>()

    /**
     * The outlines of the letters of [wireframe], a text just read from the first [lines] lines of
     * [layout], when every one is a letter of an icon font: a character of Unicode's private use
     * areas, which only the app's own font can draw (feature spec 007, rule 44). Each run of
     * letters in one style is a path in its color, where the layout drew it. Null for any other
     * text, for letters the font has no outline for, and for outlines too long to record.
     */
    fun glyphs(
        layout: Layout,
        source: CharSequence,
        lines: Int,
        paint: TextPaint,
        color: Int,
        wireframe: Wireframe,
    ): Glyphs? {
        val shown = wireframe.text ?: return null
        if (!IconLetters.only(shown) || !IconLetters.only(source)) return null
        // An icon that stays on the screen keeps its layout, and its outlines are made once.
        val clip = wireframe.style?.get("clip") == true
        val kept = icons[layout]
        if (kept != null && kept.matches(shown, color, wireframe.width, wireframe.height, clip)) return kept.glyphs
        val made = outlines(layout, source, lines, paint, color, wireframe)
        icons[layout] = Icon(shown, color, wireframe.width, wireframe.height, clip, made)
        return made
    }

    /** What [glyphs] made for a layout, and what it made it from. */
    private class Icon(
        val text: String,
        val color: Int,
        val width: Float,
        val height: Float,
        val clip: Boolean,
        val glyphs: Glyphs?,
    ) {
        fun matches(
            text: String,
            color: Int,
            width: Float,
            height: Float,
            clip: Boolean,
        ): Boolean = this.text == text && this.color == color && this.width == width && this.height == height && this.clip == clip
    }

    private fun outlines(
        layout: Layout,
        source: CharSequence,
        lines: Int,
        paint: TextPaint,
        color: Int,
        wireframe: Wireframe,
    ): Glyphs? {
        return try {
            val spanned = source as? Spanned
            val text = source.toString()
            val paths = ArrayList<Map<String, Any?>>(1)
            var reach: Reach? = null
            var length = 0
            for (line in 0 until lines) {
                val end = layout.getLineVisibleEnd(line)
                var from = layout.getLineStart(line)
                while (from < end) {
                    val to = spanned?.nextSpanTransition(from, end, CharacterStyle::class.java) ?: end
                    work.set(paint)
                    work.color = color
                    spanned?.getSpans(from, to, CharacterStyle::class.java)?.forEach { it.updateDrawState(work) }
                    glyphPath.rewind()
                    work
                        .getTextPath(
                            text,
                            from,
                            to,
                            layout.getPrimaryHorizontal(from),
                            (layout.getLineBaseline(line) + work.baselineShift).toFloat(),
                            glyphPath,
                        )
                    val writer = PathWriter(1f / density)
                    if (!PlatformPaths.write(glyphPath, writer)) return null
                    val d = writer.toString()
                    val drawn = writer.reach()
                    if (d.isNotEmpty() && drawn != null) {
                        length += d.length
                        if (length > MOST_PATH_DATA) return null
                        paths.add(linkedMapOf("type" to "path", "d" to d, "fill" to PathData.hex(work.color)))
                        reach = reach?.union(drawn) ?: drawn
                    }
                    from = to
                }
            }
            val drawn = reach ?: return null
            // The drawing's box is the text's, grown where a letter reaches outside it: the replay
            // draws a drawing inside its box only. A text that is cut off at its box stays in it.
            val own = Reach(0f, 0f, wireframe.width, wireframe.height)
            val box = if (wireframe.style?.get("clip") == true) own else drawn.union(own)
            val moved = box.left < 0f || box.top < 0f
            val children: List<Map<String, Any?>> =
                if (!moved) {
                    paths
                } else {
                    listOf(
                        linkedMapOf(
                            "type" to "group",
                            "transform" to listOf(1, 0, 0, 1, PathData.round2(-box.left), PathData.round2(-box.top)),
                            "children" to paths,
                        ),
                    )
                }
            val vector =
                linkedMapOf<String, Any?>(
                    "width" to PathData.round2(box.right - box.left),
                    "height" to PathData.round2(box.bottom - box.top),
                    "children" to children,
                )
            Glyphs(
                PathData.round2(box.left),
                PathData.round2(box.top),
                PathData.round2(box.right - box.left),
                PathData.round2(box.bottom - box.top),
                vector,
            )
        } catch (_: Throwable) {
            null
        }
    }

    private companion object {
        /** The most path data a drawing may hold, in characters (specs/format/wireframes.md, "Drawings", rule 7). */
        const val MOST_PATH_DATA = 10_000
    }
}
