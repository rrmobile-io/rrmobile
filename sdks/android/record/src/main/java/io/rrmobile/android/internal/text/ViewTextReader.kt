package io.rrmobile.android.internal.text

import android.graphics.Color
import android.os.Build
import android.text.Layout
import android.text.Spanned
import android.text.SpannedString
import android.view.View
import android.widget.TextView
import io.rrmobile.android.internal.DrawnText
import io.rrmobile.android.internal.PaintGradient
import io.rrmobile.android.internal.PaintGradients
import io.rrmobile.android.internal.PathData
import io.rrmobile.android.internal.Wireframe
import io.rrmobile.android.internal.toPoints
import io.rrmobile.android.internal.views.ViewReading
import io.rrmobile.android.internal.views.ViewTraits

/**
 * Reads what a `TextView` shows (feature spec 007, rules 15 to 18 and 20): the text as the screen
 * shows it, the box its letters were laid out in, where its lines begin, its style, its spans and
 * the boxes of what is drawn in place of letters.
 * All of it comes from the view and its `Layout`, which are public API. Main thread only.
 */
internal class ViewTextReader(
    private val density: Float,
    longest: Int,
) {
    private val letters = LetterStyle(density)
    private val spans = TextSpanReader(density, letters)
    private val inlines = InlineBoxReader(density, longest)
    private val icons = IconOutlines(density, longest)
    private val prepared = PreparedTextReader(density, letters, spans, inlines, icons)
    private val drawn = DrawnTextReader(density, letters)
    private val paragraphs = ViewParagraphs(density)

    /**
     * Fills [wireframe] with the text [view] shows, and places it in the view: `x` and `y` are
     * measured from the view's top left corner, in points. False when the view shows no letters,
     * or was not laid out yet.
     */
    fun text(
        view: TextView,
        wireframe: Wireframe,
        reading: ViewReading,
    ): Boolean {
        val layout = view.layout ?: return false
        val source = layout.text
        if (source.isEmpty()) return false
        var lines = layout.lineCount
        if (lines <= 0) return false
        // A text that may have only so many lines stops at the end of the last one it shows.
        val most = view.maxLines
        val cut = most in 1 until lines
        if (cut) lines = most
        val laid = LaidText.of(layout, source, lines)
        val end = laid.end
        val replaced = laid.replaced
        val boxes = laid.boxes
        val offsets = laid.offsets

        wireframe.text = boxes?.text(laid.shown) ?: laid.shown
        // A text that was cut short is matched against the patterns in full (specs/api/privacy.md).
        if (cut || laid.cutShort || anyEllipsis(layout, lines)) wireframe.wholeText = view.text?.toString()
        wireframe.lineBreaks = lineBreaks(layout, lines, offsets)

        val style = LinkedHashMap<String, Any?>()
        style(view, view.currentTextColor, layout, lines, style)
        place(view, layout, layout.getLineBottom(lines - 1), lines, wireframe, style)
        val gradient = gradient(view, wireframe, style)
        if (source is Spanned) {
            val spans = this.spans.spans(view.paint, view.currentTextColor, source, end, offsets)
            // React Native's text view of 0.88 is a TextView: it is recorded as the text view of
            // 0.89 is, what every letter shares in the text's style (feature spec 010, rules 4 and 5).
            wireframe.spans =
                if (reading.trait and ViewTraits.REACT != 0) SharedSpanStyle.hoist(spans, wireframe.text?.length ?: 0, style) else spans
            if (replaced != null && boxes != null) {
                wireframe.inline = inlines.inline(view, view.paint, layout, source, replaced, boxes, reading)
            }
        }
        if (style.isNotEmpty()) wireframe.style = style
        if (!cut && !laid.cutShort && replaced == null) {
            wireframe.glyphs = icons.glyphs(layout, source, lines, view.paint, view.currentTextColor, wireframe)
            if (wireframe.glyphs != null) return true
        }
        // A text with paragraph styles is recorded paragraph by paragraph (rule 17), and so is a
        // text whose paragraphs sit on different sides, as each paragraph in the direction of its
        // own script does.
        val spanned = source as? Spanned
        if ((spanned != null && paragraphs.styled(spanned, end)) || paragraphs.sides(view, layout, source, lines)) {
            paragraphs.split(view, layout, spanned ?: SpannedString(source), lines, offsets::start, wireframe, reading, gradient)
        }
        return true
    }

    /** Fills [wireframe] with the text a React Native text view draws itself, as [PreparedTextReader.prepared] says. */
    fun prepared(
        view: View,
        prepared: PreparedText,
        wireframe: Wireframe,
        reading: ViewReading,
    ): Boolean = this.prepared.prepared(view, prepared, wireframe, reading)

    /** Fills [wireframe] with a text that drawing code drew, as [DrawnTextReader.drawn] says. */
    fun drawn(
        runs: List<DrawnText>,
        whole: CharSequence?,
        wireframe: Wireframe,
    ): Boolean = drawn.drawn(runs, whole, wireframe)

    /**
     * Gives [style] the gradient the view fills its letters with, a shader on its paint, where
     * Android lets the shader be read (rules 16 and 43): a linear or radial one as
     * `colorGradient`, in place of the color, and any other kind as its first color. [wireframe]
     * has the text's box already. The view draws its layout at the top left corner of that box,
     * and the shader is in the layout's space. Returns the gradient, faded as the view draws it,
     * or null.
     */
    private fun gradient(
        view: TextView,
        wireframe: Wireframe,
        style: MutableMap<String, Any?>,
    ): PaintGradient? {
        val shader = view.paint.shader ?: return null
        // The text color's own transparency fades the gradient; its color is not drawn.
        val gradient = PaintGradients.of(shader)?.faded(Color.alpha(view.currentTextColor) / 255f) ?: return null
        val format = gradient.format(0f, 0f, wireframe.width * density, wireframe.height * density, density)
        if (format != null) {
            style.remove("color")
            style["colorGradient"] = format
        } else {
            style["color"] = PathData.hex(gradient.first)
        }
        return gradient
    }

    /**
     * Fills [wireframe] with the hint [view] shows while its text is empty (rule 20). Android lays
     * the hint out in a layout of its own that it does not hand out, so the hint is placed where
     * the text would be, and its lines are known only when the view has one line.
     */
    fun hint(
        view: TextView,
        wireframe: Wireframe,
    ): Boolean {
        val hint = view.hint
        if (hint.isNullOrEmpty() || !view.text.isNullOrEmpty()) return false
        val layout = view.layout ?: return false
        wireframe.text = hint.toString()
        if (singleLine(view)) wireframe.lineBreaks = emptyList()
        val style = LinkedHashMap<String, Any?>()
        style(view, view.currentHintTextColor, layout, 1, style)
        // The empty text's layout takes the view's direction, while Android lays the hint out in
        // the direction of its own letters: a Latin hint starts at the left in right to left.
        hintSide(view, layout, hint)?.let { side -> if (side.isEmpty()) style.remove("textAlign") else style["textAlign"] = side }
        // The text area, which is at least the one line the empty text takes.
        val area = view.height - view.totalPaddingTop - view.totalPaddingBottom
        place(view, layout, maxOf(layout.height, area), 1, wireframe, style)
        style.remove("clip")
        if (style.isNotEmpty()) wireframe.style = style
        return true
    }

    /** True for a view that shows its text on one line. */
    fun singleLine(view: TextView): Boolean = if (Build.VERSION.SDK_INT >= 29) view.isSingleLine else view.maxLines == 1

    /**
     * Places [wireframe] in the box the letters were laid out in, inside the view's padding
     * (rule 15). A text whose letters reach outside the room the view has for them is cut off
     * there; one whose letters fit is not, however wide the box it was laid out in.
     */
    private fun place(
        view: TextView,
        layout: Layout,
        textHeight: Int,
        lines: Int,
        wireframe: Wireframe,
        style: MutableMap<String, Any?>,
    ) {
        val left = view.totalPaddingLeft
        val top = view.totalPaddingTop
        var width = layout.width
        var height = textHeight
        val roomWidth = view.width - left - view.totalPaddingRight
        val roomHeight = view.height - top - view.extendedPaddingBottom
        // A text that scrolls sideways, such as any text on one line, is laid out in a box as
        // wide as Android can make one, and its letters may still fit.
        if (width > roomWidth && roomWidth > 0) {
            width = roomWidth
            if (sticksOut(view, layout, lines, roomWidth)) style["clip"] = true
        }
        if (height > roomHeight + 1 && roomHeight > 0) {
            height = roomHeight
            style["clip"] = true
        }
        wireframe.x = points(left.toFloat())
        wireframe.y = points(top.toFloat())
        wireframe.width = points(width.toFloat())
        wireframe.height = points(height.toFloat())
    }

    /**
     * True when the letters of one of the first [lines] lines of [layout] reach outside the
     * [room] the view has for them across. The view draws its layout moved back by its scroll
     * position and cuts it off at its padding.
     */
    private fun sticksOut(
        view: TextView,
        layout: Layout,
        lines: Int,
        room: Int,
    ): Boolean {
        val scroll = view.scrollX
        for (line in 0 until lines) {
            if (layout.getLineLeft(line) - scroll < -EDGE || layout.getLineRight(line) - scroll > room + EDGE) return true
        }
        return false
    }

    /**
     * Writes the style [view] draws its text with (rule 16) into [style], in [color]. [layout]
     * and [lines] give the alignment and the height of a line; an input passes no layout.
     */
    fun style(
        view: TextView,
        color: Int,
        layout: Layout?,
        lines: Int,
        style: MutableMap<String, Any?>,
    ) {
        val paint = view.paint
        val size = view.textSize
        letters.font(paint, color, size, style)
        if (layout != null) {
            textSide(view, layout, 0)?.let { style["textAlign"] = it }
            // One line is as high as the screen shows it. Several are as far apart as the view lays them out.
            val lineHeight =
                if (lines == 1 &&
                    layout.lineCount > 0
                ) {
                    (layout.getLineBottom(0) - layout.getLineTop(0)).toFloat()
                } else {
                    view.lineHeight.toFloat()
                }
            if (lineHeight > 0f) style["lineHeight"] = points(lineHeight)
        }
        // Letter spacing is in ems of the text size.
        letters.spacing(view.letterSpacing, size).takeIf { it != 0f }?.let { style["letterSpacing"] = it }
        letters.decoration(paint)?.let { style["textDecoration"] = it }
        val radius = view.shadowRadius
        val shadowColor = view.shadowColor
        if (radius > 0f && Color.alpha(shadowColor) != 0) {
            style["textShadow"] = letters.shadow(radius, view.shadowDx, view.shadowDy, shadowColor)
        }
        letters.variant(paint)?.let { style["fontVariant"] = it }
    }

    /** Pixels to points, rounded to one decimal place. */
    private fun points(pixels: Float): Float = toPoints(pixels, density)

    companion object {
        /** How far, in pixels, letters may reach past an edge and still count as inside it. */
        const val EDGE = 0.5f
    }
}
