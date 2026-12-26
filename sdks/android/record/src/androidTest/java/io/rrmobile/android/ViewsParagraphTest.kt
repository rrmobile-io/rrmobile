package io.rrmobile.android

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Typeface
import android.os.Build
import android.text.Html
import android.text.Layout
import android.text.SpannableString
import android.text.Spanned
import android.text.style.AlignmentSpan
import android.text.style.BulletSpan
import android.text.style.ForegroundColorSpan
import android.text.style.LeadingMarginSpan
import android.text.style.LineHeightSpan
import android.text.style.QuoteSpan
import android.text.style.StyleSpan
import android.text.style.SuperscriptSpan
import android.util.TypedValue
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * A `TextView` whose paragraphs have styles of their own (feature spec 007, rule 17): a `view`
 * that holds a text for each paragraph where the `Layout` put it, and the bullets and quote
 * stripes Android draws beside them.
 */
@RunWith(AndroidJUnit4::class)
class ViewsParagraphTest : ViewsRecorderTest() {
    private val accent = Color.rgb(0xd0, 0x60, 0x10)
    private val paragraphs =
        "Full-grain leather\nStitched cupsole\nA quoted paragraph with a bar at its start.\n" +
            "An indented paragraph: its first line starts further in than the lines that follow it.\n" +
            "A centered paragraph.\nA paragraph with a taller line height, long enough to wrap to a second line."

    /** Puts [span] on the whole of paragraph number [index] of [text], counted from 0, as an app does. */
    private fun SpannableString.onParagraph(
        index: Int,
        span: Any,
    ): SpannableString {
        var start = 0
        repeat(index) { start = indexOf('\n', start) + 1 }
        val next = indexOf('\n', start)
        setSpan(span, start, if (next < 0) length else next + 1, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        return this
    }

    private fun bullet(): BulletSpan = if (Build.VERSION.SDK_INT >= 28) BulletSpan(px(12f), accent, px(3f)) else BulletSpan(px(12f), accent)

    private fun quote(): QuoteSpan = if (Build.VERSION.SDK_INT >= 28) QuoteSpan(accent, px(3f), px(12f)) else QuoteSpan(accent)

    private fun lineHeight(height: Int): LineHeightSpan =
        if (Build.VERSION.SDK_INT >= 29) {
            LineHeightSpan.Standard(height)
        } else {
            LineHeightSpan { _, _, _, _, _, metrics -> metrics.descent += height - (metrics.descent - metrics.ascent) }
        }

    private fun sp(value: Float): Int =
        Math.round(TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP, value, application.resources.displayMetrics))

    /** The text of TXT-04 in the app's catalog: two bullets, a quote, an indent, a centered paragraph and a tall one. */
    private fun allInOne(): SpannableString =
        SpannableString(paragraphs)
            .onParagraph(0, bullet())
            .onParagraph(1, bullet())
            .onParagraph(2, quote())
            .onParagraph(3, LeadingMarginSpan.Standard(px(28f), 0))
            .onParagraph(4, AlignmentSpan.Standard(Layout.Alignment.ALIGN_CENTER))
            .onParagraph(5, lineHeight(sp(34f)))
            .also { it.setSpan(StyleSpan(Typeface.BOLD), 5, 10, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE) }

    private fun block(
        context: Context,
        name: String,
        text: CharSequence,
        width: Float = 300f,
    ): TextView =
        text(context, name, text).also {
            it.setTextColor(Color.BLACK)
            it.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
            it.layoutParams = ViewGroup.LayoutParams(px(width), ViewGroup.LayoutParams.WRAP_CONTENT)
        }

    /** A box in the layout's pixels, in points. */
    private class Box(
        val x: Float,
        val y: Float,
        val width: Float,
        val height: Float,
    )

