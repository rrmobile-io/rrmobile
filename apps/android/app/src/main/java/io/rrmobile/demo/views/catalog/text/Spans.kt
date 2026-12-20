package io.rrmobile.demo.views.catalog.text

import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import android.os.Build
import android.text.Layout
import android.text.Spannable
import android.text.SpannableString
import android.text.Spanned
import android.text.TextPaint
import android.text.method.LinkMovementMethod
import android.text.style.AlignmentSpan
import android.text.style.BackgroundColorSpan
import android.text.style.BulletSpan
import android.text.style.ClickableSpan
import android.text.style.DynamicDrawableSpan
import android.text.style.ForegroundColorSpan
import android.text.style.ImageSpan
import android.text.style.LeadingMarginSpan
import android.text.style.LineHeightSpan
import android.text.style.QuoteSpan
import android.text.style.RelativeSizeSpan
import android.text.style.ReplacementSpan
import android.text.style.StrikethroughSpan
import android.text.style.StyleSpan
import android.text.style.SubscriptSpan
import android.text.style.SuperscriptSpan
import android.text.style.TextAppearanceSpan
import android.text.style.TypefaceSpan
import android.text.style.URLSpan
import android.text.style.UnderlineSpan
import android.util.TypedValue
import android.view.View
import android.widget.TextView
import androidx.appcompat.content.res.AppCompatResources
import androidx.core.text.HtmlCompat
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatTxt04Binding
import io.rrmobile.demo.databinding.ViewsCatTxt05Binding
import io.rrmobile.demo.databinding.ViewsCatTxt06Binding
import io.rrmobile.demo.databinding.ViewsCatTxtBinding
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.themeColor
import kotlin.math.roundToInt
import com.google.android.material.R as MaterialR

/** [value] sp in pixels. */
internal fun Context.sp(value: Float): Float =
    TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP, value, resources.displayMetrics)

/**
 * The text of a view, to put spans on. The words stay as the layout wrote them; [on] and
 * [onParagraph] say which of them get a span, and [into] gives the text back to its view.
 */
internal class Styled(source: CharSequence) {

    private val text = SpannableString(source)

    /**
     * Puts [spans] on the first place [part] stands in the text. When the letters to style
     * stand elsewhere too, [part] names the place and [inner] the letters inside it: the 2 of
     * "H2O".
     */
    fun on(part: String, vararg spans: Any, inner: String = part): Styled {
        val place = text.indexOf(part)
        val start = if (place < 0) -1 else text.indexOf(inner, place)
        if (start >= 0) {
            spans.forEach { text.setSpan(it, start, start + inner.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE) }
        }
        return this
    }

    /** Puts [span] on the whole of paragraph number [index], counted from 0. */
    fun onParagraph(index: Int, span: Any): Styled {
        var start = 0
        repeat(index) { start = text.indexOf('\n', start) + 1 }
        val next = text.indexOf('\n', start)
        val end = if (next < 0) text.length else next + 1
        text.setSpan(span, start, end, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        return this
    }

    fun into(view: TextView) {
        view.text = text
    }
}

/**
 * The spans of TXT-04 and TXT-06. Each text is in the layout; this puts the spans on it.
 */
internal class SpanTexts(binding: ViewsCatTxtBinding) : TextPart {

    private val context: Context = binding.root.context
    private val accent = context.themeColor(MaterialR.attr.colorTertiary)
    private val highlight = context.themeColor(MaterialR.attr.colorTertiaryContainer)

    init {
        severalStyles(binding.txt04)
        paragraphs(binding.txt04)
        binding.txt04.txt04Html.text = HtmlCompat
            .fromHtml(context.getString(R.string.views_cat_txt_html), HtmlCompat.FROM_HTML_MODE_COMPACT)
            .trimEnd()
        eachSpanClass(binding.txt04)
        inlinePictures(binding.txt06)
    }

