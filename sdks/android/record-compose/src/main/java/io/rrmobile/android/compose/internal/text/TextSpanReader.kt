package io.rrmobile.android.compose.internal.text

import androidx.compose.ui.text.AnnotatedString
import io.rrmobile.android.internal.InlineText

/** Reads the parts of a text that look different from the rest of it, and its links. */
internal class TextSpanReader(
    private val styles: TextStyleReader,
) {
    /**
     * The spans of [text], in the order they begin. Null when it has none. Their places are those
     * of the text as it is recorded: after [cut], and with one letter for each of its [objects].
     */
    fun read(
        text: AnnotatedString,
        cut: TextCut?,
        objects: InlineText?,
        fontScale: Float,
        fontSize: Float,
        density: Float,
    ): List<Map<String, Any?>>? {
        val spans = ArrayList<Pair<Int, MutableMap<String, Any?>>>()
        try {
            for (range in text.getLinkAnnotations(0, text.length)) {
                val start = (cut?.start(range.start) ?: range.start).let { objects?.start(it) ?: it }
                val end = (cut?.end(range.end) ?: range.end).let { objects?.end(it) ?: it }
                if (end <= start) continue
                val span = linkedMapOf<String, Any?>("start" to start, "end" to end)
                range.item.styles
                    ?.style
                    ?.let { styles.spanStyle(it, fontScale, fontSize, density) }
                    ?.takeIf { it.isNotEmpty() }
                    ?.let { span["style"] = it }
                span["link"] = true
                spans += start to span
            }
        } catch (_: Throwable) {
        }
        val links = spans.size
        for (range in text.spanStyles) {
            val spanStyle = styles.spanStyle(range.item, fontScale, fontSize, density)
            val start = (cut?.start(range.start) ?: range.start).let { objects?.start(it) ?: it }
            val end = (cut?.end(range.end) ?: range.end).let { objects?.end(it) ?: it }
            if (spanStyle.isEmpty() || end <= start) continue
            // Compose lays a link out with its style as an ordinary span over the same range.
            // That span and the link are one span here.
            val link = (0 until links).map { spans[it].second }.firstOrNull { it["start"] == start && it["end"] == end }
            if (link != null && (link["style"] == null || link["style"] == spanStyle)) {
                link.remove("link")
                link["style"] = spanStyle
                link["link"] = true
                continue
            }
            spans += start to linkedMapOf("start" to start, "end" to end, "style" to spanStyle)
        }
        return if (spans.isEmpty()) null else spans.sortedBy { it.first }.map { it.second }
    }
}
