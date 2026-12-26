package io.rrmobile.android

import android.content.Context
import android.content.res.ColorStateList
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.drawable.AnimatedVectorDrawable
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.ColorDrawable
import android.graphics.drawable.Drawable
import android.graphics.drawable.LayerDrawable
import android.os.Build
import android.text.SpannableString
import android.text.Spanned
import android.text.style.DynamicDrawableSpan
import android.text.style.ImageSpan
import android.util.Base64
import android.util.Log
import android.view.View
import android.view.ViewGroup
import android.widget.CheckBox
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.RadioButton
import android.widget.TextView
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.google.android.material.checkbox.MaterialCheckBox
import io.rrmobile.android.internal.IdRegistry
import io.rrmobile.android.internal.PrivacyRules
import io.rrmobile.android.internal.TreeWalker
import io.rrmobile.android.internal.Wireframe
import io.rrmobile.android.internal.recorder.WindowRoots
import io.rrmobile.android.test.R
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Small one-color pictures in Android Views: a vector drawable that is small and drawn in one
 * color is recorded with its pixels, as a PNG in a `data:` URL (feature spec 005, rules 11 to
 * 20). Every other picture keeps its pixels to itself.
 */
@RunWith(AndroidJUnit4::class)
class ViewsIconTest : ViewsRecorderTest() {
    private fun icon(
        context: Context,
        name: String,
        drawable: Drawable?,
        size: Float = 24f,
    ): ImageView {
        val view = ImageView(context)
        view.setImageDrawable(drawable)
        view.layoutParams = LinearLayout.LayoutParams(px(size), px(size))
        return view.named(name)
    }

    private fun icon(
        context: Context,
        name: String,
        resource: Int = R.drawable.test_icon,
        size: Float = 24f,
    ): ImageView = icon(context, name, context.getDrawable(resource), size)

    /** The PNG of an image, decoded. */
    private fun pictureOf(image: Map<*, *>): Bitmap {
        val src = image["src"] as? String ?: throw AssertionError("no src in $image")
        assertTrue(src, src.startsWith("data:image/png;base64,"))
        val bytes = Base64.decode(src.removePrefix("data:image/png;base64,"), Base64.DEFAULT)
        // As the PNG holds them: the color of a faint pixel is not rounded.
        val options = BitmapFactory.Options().also { it.inPremultiplied = false }
        return BitmapFactory.decodeByteArray(bytes, 0, bytes.size, options) ?: throw AssertionError("not a PNG")
    }

    /** The colors of every pixel of [bitmap] that is not fully transparent, without their transparency. */
    private fun colorsOf(bitmap: Bitmap): Set<Int> {
        val pixels = IntArray(bitmap.width * bitmap.height)
        bitmap.getPixels(pixels, 0, bitmap.width, 0, 0, bitmap.width, bitmap.height)
        return pixels.filter { it ushr 24 != 0 }.map { it and 0xFFFFFF }.toSet()
    }

    /** How many pixels of [bitmap] are fully opaque, and how many are partly. */
    private fun coverOf(bitmap: Bitmap): Pair<Int, Int> {
        val pixels = IntArray(bitmap.width * bitmap.height)
        bitmap.getPixels(pixels, 0, bitmap.width, 0, 0, bitmap.width, bitmap.height)
        return Pair(pixels.count { it ushr 24 == 255 }, pixels.count { it ushr 24 in 1..254 })
    }

    /** The PNG a picture of [resource] would show, drawn by the test from a copy, [size] dp a side. */
    private fun expectedCover(
        drawable: Drawable,
        size: Float,
    ): Pair<Int, Int> {
        val side = px(size)
        val bitmap = Bitmap.createBitmap(side, side, Bitmap.Config.ARGB_8888)
        val copy = drawable.constantState!!.newDrawable().mutate()
        copy.setBounds(0, 0, side, side)
        copy.draw(Canvas(bitmap))
        return coverOf(bitmap)
    }

    private fun List<Map<*, *>>.dataUrls(): List<Map<*, *>> = filter { (it["src"] as? String)?.startsWith("data:") == true }

