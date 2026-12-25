package io.rrmobile.android

import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.text.SpannableString
import android.text.Spanned
import android.text.TextUtils
import android.text.style.BackgroundColorSpan
import android.text.style.ClickableSpan
import android.text.style.DynamicDrawableSpan
import android.text.style.ForegroundColorSpan
import android.text.style.ImageSpan
import android.text.style.RelativeSizeSpan
import android.text.style.ReplacementSpan
import android.text.style.StrikethroughSpan
import android.text.style.StyleSpan
import android.text.style.TypefaceSpan
import android.text.style.UnderlineSpan
import android.util.Base64
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.google.android.material.chip.Chip
import io.rrmobile.android.test.R
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import java.io.File

/** A `TextView` as a text (feature spec 007, rules 15 to 20). */
@RunWith(AndroidJUnit4::class)
class ViewsTextTest : ViewsRecorderTest() {
    private val long = "The quick brown fox jumps over the lazy dog and keeps on running through the field"

    @Test
    fun theTextAsShown() {
        showView { context ->
            fun narrow(
                name: String,
                value: String,
            ) = text(context, name, value).also { it.layoutParams = ViewGroup.LayoutParams(px(120f), ViewGroup.LayoutParams.WRAP_CONTENT) }
            column(
                context,
                text(context, "padded", "Inside padding").also {
                    it.setBackgroundColor(Color.LTGRAY)
                    it.setPadding(px(10f), px(5f), px(20f), px(15f))
                },
                // A transformation, such as all caps, is part of what is shown.
                text(context, "caps", "shout").also { it.isAllCaps = true },
                // Cut as the device cut it, with the ellipsis among the letters.
                narrow("cut", long).also {
                    it.maxLines = 1
                    it.ellipsize = TextUtils.TruncateAt.END
                },
                narrow("cut_start", long).also {
                    it.setSingleLine()
                    it.ellipsize = TextUtils.TruncateAt.START
                },
                narrow("two_lines", long).also {
                    it.maxLines = 2
                    it.ellipsize = TextUtils.TruncateAt.END
                },
                // A text that may have two lines and has no ellipsis ends where its second line does.
                narrow("limited", long).also { it.maxLines = 2 },
                narrow("wrapped", "One two three four five six seven eight nine ten"),
                narrow("broken", "First\nSecond"),
            )
        }
        val all = recorded("views-text")
        // The box the letters were laid out in, inside the view's padding.
        val padded = all.tagged("padded")
        assertEquals("view", padded["type"])
        val letters = children(padded).single()
        assertEquals("text", letters["type"])
        assertEquals("Inside padding", letters["text"])
        assertEquals(10f, letters.float("x"), 0.3f)
        assertEquals(5f, letters.float("y"), 0.3f)
        assertEquals(padded.float("width") - 30f, letters.float("width"), 0.3f)
        assertEquals(padded.float("height") - 20f, letters.float("height"), 0.3f)
        assertEquals(emptyList<Int>(), letters["lineBreaks"])

        assertEquals("SHOUT", all.tagged("caps")["text"])

        val cut = all.tagged("cut")["text"] as String
        assertTrue(cut, cut.endsWith("…") && cut.length < long.length && long.startsWith(cut.dropLast(1)))
        assertEquals(emptyList<Int>(), all.tagged("cut")["lineBreaks"])
        val start = all.tagged("cut_start")["text"] as String
        assertTrue(start, start.startsWith("…") && start.length < long.length && long.endsWith(start.drop(1)))
        // The letters an ellipsis stands for are not in the text, in any form.
        assertFalse(events[1].toJson().contains("﻿"))

        val two = all.tagged("two_lines")
        val twoText = two["text"] as String
        assertTrue(twoText, twoText.endsWith("…") && twoText.length < long.length)
        val breaks = two["lineBreaks"] as List<*>
        assertEquals(1, breaks.size)
        assertTrue((breaks[0] as Int) in 1 until twoText.length)

        val limited = all.tagged("limited")
        val limitedText = limited["text"] as String
        assertTrue(limitedText, limitedText.length < long.length && long.startsWith(limitedText))
        assertEquals(1, (limited["lineBreaks"] as List<*>).size)

        // Where the device began each line.
        val wrapped = all.tagged("wrapped")
        val wrappedText = wrapped["text"] as String
        val wrappedBreaks = (wrapped["lineBreaks"] as List<*>).map { it as Int }
        assertTrue(wrappedBreaks.toString(), wrappedBreaks.isNotEmpty() && wrappedBreaks == wrappedBreaks.sorted())
        for (offset in wrappedBreaks) assertEquals(' ', wrappedText[offset - 1])
        assertEquals(listOf(6), all.tagged("broken")["lineBreaks"])
    }