    /**
     * Where the lines of [view] are, read from its `Layout` the way the replay should show them:
     * a box for each run of lines of a paragraph that start and end at the same places.
     */
    private fun runs(view: TextView): List<Box> {
        val layout = view.layout
        val text = layout.text
        val boxes = ArrayList<Box>()
        var first = 0
        for (line in 0 until layout.lineCount) {
            val next = line + 1
            val ends =
                next == layout.lineCount ||
                    text[layout.getLineStart(next) - 1] == '\n' ||
                    layout.getParagraphLeft(next) != layout.getParagraphLeft(line) ||
                    layout.getParagraphRight(next) != layout.getParagraphRight(line)
            if (!ends) continue
            val left = layout.getParagraphLeft(first)
            val top = layout.getLineTop(first)
            boxes
                .add(
                    Box(
                        left / density,
                        top / density,
                        (layout.getParagraphRight(first) - left) / density,
                        (layout.getLineBottom(line) - top) / density,
                    ),
                )
            first = next
        }
        return boxes
    }

    private fun assertPlaced(
        expected: Box,
        wireframe: Map<*, *>,
    ) {
        val what = "${wireframe["text"] ?: wireframe["type"]}"
        assertEquals("x of $what", expected.x, wireframe.float("x"), 0.5f)
        assertEquals("y of $what", expected.y, wireframe.float("y"), 0.5f)
        assertEquals("width of $what", expected.width, wireframe.float("width"), 0.5f)
        assertEquals("height of $what", expected.height, wireframe.float("height"), 0.5f)
    }

    private fun hex(color: Int): String = String.format("#%06x", color and 0xffffff)

    @Test
    fun everyParagraphStyleInOneString() {
        var shown: TextView? = null
        showView { context -> column(context, block(context, "paragraphs", allInOne()).also { shown = it }) }
        val all = recorded("views-paragraphs")
        val view = shown!!
        val layout = view.layout

        // A view in the box of the letters, with the view's ID and identifier: it shows nothing else.
        val holder = all.tagged("paragraphs")
        assertEquals("view", holder["type"])
        assertEquals(view.left / density, holder.float("x"), 0.5f)
        assertEquals(layout.width / density, holder.float("width"), 0.5f)
        assertEquals(layout.height / density, holder.float("height"), 0.5f)
        val parts = children(holder)
        val texts = parts.filter { it["type"] == "text" }
        val marks = parts.filter { it["type"] == "view" }

        // A text for each paragraph, and two for the indented one: its first line starts further in.
        val lines = paragraphs.split('\n')
        val indented = lines[3]
        assertEquals(7, texts.size)
        assertEquals(lines.take(3), texts.take(3).map { it["text"] })
        assertEquals(indented, (texts[3]["text"] as String) + (texts[4]["text"] as String))
        assertEquals(lines.drop(4), texts.drop(5).map { it["text"] })
        val boxes = runs(view)
        assertEquals(boxes.size, texts.size)
        for ((index, text) in texts.withIndex()) assertPlaced(boxes[index], text)
        assertEquals(28f, texts[3].float("x"), 0.5f)
        assertEquals(0f, texts[4].float("x"), 0.5f)
        // The paragraphs that do not wrap say so.
        assertEquals(emptyList<Int>(), texts[0]["lineBreaks"])
        assertEquals(1, (texts[6]["lineBreaks"] as List<*>).size)

        // Each paragraph has its own side and line height, and keeps the style of the whole text.
        assertNull(texts[0].style()["textAlign"])
        assertEquals("center", texts[5].style()["textAlign"])
        assertEquals(34f * application.resources.configuration.fontScale, texts[6].style().float("lineHeight"), 0.6f)
        // 14 points is the format's default, which is left out.
        for (text in texts) {
            assertEquals(
                14f * application.resources.configuration.fontScale,
                (text.style()["fontSize"] as? Number)?.toFloat() ?: 14f,
                0.2f,
            )
        }
        // A character span stays in the paragraph it falls in, counted from the paragraph's start.
        assertEquals(listOf(mapOf("start" to 5, "end" to 10, "style" to mapOf("fontWeight" to 700))), texts[0]["spans"])
        assertNull(texts[1]["spans"])

        // Two bullets and one stripe, in the accent color, before the text they stand beside.
        assertEquals(listOf("view", "text", "view", "text", "view", "text"), parts.take(6).map { it["type"] })
        assertEquals(3, marks.size)
        for (mark in marks) assertEquals(hex(accent), mark.style()["backgroundColor"])
        for ((index, bullet) in marks.take(2).withIndex()) {
            val line = layout.getLineForOffset(paragraphs.indexOf(lines[index]))
            val radius = if (Build.VERSION.SDK_INT >= 28) px(3f).toFloat() else 3.6f
            val y = (layout.getLineTop(line) + layout.getLineBottom(line)) / 2f
            assertPlaced(Box(0f, (y - radius) / density, 2 * radius / density, 2 * radius / density), bullet)
            assertEquals(radius / density, bullet.style().float("borderRadius"), 0.1f)
        }
        val quoted = layout.getLineForOffset(paragraphs.indexOf(lines[2]))
        val quotedEnd = layout.getLineForOffset(paragraphs.indexOf(lines[3]) - 1)
        val stripe = if (Build.VERSION.SDK_INT >= 28) px(3f) else 2
        assertPlaced(
            Box(
                0f,
                layout.getLineTop(quoted) / density,
                stripe / density,
                (layout.getLineBottom(quotedEnd) - layout.getLineTop(quoted)) / density,
            ),
            marks[2],
        )
        assertNull(marks[2].style()["borderRadius"])
        // Every part has an ID of its own.
        assertEquals(all.size, all.map { it["id"] }.toSet().size)
    }