    @Test
    fun aOneColorVectorIsRecordedWithItsPixels() {
        var plain: Drawable? = null
        showView { context ->
            column(
                context,
                icon(context, "plain").also { plain = it.drawable },
                // A tint through the view gives the PNG its color.
                icon(context, "tinted").also { it.imageTintList = ColorStateList.valueOf(Color.RED) },
                // A tint of the drawable's own, in its file.
                icon(context, "own_tint", R.drawable.test_tinted),
                icon(context, "two_colors", R.drawable.test_icon_two_colors),
            )
        }
        val all = recorded("views-icon")
        val image = all.tagged("plain")
        assertEquals("image", image["type"])
        assertNull(image["vector"])
        assertEquals("fill", image["fit"])
        assertEquals(24f, image.float("width"), 0.3f)
        val png = pictureOf(image)
        // As large as it is drawn, in its one color, with its transparency.
        assertEquals(px(24f).toFloat(), png.width.toFloat(), 1f)
        assertEquals(px(24f).toFloat(), png.height.toFloat(), 1f)
        assertEquals(setOf(0x202020), colorsOf(png))
        val (opaque, partly) = coverOf(png)
        val (expectedOpaque, expectedPartly) = expectedCover(plain!!, 24f)
        assertEquals(expectedOpaque.toFloat(), opaque.toFloat(), expectedOpaque * 0.02f)
        assertEquals(expectedPartly.toFloat(), partly.toFloat(), expectedPartly * 0.05f + 2f)
        assertTrue("an icon has edges that are partly transparent", partly > 0)

        assertEquals(setOf(0xFF0000), colorsOf(pictureOf(all.tagged("tinted"))))
        assertEquals(setOf(0x00FF00), colorsOf(pictureOf(all.tagged("own_tint"))))

        // A picture in two colors has no pixels in the recording.
        val two = all.tagged("two_colors")
        assertEquals("image", two["type"])
        assertNull(two["src"])
        assertNull(two["vector"])
        assertEquals(3, all.dataUrls().size)
        assertEquals(emptyList<Throwable>(), errors.toList())
    }

    @Test
    fun theLimitIsTheSizeAsDrawn() {
        showView { context ->
            column(
                context,
                icon(context, "at_36", size = 36f),
                icon(context, "at_40", size = 40f),
                // A small view that shows a larger picture: the size the picture is drawn at decides.
                icon(context, "shown_small", size = 20f),
            )
        }
        val all = recorded("views-icon-limit")
        assertEquals(px(36f).toFloat(), pictureOf(all.tagged("at_36")).width.toFloat(), 1f)
        assertNull(all.tagged("at_40")["src"])
        assertEquals("image", all.tagged("at_40")["type"])
        assertEquals(px(20f).toFloat(), pictureOf(all.tagged("shown_small")).width.toFloat(), 1f)
    }

    @Test
    fun aLargerLimit() {
        showView { context -> column(context, icon(context, "at_40", size = 40f), icon(context, "at_50", size = 50f)) }
        val all = recorded("views-icon-48", RecordOptions { inlineIconSize = 48 })
        val png = pictureOf(all.tagged("at_40"))
        assertEquals(px(40f).toFloat(), png.width.toFloat(), 1f)
        assertNull(all.tagged("at_50")["src"])
    }

    @Test
    fun zeroTurnsItOff() {
        showView { context ->
            column(
                context,
                icon(context, "plain"),
                text(context, "compound", "Beside").also {
                    it.setCompoundDrawablesRelativeWithIntrinsicBounds(R.drawable.test_icon, 0, 0, 0)
                },
                CheckBox(context).named("check"),
            )
        }
        recorded("views-icon-off", RecordOptions { inlineIconSize = 0 })
        assertFalse(events.joinToString { it.toJson() }.contains("data:"))
    }

    @Test
    fun aPictureWithALongerAddressThanTheLimitIsLeftOut() {
        showView { context -> column(context, icon(context, "plain")) }
        val length = (recorded("views-icon-length").tagged("plain")["src"] as String).length

        startOver()
        val without = recorded("views-icon-too-long", RecordOptions { maxInlineIconLength = length - 1 })
        assertEquals("image", without.tagged("plain")["type"])
        assertNull(without.tagged("plain")["src"])
        startOver()
        val with = recorded("views-icon-long-enough", RecordOptions { maxInlineIconLength = length })
        assertNotNull(with.tagged("plain")["src"])
    }