    @Test
    fun onlyLettersThatReachOutOfTheirRoomAreCutOff() {
        showView { context ->
            fun sized(
                view: TextView,
                width: Float,
            ) = view.also { it.layoutParams = ViewGroup.LayoutParams(px(width), ViewGroup.LayoutParams.WRAP_CONTENT) }
            column(
                context,
                // A text on one line is laid out in a box far wider than the view, and its letters fit.
                Chip(context).named("chip").also { it.text = "Fits" },
                text(context, "one_line", "Fits on one line").also { it.setSingleLine() },
                sized(text(context, "centered", "Fits"), 200f).also {
                    it.setSingleLine()
                    it.gravity = Gravity.CENTER
                },
                // Letters that run on past the view's padding are cut off there.
                sized(text(context, "runs_on", long), 120f).also {
                    it.setSingleLine()
                    it.ellipsize = null
                },
            )
        }
        val all = recorded("views-text-clip")

        fun letters(name: String) = flatten(all.tagged(name)).first { it["type"] == "text" }
        for (name in listOf("chip", "one_line", "centered")) assertNull(name, letters(name).style()["clip"])
        assertEquals("center", letters("centered").style()["textAlign"])
        assertEquals(true, letters("runs_on").style()["clip"])
        assertEquals(120f, letters("runs_on").float("width"), 0.5f)
    }

    @Test
    fun theStyleOfAText() {
        showView { context ->
            column(
                context,
                text(context, "styled", "Styled").also {
                    it.setTextColor(Color.rgb(0x12, 0x34, 0x56))
                    it.setTextSize(TypedValue.COMPLEX_UNIT_PX, 18f * density)
                    it.typeface = Typeface.create(Typeface.MONOSPACE, Typeface.BOLD_ITALIC)
                    it.gravity = Gravity.CENTER_HORIZONTAL
                    it.letterSpacing = 0.1f
                    it.paintFlags = it.paintFlags or Paint.UNDERLINE_TEXT_FLAG or Paint.STRIKE_THRU_TEXT_FLAG
                    it.setShadowLayer(4f, px(2f).toFloat(), px(1f).toFloat(), Color.RED)
                    it.layoutParams = ViewGroup.LayoutParams(px(200f), ViewGroup.LayoutParams.WRAP_CONTENT)
                },
                text(context, "plain", "Plain").also {
                    it.setTextColor(Color.BLACK)
                    it.setTextSize(TypedValue.COMPLEX_UNIT_PX, 14f * density)
                    it.typeface = Typeface.DEFAULT
                },
                text(context, "serif", "Serif").also { it.typeface = Typeface.SERIF },
                text(context, "cursive", "Cursive").also { it.typeface = Typeface.create("cursive", Typeface.NORMAL) },
                // A font that is none of the four families has no family.
                text(context, "other", "Other").also { it.typeface = Typeface.create("sans-serif-condensed", Typeface.NORMAL) },
                text(context, "end", "End").also {
                    it.gravity = Gravity.END
                    it.layoutParams = ViewGroup.LayoutParams(px(200f), ViewGroup.LayoutParams.WRAP_CONTENT)
                },
                text(context, "tall", "Tall\nlines").also {
                    it.setTextSize(TypedValue.COMPLEX_UNIT_PX, 10f * density)
                    it.setLineSpacing(px(6f).toFloat(), 1f)
                },
            )
        }
        val all = recorded("views-text-style")
        val styled = all.tagged("styled").style()
        assertEquals("#123456", styled["color"])
        assertEquals(18f, styled.float("fontSize"), 0.2f)
        assertEquals(700, styled["fontWeight"])
        assertEquals("italic", styled["fontStyle"])
        assertEquals("monospace", styled["fontFamily"])
        assertEquals("center", styled["textAlign"])
        assertEquals(1.8f, styled.float("letterSpacing"), 0.05f)
        assertEquals("underline line-through", styled["textDecoration"])
        val shadow = styled["textShadow"] as Map<*, *>
        assertEquals("#ff0000", shadow["color"])
        assertEquals(2f, (shadow["offsetX"] as Number).toFloat(), 0.3f)
        assertEquals(1f, (shadow["offsetY"] as Number).toFloat(), 0.3f)
        assertTrue((shadow["blur"] as Number).toFloat() > 0f)

        // The format's defaults are left out.
        val plain = all.tagged("plain").style()
        assertEquals(setOf("lineHeight"), plain.keys)
        assertEquals("serif", all.tagged("serif").style()["fontFamily"])
        assertEquals("cursive", all.tagged("cursive").style()["fontFamily"])
        assertNull(all.tagged("other").style()["fontFamily"])
        assertEquals("right", all.tagged("end").style()["textAlign"])
        // Several lines are as far apart as the view lays them out: the height of a line of
        // letters 10 dp high, and the 6 dp the view adds between lines.
        assertEquals(17.7f, all.tagged("tall").style().float("lineHeight"), 1f)
    }

