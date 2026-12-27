package io.rrmobile.android

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.os.Build
import android.view.View
import android.view.ViewGroup
import android.widget.LinearLayout
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.BV.LinearGradient.LinearGradientView
import com.horcrux.svg.ClipPathView
import com.horcrux.svg.PathView
import com.horcrux.svg.SvgView
import com.horcrux.svg.TSpanView
import com.horcrux.svg.UseView
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNotSame
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import expo.modules.lineargradient.LinearGradientView as ExpoGradientView

/**
 * The views of libraries that React Native apps draw with (feature spec 010, rules 29 to 33), as
 * stand-ins of the same class names: the tests have none of the libraries, and neither has the recorder.
 */
@RunWith(AndroidJUnit4::class)
class ReactLibrariesTest : ViewsRecorderTest() {
    private fun paint(color: Int) = Paint().also { it.color = color }

    private fun svg(
        context: Context,
        name: String,
        shapes: (Canvas) -> Unit,
    ): SvgView = SvgView(context, shapes).named(name).also { it.layoutParams = LinearLayout.LayoutParams(px(24f), px(24f)) }

    private fun shapes(wireframe: Map<*, *>): List<Map<*, *>> {
        val out = ArrayList<Map<*, *>>()

        fun walk(node: Map<*, *>) {
            if (node["type"] == "path") out.add(node)
            (node["children"] as? List<*>)?.forEach { walk(it as Map<*, *>) }
        }
        (wireframe["vector"] as? Map<*, *>)?.let(::walk)
        return out
    }

    @Test
    fun anSvgIsRecordedAsItsShapesAndReadOnceForEachTimeTheLibraryDrawsIt() {
        var color = 0xFF336699.toInt()
        lateinit var svg: SvgView
        val screen =
            showView { context ->
                svg =
                    svg(context, "svg") { canvas ->
                        canvas.save()
                        canvas.scale(2f, 2f)
                        canvas.drawCircle(4f, 4f, 3f, paint(color))
                        canvas.restore()
                        canvas.drawLine(0f, 0f, 9f, 9f, paint(Color.RED).also { it.style = Paint.Style.STROKE })
                    }
                column(context, svg, box(context, "box", Color.GREEN))
            }
        val drawing = recorded("react-native-svg").tagged("svg")
        assertEquals("image", drawing["type"])
        assertEquals(2, shapes(drawing).size)
        assertTrue(shapes(drawing)[0]["fill"].toString().startsWith("#336699", ignoreCase = true))
        // The library's own canvas is where it was: the library asks it for its size.
        val canvas = svg.canvas
        val runs = svg.runs
        onUi(screen) { screen.getChildAt(1).setBackgroundColor(Color.BLUE) }
        assertEquals(2, shapes(again("react-native-svg-same").tagged("svg")).size)
        assertEquals("the shapes are not run again", runs, svg.runs)
        assertSame(canvas, svg.canvas)
        color = 0xFFAA0000.toInt()
        onUi(screen) { svg.change() }
        assertTrue(shapes(again("react-native-svg-changed").tagged("svg"))[0]["fill"].toString().startsWith("#aa0000", ignoreCase = true))
        assertNotSame(canvas, svg.canvas)
    }

    @Test
    fun theLettersOfAnSvgAreNeverRecordedAsShapes() {
        lateinit var used: TSpanView
        showView { context ->
            val labelled = svg(context, "labelled") { it.drawRect(0f, 0f, 20f, 20f, paint(Color.BLUE)) }
            labelled.addView(TSpanView(context))
            // A text the library makes anew while it draws: which path is its letters is not known.
            used = TSpanView(context)
            val again =
                svg(context, "again") {
                    used.forget()
                    it.drawRect(0f, 0f, 20f, 20f, paint(Color.BLUE))
                }
            again.addView(used)
            column(context, labelled, again)
        }
        val all = recorded("react-native-svg-text")
        assertEquals(1, shapes(all.tagged("labelled")).size)
        assertEquals("placeholder", all.tagged("again")["type"])
        assertNull(all.tagged("again")["vector"])
    }

    @Test
    fun anSvgCutToLettersStaysAPlaceholder() {
        showView { context ->
            fun cut(
                name: String,
                clip: View,
                vararg others: View,
            ): SvgView {
                val svg =
                    svg(context, name) {
                        it.clipPath(Path().apply { addRect(2f, 2f, 8f, 8f, Path.Direction.CW) })
                        it.drawRect(0f, 0f, 20f, 20f, paint(Color.BLUE))
                    }
                svg.addView(ClipPathView(context).also { it.addView(clip) })
                others.forEach(svg::addView)
                return svg
            }
            column(
                context,
                cut("letters", TSpanView(context)),
                cut("used", UseView(context), TSpanView(context)),
                cut("shape", View(context), TSpanView(context)),
            )
        }
        val all = recorded("react-native-svg-clip")
        for (name in listOf("letters", "used")) {
            assertEquals(name, "placeholder", all.tagged(name)["type"])
            assertNull(name, all.tagged(name)["vector"])
        }
        assertEquals(1, shapes(all.tagged("shape")).size)
    }