    /** A margin span that draws a box of its own: its room is recorded, its drawing is not. */
    private class Boxed(
        private val margin: Int,
    ) : LeadingMarginSpan {
        override fun getLeadingMargin(first: Boolean): Int = margin

        override fun drawLeadingMargin(
            canvas: Canvas,
            paint: Paint,
            x: Int,
            dir: Int,
            top: Int,
            baseline: Int,
            bottom: Int,
            text: CharSequence,
            start: Int,
            end: Int,
            first: Boolean,
            layout: Layout?,
        ) {
            canvas.drawRect(x.toFloat(), top.toFloat(), (x + dir * margin / 2).toFloat(), bottom.toFloat(), paint)
        }
    }

    /** The first [lines] lines of a paragraph start [first] pixels in, the others at the start. */
    private class FirstLines(
        private val first: Int,
        private val lines: Int,
    ) : LeadingMarginSpan.LeadingMarginSpan2 {
        override fun getLeadingMargin(first: Boolean): Int = if (first) this.first else 0

        override fun drawLeadingMargin(
            canvas: Canvas,
            paint: Paint,
            x: Int,
            dir: Int,
            top: Int,
            baseline: Int,
            bottom: Int,
            text: CharSequence,
            start: Int,
            end: Int,
            first: Boolean,
            layout: Layout?,
        ) {}

        override fun getLeadingMarginLineCount(): Int = lines
    }

