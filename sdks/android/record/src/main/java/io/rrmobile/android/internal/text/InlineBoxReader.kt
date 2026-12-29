package io.rrmobile.android.internal.text

import android.graphics.Paint
import android.text.Layout
import android.text.Spanned
import android.text.TextPaint
import android.text.style.DynamicDrawableSpan
import android.text.style.ReplacementSpan
import android.view.View
import io.rrmobile.android.internal.InlineBox
import io.rrmobile.android.internal.InlineText
import io.rrmobile.android.internal.RecordingCanvas
import io.rrmobile.android.internal.Wireframe
import io.rrmobile.android.internal.drawing.Piece
import io.rrmobile.android.internal.drawing.PlatformPaths
import io.rrmobile.android.internal.toPoints
import io.rrmobile.android.internal.views.ViewReading
import io.rrmobile.android.internal.views.ViewSlots
import java.util.WeakHashMap

/** Reads what the spans of a text draw in place of letters (feature spec 007, rule 18). Main thread only. */
internal class InlineBoxReader(
    private val density: Float,
    private val longest: Int,
) {
    private val work = TextPaint()

    /**
     * The inline boxes of a text (rule 18): each as large as its span says, and a span that
     * shows a drawable, such as an `ImageSpan`, holds an image of the drawable.
     */
    fun inline(
        view: View,
        paint: TextPaint,
        layout: Layout,
        text: Spanned,
        replaced: List<Replaced>,
        boxes: InlineText,
        reading: ViewReading,
    ): List<InlineBox> {
        val list = ArrayList<InlineBox>(replaced.size)
        // The wireframes in the boxes are parts of the view, counted through the text.
        var slot = ViewSlots.INLINE
        for (item in replaced) {
            val span = item.span
            work.set(paint)
            metrics.ascent = 0
            metrics.descent = 0
            val width =
                try {
                    span.getSize(work, text, item.from, item.to, metrics)
                } catch (_: Throwable) {
                    // An app's own span that fails takes no room.
                    0
                }
            // A span says how high it is by the room it asks for above and below the baseline.
            var height = metrics.descent - metrics.ascent
            var align: String? = null
            var children: List<Wireframe> = emptyList()
            if (span is DynamicDrawableSpan) {
                val look = lookOf(span, reading)
                if (look != null) {
                    height = look.height
                    // A text with more of them than a view has slots for keeps the boxes, empty.
                    if (slot + look.pieces.size <= ViewSlots.INLINE + ViewSlots.MOST_INLINE) {
                        children = look.wireframes(view, slot, reading)
                        slot += look.pieces.size
                    }
                }
                // The baseline is the format's default.
                align =
                    when (span.verticalAlignment) {
                        DynamicDrawableSpan.ALIGN_BOTTOM -> "bottom"
                        DynamicDrawableSpan.ALIGN_CENTER -> "center"
                        else -> null
                    }
            }
            var baseline = -metrics.ascent
            if (height <= 0) {
                val line = layout.getLineForOffset(item.from)
                height = layout.getLineBottom(line) - layout.getLineTop(line)
                baseline = layout.getLineBaseline(line) - layout.getLineTop(line)
            }
            // Any other span draws in code, which is run as a view's drawing code is (rule 18).
            val hasSize = width > 0 && height > 0
            if (span !is DynamicDrawableSpan && hasSize && slot < ViewSlots.INLINE + ViewSlots.MOST_INLINE) {
                drawn(view, paint, span, text, item.from, item.to, width, height, baseline, slot, reading)?.let {
                    children = listOf(it)
                    slot++
                }
            }
            list.add(InlineBox(boxes.start(item.shownFrom), points(width.toFloat()), points(height.toFloat()), align, children))
        }
        return list
    }

    /** The canvas a span's drawing code is run into, made the first time one is. */
    private var spanCanvas: RecordingCanvas? = null

    /**
     * What [span] draws in its box, [width] by [height] pixels with the baseline [baseline]
     * pixels below its top, as a drawing in the box, or null when it draws no shape. Letters it
     * draws are left out, as in any drawing made in code. The span draws with a copy of the
     * view's paint.
     */
    private fun drawn(
        view: View,
        paint: TextPaint,
        span: ReplacementSpan,
        text: Spanned,
        from: Int,
        to: Int,
        width: Int,
        height: Int,
        baseline: Int,
        slot: Int,
        reading: ViewReading,
    ): Wireframe? {
        val canvas = spanCanvas ?: RecordingCanvas(PlatformPaths, longest).also { spanCanvas = it }
        canvas.reset(density, width, height, tints = true, ofView = true)
        work.set(paint)
        try {
            span.draw(canvas, text, from, to, 0f, 0, baseline, height, work)
        } catch (_: Throwable) {
            // An app's own span that fails draws nothing.
            return null
        }
        val vector = canvas.result().behind ?: return null
        val part = Wireframe(reading.ids.part(view, slot), Wireframe.TYPE_IMAGE, 0f, 0f, points(width.toFloat()), points(height.toFloat()))
        part.put("vector", vector)
        part.drawn = true
        part.ownerIdentifier = reading.identifier
        return part
    }

    /** What the drawable of a span shows, read once for each span: some spans load their picture every time they are asked for it. */
    private class SpanLook(
        val height: Int,
        val pieces: List<Piece>,
        val inline: Boolean,
    ) {
        /** The wireframes of the drawable, placed in the span's box. Their IDs are the slots of [view] from [slot] on. */
        fun wireframes(
            view: View,
            slot: Int,
            reading: ViewReading,
        ): List<Wireframe> {
            if (pieces.isEmpty()) return emptyList()
            val list = ArrayList<Wireframe>(pieces.size)
            for ((index, piece) in pieces.withIndex()) {
                val style = piece.style
                val part =
                    Wireframe(
                        reading.ids.part(view, slot + index),
                        if (style != null) Wireframe.TYPE_VIEW else Wireframe.TYPE_IMAGE,
                        reading.points(piece.left),
                        reading.points(piece.top),
                        reading.points(piece.width),
                        reading.points(piece.height),
                    )
                if (style != null) {
                    part.style = LinkedHashMap(style)
                } else if (piece.vector != null) {
                    part.put("vector", piece.vector)
                    part.drawn = true
                } else if (piece.src != null && reading.inline) {
                    // A small vector drawable in one color (feature spec 005, rule 16), and never in a masked view.
                    part.put("src", piece.src)
                    part.put("fit", "fill")
                }
                part.ownerIdentifier = reading.identifier
                list.add(part)
            }
            return list
        }
    }

    private val looks = WeakHashMap<Any, SpanLook>()
    private val metrics = Paint.FontMetricsInt()

    private fun lookOf(
        span: DynamicDrawableSpan,
        reading: ViewReading,
    ): SpanLook? {
        val inline = reading.inline
        // A look read in a masked view has no PNG: it is read again once the view is not masked.
        looks[span]?.let { if (it.inline || !inline) return it }
        val drawable =
            try {
                span.drawable
            } catch (_: Throwable) {
                null
            } ?: return null
        val pieces = ArrayList<Piece>(1)
        reading.drawables.read(drawable, pieces, true, inline)
        // The span draws the drawable at its bounds in a box that starts at the bounds' origin, and is as high as their bottom.
        val look = SpanLook(drawable.bounds.bottom, if (pieces.size > MOST_PIECES) pieces.subList(0, MOST_PIECES) else pieces, inline)
        looks[span] = look
        return look
    }

    /** Pixels to points, rounded to one decimal place. */
    private fun points(pixels: Float): Float = toPoints(pixels, density)

    private companion object {
        /** How many wireframes the drawable of one span may be. More are left out. */
        const val MOST_PIECES = 4
    }
}
