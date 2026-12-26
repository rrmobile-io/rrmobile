package io.rrmobile.android

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Typeface
import android.graphics.drawable.ColorDrawable
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.LayerDrawable
import android.text.SpannableString
import android.text.Spanned
import android.text.StaticLayout
import android.text.TextPaint
import android.text.style.ForegroundColorSpan
import android.text.style.LineHeightSpan
import android.text.style.MetricAffectingSpan
import android.text.style.ReplacementSpan
import android.text.style.StyleSpan
import android.view.View
import android.widget.FrameLayout
import android.widget.LinearLayout
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.facebook.react.uimanager.drawable.OutsetBoxShadowDrawable
import com.facebook.react.views.image.ReactImageView
import com.facebook.react.views.imagehelper.ImageSource
import com.facebook.react.views.text.PreparedLayout
import com.facebook.react.views.text.PreparedLayoutTextView
import com.facebook.react.views.text.ReactTextView
import com.facebook.react.views.text.internal.span.ReactClickableSpan
import com.facebook.react.views.text.internal.span.ReactStrikethroughSpan
import com.facebook.react.views.text.internal.span.ReactUnderlineSpan
import com.facebook.react.views.text.internal.span.TextDecorationStyle
import com.facebook.react.views.view.ReactViewGroup
import expo.modules.image.ExpoImageViewWrapper
import expo.modules.image.records.SourceMap
import io.rrmobile.android.test.R
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * React Native's own views (feature spec 010), as stand-ins of the same class names: the tests
 * have no React Native, and neither has the recorder. Each test is one of the spec's acceptance
 * checks for Android.
 */
@RunWith(AndroidJUnit4::class)
class ReactNativeViewsTest : ViewsRecorderTest() {
    private val blue = 0xFF336699.toInt()