    /** Many character spans in one string: the sentence of the Compose row, and two more parts. */
    private fun severalStyles(row: ViewsCatTxt04Binding) {
        Styled(row.txt04Styles.text)
            .on("bold", StyleSpan(Typeface.BOLD))
            .on("italic", StyleSpan(Typeface.ITALIC))
            .on("colored", ForegroundColorSpan(accent))
            .on("highlighted", BackgroundColorSpan(highlight))
            .on("underlined", UnderlineSpan())
            .on("struck through", StrikethroughSpan())
            .on("x2", SuperscriptSpan(), RelativeSizeSpan(0.625f), inner = "2")
            .on("H2O", SubscriptSpan(), RelativeSizeSpan(0.625f), inner = "2")
            .on("larger", RelativeSizeSpan(1.4f))
            .on("monospace", TypefaceSpan("monospace"))
            .into(row.txt04Styles)
    }

    /** Paragraph spans in one string: two bullets, a quote, an indent, a centered one, a tall one. */
    private fun paragraphs(row: ViewsCatTxt04Binding) {
        Styled(row.txt04Paragraphs.text)
            .onParagraph(0, bullet())
            .onParagraph(1, bullet())
            .onParagraph(2, quote())
            .onParagraph(3, LeadingMarginSpan.Standard(context.dp(28), 0))
            .onParagraph(4, AlignmentSpan.Standard(Layout.Alignment.ALIGN_CENTER))
            .onParagraph(5, lineHeight(context.sp(34f).roundToInt()))
            .into(row.txt04Paragraphs)
    }

    /** One sample for each span class, so each can be told apart. */
    private fun eachSpanClass(row: ViewsCatTxt04Binding) {
        Styled(row.txt04StyleBold.text).on("bold", StyleSpan(Typeface.BOLD)).into(row.txt04StyleBold)
        Styled(row.txt04StyleItalic.text).on("italic", StyleSpan(Typeface.ITALIC)).into(row.txt04StyleItalic)
        Styled(row.txt04Foreground.text).on("colored", ForegroundColorSpan(accent)).into(row.txt04Foreground)
        Styled(row.txt04Background.text).on("highlighted", BackgroundColorSpan(highlight)).into(row.txt04Background)
        Styled(row.txt04Underline.text).on("underlined", UnderlineSpan()).into(row.txt04Underline)
        Styled(row.txt04Strikethrough.text).on("struck through", StrikethroughSpan()).into(row.txt04Strikethrough)
        Styled(row.txt04Superscript.text).on("m2", SuperscriptSpan(), inner = "2").into(row.txt04Superscript)
        Styled(row.txt04Subscript.text).on("H2O", SubscriptSpan(), inner = "2").into(row.txt04Subscript)
        Styled(row.txt04RelativeSize.text).on("larger", RelativeSizeSpan(1.5f)).into(row.txt04RelativeSize)
        Styled(row.txt04Typeface.text).on("monospace", TypefaceSpan("monospace")).into(row.txt04Typeface)
        Styled(row.txt04TextAppearance.text)
            .on("text appearance", TextAppearanceSpan(context, R.style.TextAppearance_Rrmobile_Txt_Span))
            .into(row.txt04TextAppearance)
        Styled(row.txt04Bullet.text).onParagraph(0, bullet()).onParagraph(1, bullet()).into(row.txt04Bullet)
        Styled(row.txt04Quote.text).onParagraph(0, quote()).into(row.txt04Quote)
        Styled(row.txt04LeadingMargin.text)
            .onParagraph(0, LeadingMarginSpan.Standard(context.dp(32), context.dp(12)))
            .into(row.txt04LeadingMargin)
        Styled(row.txt04Alignment.text)
            .onParagraph(0, AlignmentSpan.Standard(Layout.Alignment.ALIGN_OPPOSITE))
            .into(row.txt04Alignment)
        Styled(row.txt04LineHeight.text).onParagraph(0, lineHeight(context.sp(34f).roundToInt())).into(row.txt04LineHeight)
    }

    /**
     * TXT-06: an icon where the letters "[icon]" stand, once on the baseline in the color of
     * the text and once centered on the line in the accent color, and a word drawn as a tag.
     */
    private fun inlinePictures(row: ViewsCatTxt06Binding) {
        val centered = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            DynamicDrawableSpan.ALIGN_CENTER
        } else {
            DynamicDrawableSpan.ALIGN_BASELINE
        }
        Styled(row.txt06Baseline.text)
            .on("[icon]", icon(row.txt06Baseline.currentTextColor, DynamicDrawableSpan.ALIGN_BASELINE))
            .into(row.txt06Baseline)
        Styled(row.txt06Center.text).on("[icon]", icon(accent, centered)).into(row.txt06Center)
        Styled(row.txt06Tag.text)
            .on(
                "NEW",
                TagSpan(
                    fill = accent,
                    ink = context.themeColor(MaterialR.attr.colorOnTertiary),
                    padding = context.dp(6f),
                    radius = context.dp(6f),
                ),
            )
            .into(row.txt06Tag)
    }

