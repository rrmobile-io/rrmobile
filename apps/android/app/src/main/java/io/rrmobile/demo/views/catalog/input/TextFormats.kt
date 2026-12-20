package io.rrmobile.demo.views.catalog.input

import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Rect
import android.text.Editable
import android.text.Selection
import android.text.SpanWatcher
import android.text.Spannable
import android.text.Spanned
import android.text.TextWatcher
import android.text.method.TransformationMethod
import android.text.style.ImageSpan
import android.text.style.ReplacementSpan
import android.view.View
import com.google.android.material.chip.ChipDrawable
import io.rrmobile.demo.R
import kotlin.math.roundToInt

/**
 * Rewrites what is typed into a phone number, after each key: "5550142" becomes "(555) 014-2".
 * The field stores the rewritten text. At most 10 digits are kept. (INP-03)
 *
 * The platform has a watcher for this, PhoneNumberFormattingTextWatcher, which is deprecated.
 */
class PhoneNumberWatcher : TextWatcher {

    private var rewriting = false

    override fun beforeTextChanged(text: CharSequence, start: Int, count: Int, after: Int) = Unit

    override fun onTextChanged(text: CharSequence, start: Int, before: Int, count: Int) = Unit

    override fun afterTextChanged(text: Editable) {
        if (rewriting) return
        val phone = format(text.filter(Char::isDigit).take(MAX_DIGITS))
        if (phone == text.toString()) return

        // The cursor stays after the digit it was after.
        val cursor = Selection.getSelectionEnd(text).coerceIn(0, text.length)
        val atEnd = cursor == text.length
        val digitsBefore = text.subSequence(0, cursor).count(Char::isDigit)

        rewriting = true
        text.replace(0, text.length, phone)
        rewriting = false
        Selection.setSelection(text, if (atEnd) text.length else positionAfter(text, digitsBefore))
    }

    private fun format(digits: CharSequence): String = buildString {
        digits.forEachIndexed { index, digit ->
            when (index) {
                0 -> append('(')
                3 -> append(") ")
                6 -> append('-')
            }
            append(digit)
        }
    }

    /** The position right after digit number [digits] of [text]. */
    private fun positionAfter(text: CharSequence, digits: Int): Int {
        if (digits == 0) return 0
        var seen = 0
        text.forEachIndexed { index, char ->
            if (char.isDigit() && ++seen == digits) return index + 1
        }
        return text.length
    }

    private companion object {
        const val MAX_DIGITS = 10
    }
}

/**
 * Shows a card number in groups of four digits, "4242 4242 4242 4242", while the field stores
 * the 16 digits and no spaces. (INP-08)
 *
 * A transformation of a field that can be edited has to keep the number of characters, or the
 * cursor would be in the wrong place. So this adds no spaces: it draws every fourth digit with
 * room after it.
 *
 * @param gap the room between two groups, in pixels
 */
class CardGroupingTransformation(private val gap: Int) : TransformationMethod {

    override fun getTransformation(source: CharSequence, view: View): CharSequence = GroupedDigits(source, gap)

    override fun onFocusChanged(
        view: View,
        sourceText: CharSequence,
        focused: Boolean,
        direction: Int,
        previouslyFocusedRect: Rect?,
    ) = Unit
}

/**
 * The text of a field as the field shows it: the same characters, with a [GroupGapSpan] on the
 * last digit of every group that has a digit after it. It reads [source] each time, so it
 * follows the field while it is edited.
 */
private class GroupedDigits(private val source: CharSequence, private val gap: Int) : Spanned {

    private val spans = mutableListOf<GroupGapSpan>()

    override val length: Int get() = source.length

    override fun get(index: Int): Char = source[index]

    override fun subSequence(startIndex: Int, endIndex: Int): CharSequence = source.subSequence(startIndex, endIndex)

    override fun toString(): String = source.toString()

    /** How many groups have a digit after them. */
    private val gapCount: Int get() = ((length - 1) / GROUP).coerceAtLeast(0)

    private fun gapSpan(group: Int): GroupGapSpan {
        while (spans.size <= group) spans += GroupGapSpan(group = spans.size, gap = gap)
        return spans[group]
    }

    /** The position of the digit that [span] is on, or -1 when the text is too short for it. */
    private fun startOf(span: GroupGapSpan): Int = if (span.group < gapCount) span.group * GROUP + GROUP - 1 else -1

    override fun <T : Any> getSpans(start: Int, end: Int, type: Class<T>?): Array<T> {
        val wanted = type ?: Any::class.java
        val found = mutableListOf<Any>()
        if (source is Spanned) found.addAll(source.getSpans(start, end, wanted))
        if (wanted.isAssignableFrom(GroupGapSpan::class.java)) {
            for (group in 0 until gapCount) {
                val spanStart = group * GROUP + GROUP - 1
                val spanEnd = spanStart + 1
                // A span that only touches an end of the range counts when the range is empty.
                val overlaps = if (start == end) start in spanStart..spanEnd else spanStart < end && spanEnd > start
                if (overlaps) found += gapSpan(group)
            }
        }
        @Suppress("UNCHECKED_CAST")
        val result = java.lang.reflect.Array.newInstance(wanted, found.size) as Array<T>
        found.forEachIndexed { index, span ->
            @Suppress("UNCHECKED_CAST")
            result[index] = span as T
        }
        return result
    }