    /** "Hello bold world" as React Native builds it: every letter has its color in a span, and "bold" is bold. */
    private fun spanned(): SpannableString {
        val text = SpannableString("Hello bold world")
        text.setSpan(ForegroundColorSpan(blue), 0, 6, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        text.setSpan(ForegroundColorSpan(blue), 6, 10, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        text.setSpan(StyleSpan(Typeface.BOLD), 6, 10, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        text.setSpan(ForegroundColorSpan(blue), 10, 16, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        return text
    }

    private fun paint(): TextPaint = TextPaint(TextPaint.ANTI_ALIAS_FLAG).also { it.textSize = 16f * density }

    /** A `<Text>` of React Native 0.89: a `PreparedLayoutTextView` with a prepared layout, [offset] pixels below its padding. */
    private fun prepared(
        context: Context,
        name: String,
        text: CharSequence,
        offset: Float = 0f,
    ): PreparedLayoutTextView {
        val width = px(240f)
        val layout = StaticLayout.Builder.obtain(text, 0, text.length, paint(), width).build()
        val view = PreparedLayoutTextView(context)
        view.setPadding(px(4f), px(4f), px(4f), px(4f))
        view.preparedLayout = PreparedLayout(layout, 0, offset, IntArray(0), 0, 0, text)
        view.layoutParams = LinearLayout.LayoutParams(width + px(8f), (layout.height + offset).toInt() + px(8f))
        return view.named(name)
    }

    /** A `<Text>` of React Native 0.88: a `ReactTextView`. */
    private fun reactText(
        context: Context,
        name: String?,
        text: CharSequence,
    ): ReactTextView {
        val view = ReactTextView(context)
        view.setTextColor(Color.BLACK)
        view.paint.textSize = 16f * density
        view.text = text
        return if (name != null) view.named(name) else view
    }

    /** Sets the two identifiers as React Native's `BaseViewManager` does (feature spec 010, rules 13 and 14). */
    private fun View.react(
        testId: String? = null,
        nativeId: String? = null,
    ): View {
        if (testId != null) {
            setTag(R.id.react_test_id, testId)
            tag = testId
        }
        if (nativeId != null) setTag(R.id.view_tag_native_id, nativeId)
        return this
    }

    private fun group(
        context: Context,
        name: String?,
        overflow: String,
        width: Float,
        height: Float,
        vararg children: View,
    ): ReactViewGroup {
        val view = ReactViewGroup(context)
        view.overflow = overflow
        view.setBackgroundColor(Color.LTGRAY)
        view.layoutParams = LinearLayout.LayoutParams(px(width), px(height))
        for (child in children) view.addView(child)
        return if (name != null) view.named(name) else view
    }

    @Test
    fun aTextOf089IsATextWithItsSpans() {
        // Feature spec 010, rules 5 to 8: the text, a bold span, and no placeholder.
        val offset = 3f * density
        showView { context -> column(context, prepared(context, "rn_text", spanned(), offset)) }
        val all = recorded("react-native-text-089")
        val text = all.tagged("rn_text")
        assertEquals("text", text["type"])
        assertEquals("Hello bold world", text["text"])
        // The color every letter has is the text's (rule 5), and the bold span stays a span.
        assertEquals("#336699", text.style()["color"])
        assertEquals(listOf(mapOf("start" to 6, "end" to 10, "style" to mapOf("fontWeight" to 700))), text["spans"])
        assertEquals(16f, (text.style()["fontSize"] as Number).toFloat())
        // Drawn at the padding, moved down by the offset (rule 7).
        assertEquals(4f, text.float("x"), 0.2f)
        assertEquals(7f, text.float("y"), 0.2f)
        assertTrue(all.none { it["type"] == "placeholder" })
    }

    @Test
    fun theLinesReactNativeDrawsAreTheTextsDecoration() {
        // Feature spec 010, rule 24: an underline and a line through of 0.89 change no paint.
        val red = 0xFFFF4B1F.toInt()
        showView { context ->
            val text = SpannableString("Plain under struck tap small")
            text.setSpan(ReactUnderlineSpan(red, TextDecorationStyle.DOTTED), 6, 11, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            text.setSpan(ReactStrikethroughSpan(), 12, 18, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            text.setSpan(ReactClickableSpan(7), 19, 22, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            text.setSpan(SmallCaps(), 23, 28, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            val whole = SpannableString("All under")
            whole.setSpan(ReactUnderlineSpan(), 0, 9, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            column(context, prepared(context, "rn_lines", text), prepared(context, "rn_whole", whole))
        }
        val all = recorded("react-native-text-lines")
        val spans = all.tagged("rn_lines")["spans"] as List<*>
        assertEquals(
            listOf(
                mapOf(
                    "start" to 6,
                    "end" to 11,
                    "style" to
                        mapOf("textDecoration" to "underline", "textDecorationStyle" to "dotted", "textDecorationColor" to "#ff4b1f"),
                ),
                mapOf("start" to 12, "end" to 18, "style" to mapOf("textDecoration" to "line-through")),
                // A text with `onPress` is no link, and small capitals are the font's.
                mapOf("start" to 23, "end" to 28, "style" to mapOf("fontVariant" to "small-caps")),
            ),
            spans,
        )
        // A line under every letter is the text's own.
        val whole = all.tagged("rn_whole")
        assertEquals("underline", whole.style()["textDecoration"])
        assertNull(whole["spans"])
    }

    /** Small capitals, as React Native sets them for `fontVariant`. */
    private class SmallCaps : MetricAffectingSpan() {
        override fun updateDrawState(paint: TextPaint) {
            paint.fontFeatureSettings = "'smcp'"
        }

        override fun updateMeasureState(paint: TextPaint) = updateDrawState(paint)
    }

    @Test
    fun lettersTallerThanTheirViewAreCutWhereTheViewCuts() {
        // Feature spec 010, rule 7: a large text on a small line height, in a view as high as the line.
        fun tall(
            context: Context,
            name: String,
            overflow: String?,
        ): View {
            val paint = TextPaint(TextPaint.ANTI_ALIAS_FLAG).also { it.textSize = 40f * density }
            // The line is 20 points high, as React Native's own line height span makes it.
            val text = SpannableString("Sized")
            val line =
                LineHeightSpan { _, _, _, _, _, metrics ->
                    metrics.ascent = -px(16f)
                    metrics.top = metrics.ascent
                    metrics.descent = px(4f)
                    metrics.bottom = metrics.descent
                }
            text.setSpan(line, 0, text.length, Spanned.SPAN_INCLUSIVE_INCLUSIVE)
            val layout =
                StaticLayout.Builder
                    .obtain(text, 0, text.length, paint, px(240f))
                    .setIncludePad(false)
                    .build()
            val view = PreparedLayoutTextView(context)
            view.overflow = overflow
            view.preparedLayout = PreparedLayout(layout, 0, 0f, IntArray(0), 0, 0, text)
            view.layoutParams = LinearLayout.LayoutParams(px(240f), layout.height).also { it.topMargin = px(40f) }
            return view.named(name)
        }
        showView { context -> column(context, tall(context, "rn_tall_cut", "hidden"), tall(context, "rn_tall_whole", null)) }
        val all = recorded("react-native-text-tall")
        assertEquals(true, all.tagged("rn_tall_cut").style()["clip"])
        assertNull(all.tagged("rn_tall_whole").style()["clip"])
    }

    @Test
    fun lettersATallInlineViewMovesOffTheirLineAreCut() {
        // Feature spec 010, rule 7: React Native's room for a view in a text puts the baseline as
        // far down as the view is high, though the line and the text's view stay one line high.
        showView { context ->
            val text = SpannableString("Also \uFFFC here")
            text.setSpan(Room(px(45f)), 5, 6, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            val layout =
                StaticLayout.Builder
                    .obtain(text, 0, text.length, paint(), px(240f))
                    .setIncludePad(false)
                    .build()
            val view = PreparedLayoutTextView(context)
            view.overflow = "hidden"
            view.preparedLayout = PreparedLayout(layout, 0, 0f, IntArray(0), 0, 0, text)
            view.layoutParams = LinearLayout.LayoutParams(px(240f), px(20f))
            column(context, view.named("rn_inline_tall"))
        }
        val text = recorded("react-native-text-inline-tall").tagged("rn_inline_tall")
        assertEquals(true, text.style()["clip"])
        assertEquals(20f, text.float("height"), 0.5f)
    }

    /** As React Native's `TextInlineViewPlaceholderSpan`: room for a view, as high as the view above the baseline. */
    private class Room(
        private val size: Int,
    ) : ReplacementSpan() {
        override fun getSize(
            paint: Paint,
            text: CharSequence?,
            start: Int,
            end: Int,
            metrics: Paint.FontMetricsInt?,
        ): Int {
            if (metrics != null) {
                metrics.ascent = -size
                metrics.descent = 0
                metrics.top = metrics.ascent
                metrics.bottom = 0
            }
            return size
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
        ) = Unit
    }

    @Test
    fun aBlurredBoxShadowIsABoxWithAShadow() {
        // Feature spec 010, rule 25: the shadow is read from React Native's drawable, not drawn.
        fun card(
            context: Context,
            name: String,
            shadow: OutsetBoxShadowDrawable,
        ): View {
            val fill =
                GradientDrawable().also {
                    it.setColor(Color.WHITE)
                    it.cornerRadius = px(10f).toFloat()
                }
            val view = ReactViewGroup(context)
            view.background = LayerDrawable(arrayOf(shadow, fill))
            view.layoutParams = LinearLayout.LayoutParams(px(100f), px(50f)).also { it.setMargins(px(20f), px(20f), px(20f), px(20f)) }
            return view.named(name)
        }
        showView { context ->
            column(
                context,
                card(context, "rn_soft", OutsetBoxShadowDrawable(0x59000000, 0f, 4f, 8f, 0f)),
                card(context, "rn_ring", OutsetBoxShadowDrawable(0x73FF4B1F, 0f, 0f, 6f, 3f)),
            )
        }
        val all = recorded("react-native-box-shadow")
        val soft = all.tagged("rn_soft")
        assertEquals(mapOf("color" to "#00000059", "offsetY" to 4f, "blur" to 8f), soft.style()["shadow"])
        assertEquals(10f, (soft.style()["borderRadius"] as Number).toFloat(), 0.2f)
        // A shadow that is larger than the box is a ring around it, with its blur outside.
        val ring = all.first { (it["style"] as? Map<*, *>)?.get("borderColor") == "#ff4b1f73" }
        assertEquals(106f, ring.float("width"), 0.3f)
        assertEquals(3f, ((ring["style"] as Map<*, *>)["borderWidth"] as Number).toFloat())
        assertEquals(mapOf("color" to "#ff4b1f73", "blur" to 6f), (ring["style"] as Map<*, *>)["shadow"])
        assertEquals(13f, ((ring["style"] as Map<*, *>)["borderRadius"] as Number).toFloat(), 0.2f)
        assertTrue(all.none { it["type"] == "image" })
    }

    @Test
    fun aTextOf088IsTheSameText() {
        // Feature spec 010, rule 4: the text view of 0.88 gives the same text wireframe.
        showView { context -> column(context, reactText(context, "rn_text", spanned()), prepared(context, "rn_prepared", spanned())) }
        val all = recorded("react-native-text-088")
        val old = all.tagged("rn_text")
        val new = all.tagged("rn_prepared")
        assertEquals("text", old["type"])
        for (key in listOf("text", "spans", "lineBreaks")) assertEquals(key, new[key], old[key])
        for (key in listOf("color", "fontSize", "fontWeight")) assertEquals(key, new.style()[key], old.style()[key])
    }

    @Test
    fun aTextWithNoPreparedLayoutIsAView() {
        showView { context ->
            val empty = PreparedLayoutTextView(context).named("rn_empty")
            empty.setBackgroundColor(Color.YELLOW)
            empty.layoutParams = LinearLayout.LayoutParams(px(100f), px(20f))
            column(context, empty)
        }
        val all = recorded("react-native-text-empty")
        assertEquals("view", all.tagged("rn_empty")["type"])
        assertTrue(all.none { it["type"] == "placeholder" })
    }

    @Test
    fun aKeywordInTheTestIdMasksTheText() {
        // Feature spec 010, rules 11 to 13: <Text testID="account_number">.
        showView { context ->
            column(
                context,
                reactText(context, null, "Savings").react(testId = "account_number"),
                prepared(context, "second", "Visa").react(nativeId = "card_form"),
            )
        }
        val all = recorded("react-native-test-id")
        val text = all.tagged("account_number")
        assertEquals("*******", text["text"])
        assertEquals(true, text["masked"])
        // A keyword of the nativeID masks a text whose other identifier says nothing (rule 12).
        assertEquals(true, all.tagged("second")["masked"])
        assertFalse(events[1].toJson().contains("Savings"))
        assertFalse(events[1].toJson().contains("Visa"))
    }

    @Test
    fun anIdentifierOfTheSdkComesFirst() {
        // Feature spec 010, rule 16: the SDK's identifier is the view's, and the testID is matched too.
        showView { context -> column(context, reactText(context, "plain", "abcd").react(testId = "pin_code")) }
        val text = recorded("react-native-sdk-identifier").tagged("plain")
        assertEquals(true, text["masked"])
    }

    @Test
    fun aSelectorMatchesTheNativeId() {
        // Feature spec 010, rule 12: <View nativeID="card"> with blockSelector: ['card'].
        showView { context ->
            column(context, group(context, null, "visible", 100f, 40f, reactText(context, null, "Hidden")).react(nativeId = "card"))
        }
        val all = recorded("react-native-native-id", RecordOptions { blockSelector = listOf("card") })
        val blocked = all.single { it["label"] == "blocked" }
        assertEquals("placeholder", blocked["type"])
        assertFalse(events[1].toJson().contains("Hidden"))
    }

    @Test
    fun aNativeIdOfDigitsOnlyIsNoIdentifier() {
        // Feature spec 010, rule 12: Reanimated's nativeID "0" is not read; "shelf7" is.
        showView { context ->
            column(
                context,
                reactText(context, null, "Zero").react(nativeId = "0"),
                reactText(context, null, "Shelf").react(nativeId = "shelf7"),
            )
        }
        val all = recorded("react-native-native-id-digits")
        assertTrue(all.none { it["identifier"] == "0" })
        assertEquals("Shelf", all.tagged("shelf7")["text"])
    }

    @Test
    fun aTestIdIsNoMarker() {
        // Feature spec 010, rule 14: <View testID="rr-mask"> does not mask its text.
        showView { context ->
            column(context, group(context, null, "visible", 100f, 40f, reactText(context, "shown", "Shown")).react(testId = "rr-mask"))
        }
        val all = recorded("react-native-test-id-marker")
        assertEquals("Shown", all.tagged("shown")["text"])
        assertNull(all.tagged("shown")["masked"])
        // A plain tag that is not the testID is still read for markers.
        showView { context ->
            column(context, group(context, null, "visible", 100f, 40f, reactText(context, "hidden", "Hidden")).also { it.tag = "rr-mask" })
        }
        assertEquals(true, again("react-native-tag-marker").tagged("hidden")["masked"])
    }

    @Test
    fun overflowHiddenClipsTheChildren() {
        // Feature spec 010, rule 17: <View style={{ overflow: 'hidden' }}> with a child that reaches outside it.
        fun wide(context: Context): View =
            View(context).also {
                it.setBackgroundColor(Color.RED)
                it.layoutParams = FrameLayout.LayoutParams(px(150f), px(20f))
            }
        showView { context ->
            val outer = group(context, "outer", "visible", 300f, 200f)
            outer
                .addView(
                    group(context, "hidden", "hidden", 100f, 40f, wide(context)).also {
                        it.layoutParams = FrameLayout.LayoutParams(px(100f), px(40f))
                    },
                )
            outer
                .addView(
                    group(context, "visible", "visible", 100f, 40f, wide(context)).also {
                        it.layoutParams = FrameLayout.LayoutParams(px(100f), px(40f)).apply { topMargin = px(60f) }
                    },
                )
            column(context, outer)
        }
        val all = recorded("react-native-overflow")
        assertEquals(true, all.tagged("hidden").style()["clip"])
        assertNull(all.tagged("visible").style()["clip"])
    }

    @Test
    fun anImageIsAnImageWithItsBox() {
        // Feature spec 010, rule 18: <Image> is an image with its box, and its drawable is not read.
        showView { context ->
            val image = ReactImageView(context).named("photo")
            image.setImageDrawable(ColorDrawable(Color.RED))
            image.layoutParams = LinearLayout.LayoutParams(px(80f), px(60f))
            column(context, image)
        }
        val image = recorded("react-native-image").tagged("photo")
        assertEquals("image", image["type"])
        assertEquals(80f, image.float("width"), 0.5f)
        assertEquals(60f, image.float("height"), 0.5f)
        assertNull(image["vector"])
        assertNull(image["children"])
        assertNull(image["style"])
    }

    @Test
    fun anImageFromTheNetworkIsRecordedByItsAddress() {
        // Feature spec 010, rule 18: the address of the source React Native chose, when it is http or https.
        showView { context ->
            val web = ReactImageView(context).named("web")
            web.imageSource = ImageSource("https://cdn.example.com/bag.webp")
            web.layoutParams = LinearLayout.LayoutParams(px(80f), px(60f))
            val own = ReactImageView(context).named("own")
            own.imageSource = ImageSource("src_assets_bag")
            own.layoutParams = LinearLayout.LayoutParams(px(80f), px(60f))
            val marked = ReactImageView(context).named("marked")
            marked.imageSource = ImageSource("https://cdn.example.com/bag.webp?token=secret")
            marked.rrImageUrl("https://cdn.example.com/bag.webp")
            marked.layoutParams = LinearLayout.LayoutParams(px(80f), px(60f))
            column(context, web, own, marked)
        }
        val all = recorded("react-native-image-url")
        assertEquals("https://cdn.example.com/bag.webp", all.tagged("web")["src"])
        assertNull(all.tagged("own")["src"])
        // The image URL marker wins (feature spec 007, rule 36).
        assertEquals("https://cdn.example.com/bag.webp", all.tagged("marked")["src"])
    }

    @Test
    fun anImageOfExpoImageIsRecordedByItsAddress() {
        // Feature spec 010, rule 27: the first source of the view around it that is an http or https address.
        fun picture(
            context: android.content.Context,
            name: String,
            vararg uris: String?,
        ): ExpoImageViewWrapper {
            val wrapper = ExpoImageViewWrapper(context)
            wrapper.sources = uris.map { SourceMap(it) }
            wrapper.firstView.named(name)
            wrapper.firstView.setImageDrawable(ColorDrawable(Color.GRAY))
            wrapper.layoutParams = LinearLayout.LayoutParams(px(80f), px(60f))
            return wrapper
        }
        showView { context ->
            val web = picture(context, "web", "https://cdn.example.com/bag.webp")
            val own = picture(context, "own", "file:///data/bag.webp")
            val second = picture(context, "second", null, "blurhash:/abc", "https://cdn.example.com/hat.webp")
            val placeholder = picture(context, "placeholder", "https://cdn.example.com/bag.webp")
            placeholder.firstView.isPlaceholder = true
            val marked = picture(context, "marked", "https://cdn.example.com/bag.webp?token=secret")
            marked.firstView.rrImageUrl("https://cdn.example.com/bag.webp")
            column(context, web, own, second, placeholder, marked)
        }
        val all = recorded("react-native-expo-image-url")
        assertEquals("https://cdn.example.com/bag.webp", all.tagged("web")["src"])
        assertEquals("https://cdn.example.com/hat.webp", all.tagged("second")["src"])
        // A picture of the app's own, and a placeholder, are read as any ImageView's picture is.
        assertFalse((all.tagged("own")["src"] as? String).orEmpty().startsWith("file"))
        assertFalse((all.tagged("placeholder")["src"] as? String).orEmpty().startsWith("http"))
        // The image URL marker wins (feature spec 007, rule 36).
        assertEquals("https://cdn.example.com/bag.webp", all.tagged("marked")["src"])
    }

    @Test
    fun anImageFillsItsBoxAsItsResizeModeSays() {
        // Feature spec 010, rule 18: cover, React Native's default, is cover; stretch is fill; contain is left out.
        showView { context ->
            val cover = ReactImageView(context).named("cover")
            val stretch = ReactImageView(context).named("stretch").also { it.resize("fit_xy") }
            val contain = ReactImageView(context).named("contain").also { it.resize("fit_center") }
            listOf(cover, stretch, contain).forEach { it.layoutParams = LinearLayout.LayoutParams(px(80f), px(60f)) }
            column(context, cover, stretch, contain)
        }
        val all = recorded("react-native-image-fit")
        assertEquals("cover", all.tagged("cover")["fit"])
        assertEquals("fill", all.tagged("stretch")["fit"])
        assertNull(all.tagged("contain")["fit"])
    }

    @Test
    fun aViewWithAnotherTagIsANewView() {
        // Feature spec 010, rules 21 and 22: a view React Native hands out again gets a new ID.
        lateinit var row: ReactViewGroup
        val screen =
            showView { context ->
                row = group(context, "row", "visible", 100f, 40f)
                row.id = 5
                column(context, row)
            }
        val first = recorded("react-native-tag-first").tagged("row")["id"]
        assertEquals(first, again("react-native-tag-same").tagged("row")["id"])
        onUi(screen) { row.id = 7 }
        assertNotEquals(first, again("react-native-tag-changed").tagged("row")["id"])
    }
}