    @Test
    fun eachParagraphStyleAlone() {
        val long = "A paragraph long enough to wrap onto three lines or more in a narrow text view like this one."
        val views = HashMap<String, TextView>()
        val defaultBullets = BulletSpan()
        val plainQuote = QuoteSpan()
        showView { context ->
            fun add(
                name: String,
                text: CharSequence,
                width: Float = 200f,
            ) = block(context, name, text, width).also { views[name] = it }
            column(
                context,
                add("bullets", SpannableString("First\nSecond").onParagraph(0, defaultBullets).onParagraph(1, BulletSpan())),
                add("quote", SpannableString("Quoted words").onParagraph(0, plainQuote)),
                add("margin", SpannableString(long).onParagraph(0, LeadingMarginSpan.Standard(px(32f), px(12f)))),
                add("first_lines", SpannableString(long).onParagraph(0, FirstLines(px(40f), 2))),
                add(
                    "opposite",
                    SpannableString("To the other side").onParagraph(0, AlignmentSpan.Standard(Layout.Alignment.ALIGN_OPPOSITE)),
                ),
                add("tall", SpannableString(long).onParagraph(0, lineHeight(sp(30f)))),
                add("own_drawing", SpannableString("Drawn beside\nPlain").onParagraph(0, Boxed(px(20f)))),
                add("background", SpannableString("One\nTwo").onParagraph(0, BulletSpan(px(8f), Color.RED))).also {
                    it.setBackgroundColor(Color.YELLOW)
                },
            )
        }
        val all = recorded("views-paragraph-each")

        // A bullet made with no color is in the color of the text, as large as the span says.
        val bullets = children(all.tagged("bullets"))
        assertEquals(listOf("view", "text", "view", "text"), bullets.map { it["type"] })
        assertEquals(listOf("First", "Second"), bullets.filter { it["type"] == "text" }.map { it["text"] })
        val radius = if (Build.VERSION.SDK_INT >= 28) defaultBullets.bulletRadius.toFloat() else 3.6f
        for (bullet in bullets.filter { it["type"] == "view" }) {
            assertEquals("#000000", bullet.style()["backgroundColor"])
            assertEquals(2 * radius / density, bullet.float("width"), 0.15f)
        }
        val gap = if (Build.VERSION.SDK_INT >= 28) defaultBullets.gapWidth else BulletSpan.STANDARD_GAP_WIDTH
        assertEquals((2 * radius + gap) / density, bullets[1].float("x"), 0.5f)

        // A quote made with no color has Android's own.
        val quote = children(all.tagged("quote"))
        assertEquals("#0000ff", quote[0].style()["backgroundColor"])
        assertEquals((if (Build.VERSION.SDK_INT >= 28) plainQuote.stripeWidth else 2) / density, quote[0].float("width"), 0.1f)
        assertEquals("Quoted words", quote[1]["text"])

        // A first line with a margin of its own is a text of its own.
        for (name in listOf("margin", "first_lines")) {
            val parts = children(all.tagged(name))
            assertTrue(parts.all { it["type"] == "text" })
            assertEquals(long, parts.joinToString("") { it["text"] as String })
            val boxes = runs(views.getValue(name))
            assertEquals(2, parts.size)
            for ((index, part) in parts.withIndex()) assertPlaced(boxes[index], part)
        }
        assertEquals(32f, children(all.tagged("margin"))[0].float("x"), 0.5f)
        assertEquals(12f, children(all.tagged("margin"))[1].float("x"), 0.5f)
        // A span that keeps two lines in: both are one text, with a line break.
        val firstLines = children(all.tagged("first_lines"))
        assertEquals(40f, firstLines[0].float("x"), 0.5f)
        assertEquals(1, (firstLines[0]["lineBreaks"] as List<*>).size)

        // One paragraph that fills the box and has nothing beside it stays one text.
        val opposite = all.tagged("opposite")
        assertEquals("text", opposite["type"])
        assertEquals("right", opposite.style()["textAlign"])
        val tall = all.tagged("tall")
        assertEquals("text", tall["type"])
        assertEquals(30f * application.resources.configuration.fontScale, tall.style().float("lineHeight"), 0.6f)
        assertEquals(views.getValue("tall").layout.height / density, tall.float("height"), 0.5f)

        // A margin span of the app's own takes its room; what it draws is not recorded.
        val drawn = children(all.tagged("own_drawing"))
        assertEquals(listOf("text", "text"), drawn.map { it["type"] })
        assertEquals(20f, drawn[0].float("x"), 0.5f)
        assertEquals(0f, drawn[1].float("x"), 0.5f)

        // A text view with a background holds its paragraphs in the box of its letters.
        val background = all.tagged("background")
        assertEquals("#ffff00", background.style()["backgroundColor"])
        val letters = children(background).single()
        assertEquals("view", letters["type"])
        assertNull(letters["identifier"])
        assertEquals(listOf("view", "text", "text"), children(letters).map { it["type"] })
        assertEquals("#ff0000", children(letters)[0].style()["backgroundColor"])
    }