    override fun getSpanStart(tag: Any?): Int = when {
        tag is GroupGapSpan -> startOf(tag)
        source is Spanned -> source.getSpanStart(tag)
        else -> -1
    }

    override fun getSpanEnd(tag: Any?): Int = when {
        tag is GroupGapSpan -> startOf(tag).let { if (it < 0) -1 else it + 1 }
        source is Spanned -> source.getSpanEnd(tag)
        else -> -1
    }

    override fun getSpanFlags(tag: Any?): Int = when {
        tag is GroupGapSpan -> Spanned.SPAN_EXCLUSIVE_EXCLUSIVE
        source is Spanned -> source.getSpanFlags(tag)
        else -> 0
    }

    override fun nextSpanTransition(start: Int, limit: Int, type: Class<*>?): Int {
        var next = if (source is Spanned) source.nextSpanTransition(start, limit, type) else limit
        if (type == null || type.isAssignableFrom(GroupGapSpan::class.java)) {
            for (group in 0 until gapCount) {
                val spanStart = group * GROUP + GROUP - 1
                if (spanStart in (start + 1) until next) next = spanStart
                if (spanStart + 1 in (start + 1) until next) next = spanStart + 1
            }
        }
        return next
    }

    private companion object {
        const val GROUP = 4
    }
}

/** Draws one digit with [gap] pixels of room after it: the end of group number [group]. */
private class GroupGapSpan(val group: Int, private val gap: Int) : ReplacementSpan() {

    override fun getSize(paint: Paint, text: CharSequence, start: Int, end: Int, metrics: Paint.FontMetricsInt?): Int {
        if (metrics != null) paint.getFontMetricsInt(metrics)
        return paint.measureText(text, start, end).roundToInt() + gap
    }

    override fun draw(
        canvas: Canvas,
        text: CharSequence,
        start: Int,
        end: Int,
        x: Float,
        top: Int,
        y: Int,
        bottom: Int,
        paint: Paint,
    ) {
        canvas.drawText(text, start, end, x, y.toFloat(), paint)
    }
}

/**
 * Draws every word of a field that ends with a comma as a chip: a ChipDrawable in an ImageSpan
 * over the word, its comma and the space after it. The text under the chip stays in the field.
 * One backspace after a chip deletes its whole word: a field deletes the text under such a span
 * in one piece. (INP-V04)
 */
class RecipientChipsWatcher(private val context: Context) : TextWatcher {

    /** The span of a chip, so the watcher can tell its own spans from others. */
    private class ChipSpan(chip: ChipDrawable) : ImageSpan(chip)

    private val chips = mutableMapOf<String, ChipDrawable>()

    override fun beforeTextChanged(text: CharSequence, start: Int, count: Int, after: Int) = Unit

    override fun onTextChanged(text: CharSequence, start: Int, before: Int, count: Int) = Unit

    override fun afterTextChanged(text: Editable) {
        text.getSpans(0, text.length, ChipSpan::class.java).forEach(text::removeSpan)
        var start = 0
        while (true) {
            val comma = text.indexOf(',', start)
            if (comma < 0) break
            while (start < comma && text[start].isWhitespace()) start++
            val word = text.substring(start, comma).trim()
            var end = comma + 1
            if (end < text.length && text[end] == ' ') end++
            if (word.isNotEmpty()) {
                text.setSpan(ChipSpan(chipFor(word)), start, end, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            }
            start = end
        }
    }

    private fun chipFor(word: String): ChipDrawable = chips.getOrPut(word) {
        ChipDrawable.createFromResource(context, R.xml.views_cat_inp_chip).apply {
            text = word
            setBounds(0, 0, intrinsicWidth, intrinsicHeight)
        }
    }
}

/**
 * Tells when the cursor or the selection of a field moves. A field has no listener for that, so
 * this is a span on its text, which hears about the two ends of the selection. (INP-11)
 *
 * A field makes a new text when its text is set, without this span: call [attach] again then.
 */
class SelectionWatcher(private val onChange: () -> Unit) : SpanWatcher {

    fun attach(text: Spannable) {
        if (text.getSpanStart(this) < 0) text.setSpan(this, 0, text.length, Spanned.SPAN_INCLUSIVE_INCLUSIVE)
    }

    override fun onSpanAdded(text: Spannable, what: Any, start: Int, end: Int) = changed(what)

    override fun onSpanRemoved(text: Spannable, what: Any, start: Int, end: Int) = changed(what)

    override fun onSpanChanged(text: Spannable, what: Any, oldStart: Int, oldEnd: Int, newStart: Int, newEnd: Int) =
        changed(what)

    private fun changed(what: Any) {
        if (what === Selection.SELECTION_START || what === Selection.SELECTION_END) onChange()
    }
}