    @Test
    fun aNegativeLimitIsReportedAndTheDefaultUsed() {
        showView { context -> column(context, icon(context, "plain")) }
        record(
            RecordOptions {
                inlineIconSize = -1
                maxInlineIconLength = -1
                maxDrawingLength = -1
            },
        )
        assertEquals(
            listOf("inlineIconSize", "maxInlineIconLength", "maxDrawingLength"),
            errors.map { it.message!!.removePrefix("Invalid value for ").substringBefore(';') },
        )
        assertNotNull(flatten(events[1].data["node"] as Map<*, *>).tagged("plain")["src"])
    }

    @Test
    fun maskedAndBlocked() {
        showView { context ->
            fun holder(
                name: String,
                vararg views: View,
            ): FrameLayout =
                FrameLayout(context).named(name).also { frame ->
                    frame.layoutParams = LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT)
                    for (view in views) frame.addView(view)
                }
            column(
                context,
                holder("masked", icon(context, "in_masked")).also { it.rrMask() },
                holder("masked_outer", holder("unmasked", icon(context, "in_unmasked")).also { it.rrUnmask() }).also { it.rrMask() },
                holder("blocked", icon(context, "in_blocked")).also { it.rrBlock() },
                icon(context, "selected"),
                // A keyword of an identifier masks texts. A picture has none.
                icon(context, "card_icon"),
                icon(context, "sensitive").also {
                    if (Build.VERSION.SDK_INT >= 35) it.contentSensitivity = View.CONTENT_SENSITIVITY_SENSITIVE
                },
            )
        }
        val all = recorded("views-icon-privacy", RecordOptions { maskTextSelector = listOf("selected") })
        val masked = all.tagged("in_masked")
        assertEquals("image", masked["type"])
        assertNull(masked["src"])
        assertNotNull(pictureOf(all.tagged("in_unmasked")))
        assertTrue(all.any { it["type"] == "placeholder" && it["label"] == "blocked" })
        assertTrue(all.none { it["identifier"] == "in_blocked" })
        assertNull(all.tagged("selected")["src"])
        assertNotNull(pictureOf(all.tagged("card_icon")))
        if (Build.VERSION.SDK_INT >= 35) assertNull(all.tagged("sensitive")["src"]) else assertNotNull(all.tagged("sensitive")["src"])
    }

    @Test
    fun aBitmapIsNeverRead() {
        showView { context ->
            // A small bitmap in one color, tinted: still a picture whose pixels are the app's.
            val bitmap = Bitmap.createBitmap(px(20f), px(20f), Bitmap.Config.ARGB_8888).also { it.eraseColor(Color.BLACK) }
            column(
                context,
                icon(context, "bitmap", BitmapDrawable(context.resources, bitmap).also { it.setTint(Color.RED) }, 20f),
                // A vector drawable inside a drawable that changes how it draws is not drawn either.
                icon(
                    context,
                    "scaled",
                    android.graphics.drawable
                        .ScaleDrawable(context.getDrawable(R.drawable.test_icon), 0, 1f, 1f)
                        .also { it.level = 10000 },
                    24f,
                ),
            )
        }
        val all = recorded("views-icon-bitmap")
        val bitmap = all.tagged("bitmap")
        assertEquals("image", bitmap["type"])
        assertNull(bitmap["src"])
        assertNull(all.tagged("scaled")["src"])
        assertTrue(all.dataUrls().isEmpty())
    }

    @Test
    fun everywhereAViewShowsADrawable() {
        showView { context ->
            val spanned = SpannableString("Go ￼ now")
            val inSpan = context.getDrawable(R.drawable.test_icon)!!.also { it.setBounds(0, 0, px(14f), px(14f)) }
            spanned.setSpan(ImageSpan(inSpan, DynamicDrawableSpan.ALIGN_BASELINE), 3, 4, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            column(
                context,
                text(context, "compound", "Beside").also {
                    it.setCompoundDrawablesRelativeWithIntrinsicBounds(R.drawable.test_icon, 0, 0, 0)
                },
                text(context, "spanned", spanned),
                text(context, "spanned_masked", SpannableString(spanned)).also { it.rrMask() },
                // A background that is a small icon is an image in its bounds.
                box(context, "background", 0, 24f, 24f).also { it.background = context.getDrawable(R.drawable.test_icon) },
                // In a layer list, each vector drawable is read on its own, in its own bounds.
                box(context, "layers", 0, 32f, 32f).also {
                    it.background =
                        LayerDrawable(arrayOf(ColorDrawable(Color.LTGRAY), context.getDrawable(R.drawable.test_icon))).also { layers ->
                            layers.setLayerInset(1, px(4f), px(4f), px(4f), px(4f))
                        }
                },
                // A foreground too.
                FrameLayout(context).named("foreground").also {
                    it.layoutParams = LinearLayout.LayoutParams(px(24f), px(24f))
                    it.foreground = context.getDrawable(R.drawable.test_icon)
                    it.setBackgroundColor(Color.YELLOW)
                },
            )
        }
        val all = recorded("views-icon-places")
        val compound = children(all.tagged("compound"))
        assertEquals(listOf("image", "text"), compound.map { it["type"] })
        assertEquals(setOf(0x202020), colorsOf(pictureOf(compound[0])))

        val box = (all.tagged("spanned")["inline"] as List<*>).single() as Map<*, *>
        val inSpan = (box["children"] as List<*>).single() as Map<*, *>
        assertEquals(px(14f).toFloat(), pictureOf(inSpan).width.toFloat(), 1f)
        // Not in a masked text: the box keeps its place, and the image has no pixels.
        val maskedBox = (all.tagged("spanned_masked")["inline"] as List<*>).single() as Map<*, *>
        assertNull(((maskedBox["children"] as List<*>).single() as Map<*, *>)["src"])

        val background = all.tagged("background")
        assertEquals("image", background["type"])
        assertEquals(px(24f).toFloat(), pictureOf(background).width.toFloat(), 1f)

        val layers = all.tagged("layers")
        assertEquals("#cccccc", layers.style()["backgroundColor"])
        val layer = children(layers).single()
        assertEquals(listOf(4f, 4f, 24f, 24f), listOf("x", "y", "width", "height").map { Math.round(layer.float(it)).toFloat() })
        assertEquals(px(24f).toFloat(), pictureOf(layer).width.toFloat(), 1f)

        val foreground = all.tagged("foreground")
        assertEquals("#ffff00", foreground.style()["backgroundColor"])
        assertNotNull(pictureOf(children(foreground).single()))
    }

    @Test
    fun aControlWhoseMarkIsAVectorHoldsIt() {
        val made =
            showView { context ->
                column(
                    context,
                    // The theme's check mark and radio mark are vector drawables in a state list.
                    CheckBox(context).named("check"),
                    RadioButton(context).named("radio"),
                    MaterialCheckBox(context).named("check_material").also { it.isChecked = true },
                    CheckBox(context).named("labelled").also { it.text = "Labelled" },
                )
            }
        val all = recorded("views-icon-controls")
        for (name in listOf("check", "radio", "check_material")) {
            val control = all.tagged(name)
            assertTrue(control["type"] in setOf("checkbox", "radio"))
            val parts = children(control)
            assertTrue("$name holds $parts", parts.isNotEmpty())
            assertTrue("$name holds $parts", parts.dataUrls().isNotEmpty())
        }
        val labelled = children(all.tagged("labelled"))
        assertEquals(listOf("text", "checkbox"), labelled.map { it["type"] })
        val before = children(labelled[1]).dataUrls().single()["src"]

        // A box that is checked shows another mark: a new PNG, once the box has stopped moving.
        val check = made.getChildAt(3) as CheckBox
        onUi(made) { check.isChecked = true }
        Thread.sleep(1000)
        val after = children(children(again("views-icon-checked").tagged("labelled"))[1]).dataUrls().single()["src"]
        assertNotEquals(before, after)
    }

    @Test
    fun theAppsDrawableIsNotChanged() {
        var view: ImageView? = null
        showView { context ->
            column(
                context,
                icon(context, "tinted").also {
                    it.imageTintList = ColorStateList.valueOf(Color.BLUE)
                    view = it
                },
            )
        }
        val drawable = view!!.drawable

        fun look(): List<Any?> =
            listOf(
                drawable.bounds.toShortString(),
                drawable.state.toList(),
                drawable.level,
                drawable.alpha,
                drawable.colorFilter,
                drawable.layoutDirection,
                drawable.callback,
                drawable.isVisible,
            )

        fun pixels(): List<Int> {
            val bitmap = Bitmap.createBitmap(px(24f), px(24f), Bitmap.Config.ARGB_8888)
            val copy = drawable.constantState!!.newDrawable().mutate()
            copy.setBounds(0, 0, bitmap.width, bitmap.height)
            copy.draw(Canvas(bitmap))
            val out = IntArray(bitmap.width * bitmap.height)
            bitmap.getPixels(out, 0, bitmap.width, 0, 0, bitmap.width, bitmap.height)
            return out.toList()
        }
        var before: List<Any?> = emptyList()
        var shared: List<Int> = emptyList()
        rule.runOnUiThread {
            before = look()
            shared = pixels()
        }
        val all = recorded("views-icon-unchanged")
        assertEquals(setOf(0x0000FF), colorsOf(pictureOf(all.tagged("tinted"))))
        again("views-icon-unchanged-again")
        rule.runOnUiThread {
            assertEquals(before, look())
            // What the drawable shares with its copies, its tint among it, is as it was.
            assertEquals(shared, pixels())
        }
    }

    /** A walker of the test's own, which reads the screen as the recorder does, and counts what it draws. */
    private fun walker(options: RecordOptions = RecordOptions()): TreeWalker =
        TreeWalker(IdRegistry(), density, PrivacyRules(options) { throw it }, options)

    private fun walk(walker: TreeWalker): List<Wireframe> {
        var tree: Wireframe? = null
        rule.runOnUiThread { tree = walker.walk(WindowRoots.list(), WindowRoots.list().first()) }

        fun open(wireframe: Wireframe): List<Wireframe> =
            listOf(wireframe) + (wireframe.children ?: emptyList<Wireframe>()).flatMap { open(it) }
        return open(tree!!)
    }

    @Test
    fun aPictureIsMadeOnce() {
        val rows = 30
        val made = showView { context -> column(context, *Array(rows) { icon(context, "row_$it", size = 20f) }) }
        val walker = walker()
        val first = walk(walker)
        val srcs = first.filter { it.identifier?.startsWith("row_") == true }.map { it.props?.get("src") as String }
        assertEquals(rows, srcs.size)
        // Every row shows the same icon, each from a drawable of its own: each is drawn once, and
        // one PNG is made, which every row holds.
        assertEquals(rows, walker.pictures.draws)
        assertEquals(1, walker.pictures.encodes)
        for (src in srcs) assertSame(srcs[0], src)
        walk(walker)
        walk(walker)
        assertEquals(rows, walker.pictures.draws)

        // A tint through the view is a new look of that one view.
        onUi(made) { (made.getChildAt(4) as ImageView).imageTintList = ColorStateList.valueOf(Color.RED) }
        val tinted = walk(walker).single { it.identifier == "row_4" }
        assertEquals(rows + 1, walker.pictures.draws)
        assertEquals(2, walker.pictures.encodes)
        assertNotEquals(srcs[0], tinted.props?.get("src"))
        walk(walker)
        assertEquals(rows + 1, walker.pictures.draws)
        // Forgetting makes each look again.
        rule.runOnUiThread { walker.pictures.forget() }
        walk(walker)
        assertEquals(2 * rows + 1, walker.pictures.draws)
        assertEquals(4, walker.pictures.encodes)
    }

    @Test
    fun aChangeOfTintIsAUiChange() {
        var view: ImageView? = null
        val screen = showView { context -> column(context, icon(context, "icon").also { view = it }) }
        val all = recorded("views-icon-tint-change")
        val id = all.tagged("icon")["id"]
        val mark = events.size
        onUi(screen) { view!!.imageTintList = ColorStateList.valueOf(Color.GREEN) }
        settle()
        val changed = since(mark).incremental(0).flatMap { it.list("attributes") }.single { it["id"] == id }["attributes"] as Map<*, *>
        assertEquals(setOf(0x00FF00), colorsOf(pictureOf(changed)))
        assertReplayMatches("views-icon-tint-change")
    }

    @Test
    fun theUrlMarkerWinsAndTheFunctionIsNotCalled() {
        val seen = java.util.concurrent.CopyOnWriteArrayList<String>()
        showView { context ->
            column(
                context,
                icon(context, "marked").also { it.rrImageUrl("https://example.com/icon.png") },
                icon(context, "plain"),
            )
        }
        val all =
            recorded(
                "views-icon-transform",
                RecordOptions {
                    transformImageUrlFn = { url, _ ->
                        seen += url
                        url
                    }
                },
            )
        assertEquals("https://example.com/icon.png", all.tagged("marked")["src"])
        assertNotNull(pictureOf(all.tagged("plain")))
        assertEquals(listOf("https://example.com/icon.png"), seen.toList())
    }

    @Test
    fun anAnimatedVectorIsDrawnOnceWhileItRuns() {
        var view: ImageView? = null
        val screen = showView { context -> column(context, icon(context, "animated", R.drawable.test_icon_animated).also { view = it }) }
        val animated = view!!.drawable as AnimatedVectorDrawable
        val walker = walker()

        fun src(): String = walk(walker).single { it.identifier == "animated" }.props?.get("src") as String
        val atRest = src()
        assertEquals(1, walker.pictures.draws)
        assertEquals(1, walker.pictures.encodes)
        assertEquals(setOf(0xFF0000), colorsOf(pictureOf(mapOf("src" to atRest))))
        // At rest it is drawn at every reading, as it may have run in between. It shows the same: no new PNG.
        assertSame(atRest, src())
        assertEquals(2, walker.pictures.draws)
        assertEquals(1, walker.pictures.encodes)

        rule.runOnUiThread { animated.start() }
        val running = src()
        repeat(5) {
            Thread.sleep(40)
            src()
        }
        // While it runs it is drawn once. A copy shows the values it started from.
        assertEquals(3, walker.pictures.draws)
        assertSame(atRest, running)
        var stopped = false
        waitFor("the animation to end", 3000) {
            rule.runOnUiThread { stopped = !animated.isRunning }
            stopped
        }
        drawn(screen)
        // Once it has stopped, it is drawn again, as it ended.
        val after = src()
        assertEquals(4, walker.pictures.draws)
        assertEquals(2, walker.pictures.encodes)
        assertEquals(setOf(0x0000FF), colorsOf(pictureOf(mapOf("src" to after))))
    }

    @Test
    fun whatItCosts() {
        // Twenty icons of different sizes: each is a picture of its own.
        val made =
            showView { context ->
                column(context, *Array(20) { icon(context, "size_$it", size = 16f + it) })
            }
        val walker = walker()
        val without = walker(RecordOptions { inlineIconSize = 0 })

        fun time(
            walker: TreeWalker,
            forget: Boolean,
            pngs: Boolean = true,
        ): Double {
            var took = 0.0
            rule.runOnUiThread {
                if (forget) walker.pictures.forget(pngs)
                val windows = WindowRoots.list()
                val start = System.nanoTime()
                walker.walk(windows, windows.first())
                took = (System.nanoTime() - start) / 1e6
            }
            return took
        }
        repeat(5) {
            time(walker, true)
            time(without, false)
        }
        val first = (0 until 20).map { time(walker, true) }.sorted()
        val cached = (0 until 20).map { time(walker, false) }.sorted()
        val none = (0 until 20).map { time(without, false) }.sorted()
        // Each drawn again, as a new drawable of an icon already seen would be: the PNGs are kept.
        val drawnOnly = (0 until 20).map { time(walker, true, pngs = false) }.sorted()
        val png = walk(walker).filter { it.identifier?.startsWith("size_") == true }.map { (it.props?.get("src") as String).length }
        Log.i(
            "rrmobile-measure",
            "icons: 20 icons of 16 to 35 dp; a reading that makes all 20 PNGs %.2f ms, that draws all 20 and finds their PNGs made %.2f ms, with them made %.2f ms, with inlineIconSize 0 %.2f ms (medians); data URLs %d to %d characters"
                .format(
                    first[10],
                    drawnOnly[10],
                    cached[10],
                    none[10],
                    png.minOrNull(),
                    png.maxOrNull(),
                ),
        )
        assertEquals(20, png.size)
        assertTrue(made.isLaidOut)
    }
}