    @Test
    fun anSvgWithABlockedShapeHasNoShapes() {
        lateinit var shape: View
        val screen =
            showView { context ->
                val svg = svg(context, "svg") { it.drawRect(0f, 0f, 20f, 20f, paint(Color.BLUE)) }
                svg.addView(PathView(context).also { it.tag = "rr-block" })
                // Blocked only after its drawing was read once, with nothing drawn anew.
                val later = svg(context, "later") { it.drawRect(0f, 0f, 20f, 20f, paint(Color.BLUE)) }
                later.addView(PathView(context).also { shape = it })
                column(context, svg, later)
            }

        fun assertBlocked(svg: Map<*, *>) {
            assertTrue(shapes(svg).isEmpty())
            val inside = (svg["children"] as List<*>).map { it as Map<*, *> }
            assertEquals(listOf("blocked"), inside.map { it["label"] })
            assertTrue(inside.all { shapes(it).isEmpty() })
        }
        val before = recorded("react-native-svg-blocked")
        assertBlocked(before.tagged("svg"))
        assertEquals(2, shapes(before.tagged("later")).size)
        onUi(screen) { shape.tag = "rr-block" }
        assertBlocked(again("react-native-svg-blocked-later").tagged("later"))
    }

    @Test
    fun aShapeWithAGradientHasItsFirstColor() {
        showView { context ->
            val shaded = svg(context, "shaded") { it.drawRect(0f, 0f, 9f, 9f, paint(Color.WHITE)) }
            shaded.addView(PathView(context))
            column(context, shaded)
        }
        val fills = shapes(recorded("react-native-svg-gradient").tagged("shaded")).map { it["fill"].toString().lowercase() }
        assertEquals(2, fills.size)
        assertTrue(fills[1].startsWith("#ff6600"))
        // Where Android lets the shader be read, the color is the shader's own.
        if (Build.VERSION.SDK_INT >= 29) assertEquals("#ff660080", fills[1])
    }

    @Test
    fun anSvgWithAMaskStaysAPlaceholder() {
        showView { context ->
            val masked =
                svg(context, "masked") { canvas ->
                    canvas.saveLayer(null, null)
                    canvas.drawRect(0f, 0f, 20f, 20f, paint(Color.BLUE))
                    canvas.saveLayer(null, Paint().also { it.xfermode = PorterDuffXfermode(PorterDuff.Mode.DST_IN) })
                    canvas.drawRect(0f, 0f, 10f, 10f, paint(Color.WHITE))
                    canvas.restore()
                    canvas.restore()
                }
            val broken = svg(context, "broken") { canvas -> if (canvas.javaClass != Canvas::class.java) error("no") }
            column(context, masked, broken)
        }
        val all = recorded("react-native-svg-mask")
        for (name in listOf("masked", "broken")) {
            assertEquals(name, "placeholder", all.tagged(name)["type"])
            assertEquals(name, "drawing", all.tagged(name)["label"])
        }
    }

    @Test
    fun aGradientOfALibraryIsAViewWithThatGradient() {
        val colors = intArrayOf(0x00000000, 0xCC000000.toInt())
        showView { context ->
            val size = ViewGroup.LayoutParams(px(200f), px(100f))
            val plain = LinearGradientView(context, colors, floatArrayOf(0.25f, 1f), mBorderRadii = FloatArray(8) { 12f * density })
            val angled = LinearGradientView(context, colors, null, mAngle = 90f, mUseAngle = true)
            val broken = LinearGradientView(context, colors, floatArrayOf(1f))
            val expo = ExpoGradientView(context, colors)
            val views = listOf(plain.named("plain"), angled.named("angled"), broken.named("broken"), expo.named("expo"))
            column(context, *views.onEach { it.layoutParams = size }.toTypedArray())
        }
        val all = recorded("react-native-gradient")

        fun gradient(name: String): Map<*, *> = (all.tagged(name)["style"] as Map<*, *>)["backgroundGradient"] as Map<*, *>

        fun radius(name: String) = ((all.tagged(name)["style"] as Map<*, *>)["borderRadius"] as Number).toFloat()

        fun numbers(value: Any?): List<Float> = (value as List<*>).map { (it as Number).toFloat() }
        val plain = gradient("plain")
        assertEquals("linear", plain["type"])
        assertEquals(listOf(0f, 0f), numbers(plain["from"]))
        assertEquals(listOf(1f, 0.5f), numbers(plain["to"]))
        val stops = (plain["stops"] as List<*>).map { it as Map<*, *> }
        assertEquals(0.25f, (stops[0]["offset"] as Number).toFloat())
        assertTrue(stops[1]["color"].toString().endsWith("cc", ignoreCase = true))
        assertEquals(12f, radius("plain"))
        // 90 degrees runs from left to right.
        assertEquals(listOf(0f, 0.5f), numbers(gradient("angled")["from"]))
        assertEquals(listOf(1f, 0.5f), numbers(gradient("angled")["to"]))
        assertEquals(listOf(0.5f, 1f), numbers(gradient("expo")["to"]))
        // What cannot be read is read as any drawing is.
        assertNull((all.tagged("broken")["style"] as? Map<*, *>)?.get("backgroundGradient"))
        assertNotNull(all.tagged("broken"))
    }
}