    private fun icon(color: Int, alignment: Int): ImageSpan {
        val size = context.sp(20f).roundToInt()
        val drawable = checkNotNull(AppCompatResources.getDrawable(context, R.drawable.ic_tune)).mutate()
        drawable.setTint(color)
        drawable.setBounds(0, 0, size, size)
        return ImageSpan(drawable, alignment)
    }

    private fun bullet(): BulletSpan =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            BulletSpan(context.dp(12), accent, context.dp(3))
        } else {
            BulletSpan(context.dp(12), accent)
        }

    private fun quote(): QuoteSpan =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            QuoteSpan(accent, context.dp(3), context.dp(12))
        } else {
            QuoteSpan(accent)
        }

    /** A fixed line height. Before Android 10 the platform has no span class for it. */
    private fun lineHeight(height: Int): LineHeightSpan =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            LineHeightSpan.Standard(height)
        } else {
            LineHeightSpan { _, _, _, _, _, metrics ->
                val extra = height - (metrics.descent - metrics.ascent)
                metrics.descent += extra
            }
        }
}

/**
 * Draws the letters it covers as a small tag: a rounded box in [fill] with the letters in [ink]
 * on it. The letters stay in the text; this span only says how wide the tag is and draws it.
 */
internal class TagSpan(
    private val fill: Int,
    private val ink: Int,
    private val padding: Float,
    private val radius: Float,
) : ReplacementSpan() {

    private val box = RectF()

    override fun getSize(paint: Paint, text: CharSequence?, start: Int, end: Int, metrics: Paint.FontMetricsInt?): Int {
        text ?: return 0
        return (paint.measureText(text, start, end) + 2 * padding).roundToInt()
    }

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
        text ?: return
        val color = paint.color
        box.set(x, y + paint.ascent(), x + paint.measureText(text, start, end) + 2 * padding, y + paint.descent())
        paint.color = fill
        canvas.drawRoundRect(box, radius, radius, paint)
        paint.color = ink
        canvas.drawText(text, start, end, x + padding, y.toFloat(), paint)
        paint.color = color
    }
}

/** A link with an address that opens nothing: a tap only tells [onTap] the address. */
internal class ReportingUrlSpan(url: String, private val onTap: (String) -> Unit) : URLSpan(url) {
    override fun onClick(widget: View) = onTap(url)
}

/**
 * TXT-05: links in a text. The first text gets a URLSpan and a ClickableSpan here. The second
 * finds its links itself, by android:autoLink, and each of them is swapped for one that only
 * reports. A tap writes what was tapped into the line below; nothing is opened.
 */
internal class Links(private val row: ViewsCatTxt05Binding) : TextPart {

    init {
        Styled(row.txt05Spans.text)
            .on("size guide", ReportingUrlSpan("https://example.com/size-guide") { report("Tapped the URL link: size guide") })
            .on(
                "returns policy",
                object : ClickableSpan() {
                    override fun onClick(widget: View) = report("Tapped the clickable link: returns policy")

                    override fun updateDrawState(paint: TextPaint) {
                        super.updateDrawState(paint)
                        paint.isUnderlineText = true
                    }
                },
            )
            .into(row.txt05Spans)
        row.txt05Spans.movementMethod = LinkMovementMethod.getInstance()

        (row.txt05Auto.text as? Spannable)?.let { text ->
            text.getSpans(0, text.length, URLSpan::class.java).forEach { link ->
                val start = text.getSpanStart(link)
                val end = text.getSpanEnd(link)
                text.removeSpan(link)
                text.setSpan(
                    ReportingUrlSpan(link.url) { url -> report("Tapped the auto link: $url") },
                    start,
                    end,
                    Spanned.SPAN_EXCLUSIVE_EXCLUSIVE,
                )
            }
        }
    }

    private fun report(what: String) {
        row.txt05Result.text = what
    }
}