    @Test
    fun eachParagraphInTheDirectionOfItsScript() {
        val mixed = "Free returns within 30 days.\n\nמשלוח חינם בהזמנות מעל 80.\n\nNew drops every Friday."
        showView { context ->
            column(
                context,
                block(context, "scripts", mixed).also {
                    it.textAlignment = View.TEXT_ALIGNMENT_GRAVITY
                    it.textDirection = View.TEXT_DIRECTION_FIRST_STRONG
                },
                block(context, "one_side", "First paragraph.\n\nSecond paragraph."),
            )
        }
        val all = recorded("views-paragraph-scripts")
        // Each paragraph is a text on the side its script starts at.
        val holder = all.tagged("scripts")
        assertEquals("view", holder["type"])
        val texts = children(holder)
        assertEquals(
            listOf("Free returns within 30 days.", "משלוח חינם בהזמנות מעל 80.", "New drops every Friday."),
            texts.map { it["text"] },
        )
        assertEquals(listOf(null, "right", null), texts.map { it.style()["textAlign"] })
        // Paragraphs that all sit on one side stay one text.
        assertEquals("text", all.tagged("one_side")["type"])
        assertEquals("First paragraph.\n\nSecond paragraph.", all.tagged("one_side")["text"])
    }

    @Test
    fun rightToLeft() {
        var shown: TextView? = null
        val hebrew = "פסקה ראשונה\nפסקה שנייה במירכאות"
        showView { context ->
            column(
                context,
                block(context, "rtl", SpannableString(hebrew).onParagraph(0, bullet()).onParagraph(1, quote())).also {
                    it.layoutDirection = View.LAYOUT_DIRECTION_RTL
                    shown = it
                },
            )
        }
        val all = recorded("views-paragraph-rtl")
        val layout = shown!!.layout
        val width = layout.width / density
        val parts = children(all.tagged("rtl"))
        assertEquals(listOf("view", "text", "view", "text"), parts.map { it["type"] })
        // The bullet and the stripe are at the right, where the paragraphs start.
        val bullet = parts[0]
        assertEquals(width, bullet.float("x") + bullet.float("width"), 0.5f)
        val stripe = parts[2]
        assertEquals(width, stripe.float("x") + stripe.float("width"), 0.5f)
        // The text keeps to the left of them, and sits on the right side of its box.
        val boxes = runs(shown!!)
        assertPlaced(boxes[0], parts[1])
        assertPlaced(boxes[1], parts[3])
        assertTrue(parts[1].float("x") + parts[1].float("width") < width - 3f)
        assertEquals(0f, parts[1].float("x"), 0.5f)
        assertEquals("right", parts[1].style()["textAlign"])
        assertEquals("right", parts[3].style()["textAlign"])
    }

    @Test
    fun aMaskedTextMasksEveryParagraph() {
        showView { context ->
            column(
                context,
                block(context, "marked", allInOne()).also { it.rrMask() },
                // A pattern that matches one paragraph masks them all: they are one text.
                block(context, "matched", SpannableString("Plain words\nCall 555-0100 now\nMore words").onParagraph(0, bullet())),
                block(context, "open", SpannableString("Plain words\nMore words").onParagraph(0, bullet())),
            )
        }
        val all = recorded("views-paragraph-masked", RecordOptions { maskTextPatterns = listOf(Regex("\\d{3}-\\d{4}")) })
        for (name in listOf("marked", "matched")) {
            val holder = all.tagged(name)
            assertEquals(name, holder["identifier"])
            val texts = children(holder).filter { it["type"] == "text" }
            assertTrue(texts.size >= 3)
            for (text in texts) {
                assertEquals(true, text["masked"])
                assertTrue(text["text"] as String, (text["text"] as String).all { it == '*' || it.isWhitespace() })
            }
            // The bullets are shapes, which masking leaves as they are.
            assertTrue(children(holder).any { it["type"] == "view" })
        }
        val open = children(all.tagged("open")).filter { it["type"] == "text" }
        assertEquals(listOf("Plain words", "More words"), open.map { it["text"] })
        assertTrue(open.none { it["masked"] == true })
        assertTrue(events[1].toJson().let { !it.contains("555-0100") && !it.contains("Full-grain") })
    }