    @Test
    fun spans() {
        //            0         1         2         3         4
        //            0123456789012345678901234567890123456789012345
        val source = "Plain bold red link mark under strike big mono"
        showView { context ->
            val spanned = SpannableString(source)

            fun span(
                what: Any,
                word: String,
            ) {
                val at = source.indexOf(word)
                spanned.setSpan(what, at, at + word.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            }
            span(StyleSpan(Typeface.BOLD), "bold")
            span(ForegroundColorSpan(Color.RED), "red")
            span(
                object : ClickableSpan() {
                    override fun onClick(widget: View) {}
                },
                "link",
            )
            span(BackgroundColorSpan(Color.YELLOW), "mark")
            span(UnderlineSpan(), "under")
            span(StrikethroughSpan(), "strike")
            span(RelativeSizeSpan(2f), "big")
            span(TypefaceSpan("monospace"), "mono")
            // Two styles on the same letters are one span.
            spanned.setSpan(StyleSpan(Typeface.ITALIC), source.indexOf("red"), source.indexOf("red") + 3, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            column(
                context,
                text(context, "spanned", spanned).also {
                    it.setTextColor(Color.BLACK)
                    it.setLinkTextColor(Color.BLUE)
                    it.setTextSize(TypedValue.COMPLEX_UNIT_PX, 10f * density)
                },
            )
        }
        val all = recorded("views-spans")
        val text = all.tagged("spanned")
        assertEquals(source, text["text"])
        val spans = (text["spans"] as List<*>).map { it as Map<*, *> }

        fun of(word: String): Map<*, *> =
            spans.single { it["start"] == source.indexOf(word) && it["end"] == source.indexOf(word) + word.length }
        assertEquals(8, spans.size)
        assertEquals(mapOf("fontWeight" to 700), of("bold")["style"])
        assertEquals(mapOf("color" to "#ff0000", "fontStyle" to "italic"), of("red")["style"])
        // A link is underlined in the link color, and says that it is a link.
        assertEquals(true, of("link")["link"])
        assertEquals(mapOf("color" to "#0000ff", "textDecoration" to "underline"), of("link")["style"])
        assertEquals(mapOf("backgroundColor" to "#ffff00"), of("mark")["style"])
        assertEquals(mapOf("textDecoration" to "underline"), of("under")["style"])
        assertEquals(mapOf("textDecoration" to "line-through"), of("strike")["style"])
        assertEquals(20f, ((of("big")["style"] as Map<*, *>)["fontSize"] as Number).toFloat(), 0.2f)
        assertEquals(mapOf("fontFamily" to "monospace"), of("mono")["style"])
        assertNull(of("bold")["link"])
    }

    /** A span that draws a box in place of its letters, [width] pixels wide. */
    private class Gap(
        private val width: Int,
    ) : ReplacementSpan() {
        override fun getSize(
            paint: Paint,
            text: CharSequence?,
            start: Int,
            end: Int,
            fm: Paint.FontMetricsInt?,
        ): Int = width

        override fun draw(
            canvas: Canvas,
            text: CharSequence?,
            start: Int,
            end: Int,
            x: Float,
            top: Int,
            y: Int,
            bottom: Int,
            paint: Paint,
        ) {}
    }

    @Test
    fun spansThatDrawInPlaceOfLetters() {
        //            0         1         2
        //            0123456789012345678901234567
        val source = "Rate * now, [gap] and # bold"
        showView { context ->
            val spanned = SpannableString(source)
            val dot =
                GradientDrawable().also {
                    it.setColor(Color.GREEN)
                    it.setBounds(0, 0, px(12f), px(10f))
                }
            val picture = context.getDrawable(R.drawable.test_tinted)!!.also { it.setBounds(0, 0, px(14f), px(14f)) }
            spanned.setSpan(ImageSpan(dot, DynamicDrawableSpan.ALIGN_BOTTOM), 5, 6, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            spanned.setSpan(Gap(px(30f)), 12, 17, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            spanned.setSpan(ImageSpan(picture, DynamicDrawableSpan.ALIGN_BASELINE), 22, 23, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            spanned.setSpan(StyleSpan(Typeface.BOLD), 24, 28, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            column(context, text(context, "inline", spanned), text(context, "inline_masked", SpannableString(spanned)).also { it.rrMask() })
        }
        val all = recorded("views-inline")
        val text = all.tagged("inline")
        // The letters a span draws in place of are one object character, and every offset moves with them.
        assertEquals("Rate \uFFFC now, \uFFFC and \uFFFC bold", text["text"])
        assertEquals(listOf(mapOf("start" to 20, "end" to 24, "style" to mapOf("fontWeight" to 700))), text["spans"])
        val inline = (text["inline"] as List<*>).map { it as Map<*, *> }
        assertEquals(listOf(5, 12, 18), inline.map { it["offset"] })
        // An ImageSpan holds an image of its drawable: a plain shape is style, a picture an empty image.
        assertEquals(12f, (inline[0]["width"] as Number).toFloat(), 0.3f)
        assertEquals(10f, (inline[0]["height"] as Number).toFloat(), 0.3f)
        assertEquals("bottom", inline[0]["verticalAlign"])
        val shape = (inline[0]["children"] as List<*>).single() as Map<*, *>
        assertEquals("view", shape["type"])
        assertEquals("#00ff00", shape.style()["backgroundColor"])
        assertEquals(12f, shape.float("width"), 0.3f)
        // Any other span is a box of the size it takes.
        assertEquals(30f, (inline[1]["width"] as Number).toFloat(), 0.3f)
        assertNull(inline[1]["children"])
        assertNull(inline[1]["verticalAlign"])
        val picture = (inline[2]["children"] as List<*>).single() as Map<*, *>
        assertEquals("image", picture["type"])
        assertNull(picture["vector"])
        assertEquals(14f, (inline[2]["height"] as Number).toFloat(), 0.3f)
        // A masked text keeps its boxes: the object characters stay in place.
        val masked = all.tagged("inline_masked")
        assertEquals("**** \uFFFC ****  \uFFFC *** \uFFFC ****".replace("  ", " "), masked["text"])
        val maskedInline = (masked["inline"] as List<*>).map { it as Map<*, *> }
        assertEquals(3, maskedInline.size)
        // Two texts may hold the same span: what each shows in its boxes has an ID of its own.
        val inBoxes = (inline + maskedInline).flatMap { (it["children"] as? List<*>).orEmpty() }.map { (it as Map<*, *>)["id"] }
        assertEquals(4, inBoxes.size)
        assertEquals(4, (inBoxes + all.map { it["id"] }).toSet().size - all.size)
    }

    /** A span that draws a rounded tag in place of its letters, and the letters on it. */
    private class Tag(
        private val color: Int,
    ) : ReplacementSpan() {
        override fun getSize(
            paint: Paint,
            text: CharSequence?,
            start: Int,
            end: Int,
            fm: Paint.FontMetricsInt?,
        ): Int = Math.round(paint.measureText(text, start, end)) + 20

        override fun draw(
            canvas: Canvas,
            text: CharSequence?,
            start: Int,
            end: Int,
            x: Float,
            top: Int,
            y: Int,
            bottom: Int,
            paint: Paint,
        ) {
            val width = paint.measureText(text, start, end) + 20
            val fill = Paint(paint).also { it.color = color }
            canvas.drawRoundRect(x, top.toFloat(), x + width, bottom.toFloat(), 8f, 8f, fill)
            canvas.drawText(text!!, start, end, x + 10, y.toFloat(), paint)
        }
    }

    @Test
    fun whatASpanDrawsInPlaceOfLetters() {
        showView { context ->
            val spanned = SpannableString("Sneakers NEW in stock")
            spanned.setSpan(Tag(Color.RED), 9, 12, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            column(context, text(context, "tagged", spanned))
        }
        val all = recorded("views-inline-drawn")
        val box = (all.tagged("tagged")["inline"] as List<*>).single() as Map<*, *>
        // The span's box holds what it draws, as a drawing in the box; the letters it draws are left out.
        val drawing = (box["children"] as List<*>).single() as Map<*, *>
        assertEquals("image", drawing["type"])
        assertEquals(0f, drawing.float("x"), 0.01f)
        assertEquals((box["width"] as Number).toFloat(), drawing.float("width"), 0.01f)
        val paths = ((drawing["vector"] as Map<*, *>)["children"] as List<*>).map { it as Map<*, *> }
        assertEquals(listOf("#ff0000"), paths.map { it["fill"] })
        assertReplayMatches("views-inline-drawn")
    }

    @Test
    fun drawablesBesideTheTextAndTheHint() {
        showView { context ->
            val dot =
                GradientDrawable().also {
                    it.setColor(Color.GREEN)
                    it.setBounds(0, 0, px(16f), px(16f))
                }
            val picture = context.getDrawable(R.drawable.test_tinted)!!.also { it.setBounds(0, 0, px(12f), px(12f)) }
            column(
                context,
                text(context, "with_icons", "Between").also {
                    it.setCompoundDrawables(dot, null, picture, null)
                    it.compoundDrawablePadding = px(4f)
                    it.setPadding(px(6f), 0, px(6f), 0)
                    it.layoutParams = ViewGroup.LayoutParams(px(160f), px(40f))
                    it.gravity = Gravity.CENTER_VERTICAL
                },
                // A hint shows because the text is empty: a text with the hint's color.
                TextView(context).named("hinted").also {
                    it.hint = "Nothing yet"
                    it.setHintTextColor(Color.rgb(0x77, 0x88, 0x99))
                },
                // A hint that does not show is not recorded.
                text(context, "filled", "Filled").also { it.hint = "Not shown" },
            )
        }
        val all = recorded("views-compound")
        val view = all.tagged("with_icons")
        assertEquals("view", view["type"])
        val parts = children(view)
        assertEquals(listOf("view", "image", "text"), parts.map { it["type"] })
        // A plain shape is style, where the view draws it: at the left, in the middle of the height.
        assertEquals("#00ff00", parts[0].style()["backgroundColor"])
        assertEquals(listOf(6f, 12f, 16f, 16f), listOf("x", "y", "width", "height").map { Math.round(parts[0].float(it)).toFloat() })
        // A small vector drawable in one color is an image with its pixels, of its size, at the right
        // (feature spec 005, rule 16).
        assertNull(parts[1]["vector"])
        assertTrue((parts[1]["src"] as String).startsWith("data:image/png;base64,"))
        assertEquals(listOf(142f, 14f, 12f, 12f), listOf("x", "y", "width", "height").map { Math.round(parts[1].float(it)).toFloat() })
        // The text sits between them.
        assertEquals("Between", parts[2]["text"])
        assertEquals(26f, parts[2].float("x"), 0.5f)

        val hinted = all.tagged("hinted")
        assertEquals("text", hinted["type"])
        assertEquals("Nothing yet", hinted["text"])
        assertEquals("#778899", hinted.style()["color"])
        assertEquals("Filled", all.tagged("filled")["text"])
        assertFalse(events[1].toJson().contains("Not shown"))
    }

    @Test
    fun aTextInTheLettersOfAnIconFontIsADrawing() {
        showView { context ->
            val file = File(context.cacheDir, "rr-test-icons.ttf")
            file.writeBytes(Base64.decode(ICON_FONT, Base64.DEFAULT))
            val icons = Typeface.createFromFile(file)

            fun icon(
                name: String,
                letters: CharSequence,
            ) = text(context, name, letters).also {
                it.typeface = icons
                it.setTextColor(Color.rgb(0x12, 0x34, 0x56))
                it.setTextSize(TypedValue.COMPLEX_UNIT_PX, 24f * density)
            }
            val two = SpannableString("\uE900\uE900")
            two.setSpan(ForegroundColorSpan(Color.RED), 1, 2, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            column(
                context,
                icon("icon", "\uE900"),
                icon("icon_two", two),
                icon("icon_masked", "\uE900").also { it.rrMask() },
                // A text with any other letter stays a text, and so does one in an ordinary font.
                icon("icon_and_word", "\uE900 Save"),
                text(context, "word", "Save"),
            )
        }
        val all = recorded("views-icon-font")
        val icon = all.tagged("icon")
        assertEquals("image", icon["type"])
        assertNull(icon["text"])
        assertNull(icon["style"])
        // The font's one letter is a triangle, 0.8 of the font size wide and high, on the baseline.
        val drawing = icon["vector"] as Map<*, *>
        assertEquals(icon.float("width"), (drawing["width"] as Number).toFloat(), 0.01f)
        assertEquals(icon.float("height"), (drawing["height"] as Number).toFloat(), 0.01f)
        val path = paths(icon).single()
        assertEquals("#123456", path["fill"])
        assertNull(path["stroke"])
        val numbers = Regex("-?[0-9.]+").findAll(path["d"] as String).map { it.value.toFloat() }.toList()
        val across = numbers.filterIndexed { index, _ -> index % 2 == 0 }
        val down = numbers.filterIndexed { index, _ -> index % 2 == 1 }
        assertEquals(2.4f, across.min(), 0.3f)
        assertEquals(21.6f, across.max(), 0.3f)
        assertEquals(19.2f, down.max() - down.min(), 0.3f)

        // Letters in two colors are two paths, each in its own color.
        assertEquals(listOf("#123456", "#ff0000"), paths(all.tagged("icon_two")).map { it["fill"] })

        // A masked text stays a text: its letters are masked like any other.
        val masked = all.tagged("icon_masked")
        assertEquals("text", masked["type"])
        assertEquals(true, masked["masked"])
        assertNull(masked["vector"])
        assertEquals("text", all.tagged("icon_and_word")["type"])
        assertEquals("\uE900 Save", all.tagged("icon_and_word")["text"])
        assertEquals("text", all.tagged("word")["type"])
    }

    private companion object {
        /** A font with one letter, U+E900: a triangle from (100, 0) to (900, 0) to (500, 800) of 1000 units. */
        const val ICON_FONT =
            "AAEAAAAKAIAAAwAgT1MvMkZTVx0AAACsAAAAYGNtYXAADOlTAAABDAAAADRnbHlmRR/Y8QAAAUAAAAAeaGVhZCZ1pgUAAAFgAAAANmhoZWEGpg" +
                "MjAAABmAAAACRobXR4B9AAZAAAAbwAAAAIbG9jYQAPAAAAAAHEAAAABm1heHAABAAEAAABzAAAACBuYW1lE0MqTAAAAewAAAEOcG9zdP+4ADIA" +
                "AAL8AAAAIAADA+gBkAAFAAACigJYAAAASwKKAlgAAAFeADIA+gAAAAAAAAAAAAAAAAAAAAAQAAAAAAAAAAAAAABSUk1CAEDpAOkAAyD/OAAAAy" +
                "AAyAAAAAEAAAAAAAADIAAAACAAAAAAAAIAAAADAAAAFAADAAEAAAAUAAQAIAAAAAQABAABAADpAP//AADpAP//FwEAAQAAAAAAAQBkAAADhAMg" +
                "AAIAAAEBAQBkAyD+cAAAAAADIAAAAAABAAAAAQAA/qS/wV8PPPUACwPoAAAAAOG3sQAAAAAA4bexAABkAAADhAMgAAAACAACAAAAAAAAAAEAAA" +
                "Mg/zgAAAPoAAAAAAOEAAEAAAAAAAAAAAAAAAAAAAACA+gAAAPoAGQAAAAAAA8AAAABAAAAAgADAAEAAAAAAAEAAAAAAAAAAAAAAAAAAAAAAAAA" +
                "BgBOAAMAAQQJAAEAJgAAAAMAAQQJAAIADgAmAAMAAQQJAAMALgA0AAMAAQQJAAQAJgBiAAMAAQQJAAUAFgCIAAMAAQQJAAYAIgCeAFIAUgBNAG" +
                "8AYgBpAGwAZQAgAFQAZQBzAHQAIABJAGMAbwBuAHMAUgBlAGcAdQBsAGEAcgBSAFIATQBvAGIAaQBsAGUAIABUAGUAcwB0ACAASQBjAG8AbgBz" +
                "ACAAMQAuADAAUgBSAE0AbwBiAGkAbABlACAAVABlAHMAdAAgAEkAYwBvAG4AcwBWAGUAcgBzAGkAbwBuACAAMQAuADAAUgBSAE0AbwBiAGkAbA" +
                "BlAFQAZQBzAHQASQBjAG8AbgBzAAAAAwAAAAAAAP+1ADIAAAAAAAAAAAAAAAAAAAAAAAAAAA=="
    }
}