    @Test
    fun aChangedParagraphIsOneChange() {
        var shown: TextView? = null
        val before = "First item\nSecond item\nThird item"
        val screen =
            showView { context ->
                column(
                    context,
                    block(
                        context,
                        "list",
                        SpannableString(before).onParagraph(0, bullet()).onParagraph(1, bullet()).onParagraph(2, bullet()),
                    ).also { shown = it },
                )
            }
        val all = recorded("views-paragraph-change")
        val parts = children(all.tagged("list"))
        val ids = parts.map { it["id"] }
        val second = parts.filter { it["type"] == "text" }[1]

        val mark = events.size
        val after = "First item\nSecond thing\nThird item"
        onUi(screen) { shown!!.text = SpannableString(after).onParagraph(0, bullet()).onParagraph(1, bullet()).onParagraph(2, bullet()) }
        settle()
        val changes = since(mark).incremental(0)
        assertEquals(emptyList<Any>(), changes.flatMap { it.list("adds") + it.list("removes") })
        assertEquals(listOf(mapOf("id" to second["id"], "value" to "Second thing")), changes.flatMap { it.list("texts") })
        assertEquals(ids, children(again("views-paragraph-changed").tagged("list")).map { it["id"] })
        assertReplayMatches("views-paragraph-change")
    }

    @Test
    fun aTextWithNoParagraphStyleIsOneText() {
        val source = "Plain bold red\nx2 on a second line"
        showView { context ->
            val spanned = SpannableString(source)
            spanned.setSpan(StyleSpan(Typeface.BOLD), 6, 10, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            spanned.setSpan(ForegroundColorSpan(Color.RED), 11, 14, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            spanned.setSpan(SuperscriptSpan(), 16, 17, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            column(context, block(context, "plain", spanned))
        }
        val all = recorded("views-paragraph-none")
        val text = all.tagged("plain")
        // Only what a text has always had: one text, its whole text, its lines and its spans.
        assertEquals("text", text["type"])
        assertEquals(setOf("id", "type", "x", "y", "width", "height", "identifier", "style", "text", "lineBreaks", "spans"), text.keys)
        assertEquals(source, text["text"])
        assertEquals(listOf(15), text["lineBreaks"])
        assertTrue(text.style().keys.toString(), setOf("lineHeight", "fontSize").containsAll(text.style().keys))
    }

    @Test
    fun bulletsAndQuotesFromHtml() {
        showView { context ->
            val html =
                Html
                    .fromHtml(
                        "Before<blockquote>A quoted paragraph.</blockquote><ul><li>First item</li><li>Second item</li></ul>",
                        Html.FROM_HTML_MODE_COMPACT,
                    )
            column(context, block(context, "html", html))
        }
        val all = recorded("views-paragraph-html")
        val parts = children(all.tagged("html"))
        val texts = parts.filter { it["type"] == "text" }.map { it["text"] }
        assertEquals(listOf("Before", "A quoted paragraph.", "First item", "Second item"), texts.filter { it != "" })
        val marks = parts.filter { it["type"] == "view" }
        // The quote's stripe in Android's own color, and a bullet for each item in the color of the text.
        assertEquals(listOf("#0000ff", "#000000", "#000000"), marks.map { it.style()["backgroundColor"] })
        assertNull(marks[0].style()["borderRadius"])
        assertTrue(marks.drop(1).all { it.style()["borderRadius"] != null })
    }
}
