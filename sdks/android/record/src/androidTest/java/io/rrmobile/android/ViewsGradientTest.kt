package io.rrmobile.android

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapShader
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ComposeShader
import android.graphics.LinearGradient
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.RadialGradient
import android.graphics.Shader
import android.graphics.SweepGradient
import android.graphics.drawable.ShapeDrawable
import android.graphics.drawable.shapes.RectShape
import android.os.Build
import android.text.SpannableString
import android.text.Spanned
import android.text.TextPaint
import android.text.style.CharacterStyle
import android.util.TypedValue
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.test.ext.junit.runners.AndroidJUnit4
import io.rrmobile.android.internal.PaintGradients
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * A gradient that a paint's shader draws, on the letters of a text and in a view's drawing code
 * (feature spec 007, rules 11, 16, 29 and 43). Android lets an app read a shader's colors up to
 * Android 9 only: from Android 10 on, what the shader fills is recorded as it would be with no
 * gradient, quietly.
 */
@RunWith(AndroidJUnit4::class)
class ViewsGradientTest : ViewsRecorderTest() {
    /** Whether this Android lets the recorder read a shader's colors. */
    private val readable = Build.VERSION.SDK_INT < 29

    /** The shaders to give each text once it is laid out, by the text's name. */
    private val shaders = LinkedHashMap<TextView, (TextView) -> Shader>()

    private fun lettered(
        context: Context,
        name: String,
        shader: (TextView) -> Shader,
    ): TextView =
        text(context, name, "Gradient letters").also {
            it.setTextColor(INK)
            it.setTextSize(TypedValue.COMPLEX_UNIT_PX, 20f * density)
            it.layoutParams = ViewGroup.LayoutParams(px(240f), ViewGroup.LayoutParams.WRAP_CONTENT)
            shaders[it] = shader
        }

    /** The view's paint draws the letters: a shader on it fills them. */
    private fun shade(screen: View) =
        onUi(screen) {
            for ((view, shader) in shaders) {
                view.paint.shader = shader(view)
                view.invalidate()
            }
        }

    private fun stops(gradient: Map<*, *>): List<Pair<Float, Any?>> =
        (gradient["stops"] as List<*>).map { stop -> (stop as Map<*, *>).let { (it["offset"] as Number).toFloat() to it["color"] } }

    private fun pair(value: Any?): List<Float> = (value as List<*>).map { (it as Number).toFloat() }

    @Test
    fun aLinearAndARadialGradientOnAText() {
        val screen =
            showView { context ->
                column(
                    context,
                    lettered(context, "linear") { view ->
                        LinearGradient(
                            0f,
                            0f,
                            view.paint.measureText(view.text.toString()),
                            0f,
                            intArrayOf(Color.RED, Color.GREEN, Color.BLUE),
                            floatArrayOf(0f, 0.25f, 1f),
                            Shader.TileMode.CLAMP,
                        )
                    },
                    lettered(context, "two_colors") { view ->
                        // From the top to the bottom of the letters' box.
                        LinearGradient(0f, 0f, 0f, view.layout.height.toFloat(), Color.RED, Color.BLUE, Shader.TileMode.CLAMP)
                    },
                    lettered(context, "radial") { view ->
                        RadialGradient(
                            view.layout.width / 2f,
                            view.layout.height / 2f,
                            40f * density,
                            Color.YELLOW,
                            Color.BLUE,
                            Shader.TileMode.CLAMP,
                        )
                    },
                    lettered(context, "moved") {
                        // A matrix of the shader's own moves it.
                        LinearGradient(0f, 0f, 100f, 0f, Color.RED, Color.BLUE, Shader.TileMode.CLAMP).also { shader ->
                            shader.setLocalMatrix(Matrix().also { m -> m.setTranslate(50f, 0f) })
                        }
                    },
                    // A span that fills its letters with a gradient of its own has its first color.
                    text(
                        context,
                        "span",
                        SpannableString("Plain and shaded").also {
                            it.setSpan(ShadedSpan(), 10, 16, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
                        },
                    ).also { it.setTextColor(INK) },
                )
            }
        shade(screen)
        val all = recorded("views-gradient-text")

        fun style(name: String) = all.tagged(name).style()
        if (!readable) {
            // Android keeps the colors to itself: each text is in its own color, as with no gradient.
            for (name in listOf("linear", "two_colors", "radial", "moved")) {
                assertEquals(name, "#123456", style(name)["color"])
                assertNull(name, style(name)["colorGradient"])
            }
            assertNull(all.tagged("span")["spans"])
            return
        }
        val linear = style("linear")["colorGradient"] as Map<*, *>
        assertNull(style("linear")["color"])
        assertEquals("linear", linear["type"])
        assertEquals(listOf(0f to "#ff0000", 0.25f to "#00ff00", 1f to "#0000ff"), stops(linear))
        assertEquals(listOf(0f, 0f), pair(linear["from"]))
        // The letters end before the box does: the gradient ends there too.
        val to = pair(linear["to"])
        assertTrue("$to", to[0] in 0.2f..0.99f)
        assertEquals(0f, to[1], 0.001f)

        val down = style("two_colors")["colorGradient"] as Map<*, *>
        assertEquals(listOf(0f to "#ff0000", 1f to "#0000ff"), stops(down))
        assertEquals(listOf(0f, 0f), pair(down["from"]))
        assertEquals(listOf(0f, 1f), pair(down["to"]).map { Math.round(it * 100f) / 100f })

        val radial = style("radial")["colorGradient"] as Map<*, *>
        assertEquals("radial", radial["type"])
        assertEquals(listOf(0.5f, 0.5f), pair(radial["center"]).map { Math.round(it * 100f) / 100f })
        assertEquals(40f, (radial["radius"] as Number).toFloat(), 0.2f)

        val moved = style("moved")["colorGradient"] as Map<*, *>
        val box = all.tagged("moved").float("width") * density
        assertEquals(50f / box, pair(moved["from"])[0], 0.01f)
        assertEquals(150f / box, pair(moved["to"])[0], 0.01f)

        val span = (all.tagged("span")["spans"] as List<*>).single() as Map<*, *>
        assertEquals("#ff0000", (span["style"] as Map<*, *>)["color"])
    }

    @Test
    fun aShaderThatCannotBeReadFallsBackQuietly() {
        val bitmap = Bitmap.createBitmap(4, 4, Bitmap.Config.ARGB_8888)
        val screen =
            showView { context ->
                column(
                    context,
                    lettered(context, "bitmap") { BitmapShader(bitmap, Shader.TileMode.REPEAT, Shader.TileMode.REPEAT) },
                    lettered(context, "composed") {
                        ComposeShader(
                            LinearGradient(0f, 0f, 10f, 0f, Color.RED, Color.BLUE, Shader.TileMode.CLAMP),
                            LinearGradient(0f, 0f, 0f, 10f, Color.RED, Color.BLUE, Shader.TileMode.CLAMP),
                            PorterDuff.Mode.MULTIPLY,
                        )
                    },
                    // A gradient that sweeps around a point has no place in the format, and is not read.
                    lettered(context, "sweep") { SweepGradient(10f, 10f, Color.RED, Color.BLUE) },
                )
            }
        shade(screen)
        // recorded() checks that nothing was reported.
        val all = recorded("views-gradient-unread")
        for (name in listOf("bitmap", "composed", "sweep")) {
            val text = all.tagged(name)
            assertEquals(name, "Gradient letters", text["text"])
            assertEquals(name, "#123456", text.style()["color"])
            assertNull(name, text.style()["colorGradient"])
        }
        // A shader of another kind is never read, and a gradient's colors only where Android lets them be.
        rule.runOnUiThread {
            assertNull(PaintGradients.of(BitmapShader(bitmap, Shader.TileMode.CLAMP, Shader.TileMode.CLAMP)))
            assertNull(PaintGradients.of(SweepGradient(0f, 0f, Color.RED, Color.BLUE)))
            val gradient = PaintGradients.of(LinearGradient(0f, 0f, 10f, 0f, Color.RED, Color.BLUE, Shader.TileMode.CLAMP))
            if (readable) assertNotNull(gradient) else assertNull(gradient)
            // Asked again, the answer is the same: the fields are looked up once.
            assertEquals(
                gradient == null,
                PaintGradients.of(RadialGradient(5f, 5f, 5f, Color.RED, Color.BLUE, Shader.TileMode.CLAMP)) == null,
            )
        }
    }

    @Test
    fun aGradientInAViewsDrawing() {
        showView { context ->
            column(
                context,
                Chart(context).named("chart").also { it.layoutParams = ViewGroup.LayoutParams(px(100f), px(60f)) },
                View(context).named("shape").also {
                    // A shape drawable that is not a GradientDrawable says nothing of its shader.
                    it.background =
                        ShapeDrawable(RectShape()).also { shape ->
                            shape.paint.shader = LinearGradient(0f, 0f, px(80f).toFloat(), 0f, Color.RED, Color.BLUE, Shader.TileMode.CLAMP)
                        }
                    it.layoutParams = ViewGroup.LayoutParams(px(80f), px(40f))
                },
            )
        }
        val all = recorded("views-gradient-drawing")
        val fills = paths(all.tagged("chart")).map { it["fill"] }
        val shape = all.tagged("shape")
        if (readable) {
            // A path filled with a gradient has the gradient's first color, beside the one in a plain color.
            assertEquals(listOf("#ff0000", "#00ff00", "#ffff00"), fills)
            val gradient = shape.style()["backgroundGradient"] as Map<*, *>
            assertEquals(listOf(0f to "#ff0000", 1f to "#0000ff"), stops(gradient))
            assertEquals(listOf(0f, 0f), pair(gradient["from"]))
            assertEquals(listOf(1f, 0f), pair(gradient["to"]))
        } else {
            // The shapes whose shader cannot be read are left out. The rest of the drawing stays.
            assertEquals(listOf("#00ff00"), fills)
            assertFalse(shape.style().containsKey("backgroundGradient"))
            assertFalse(shape.style().containsKey("backgroundColor"))
        }
    }

    /** A view that draws a bar in a gradient, a dot in a plain color and a circle in a radial gradient. */
    private class Chart(
        context: Context,
    ) : View(context) {
        private val paint = Paint(Paint.ANTI_ALIAS_FLAG)

        override fun onDraw(canvas: Canvas) {
            paint.shader = LinearGradient(0f, 0f, width.toFloat(), 0f, Color.RED, Color.BLUE, Shader.TileMode.CLAMP)
            canvas.drawRect(0f, 0f, width / 2f, height.toFloat(), paint)
            paint.shader = null
            paint.color = Color.GREEN
            canvas.drawRect(width / 2f, 0f, width.toFloat(), height / 2f, paint)
            paint.shader = RadialGradient(width * 0.75f, height * 0.75f, height / 4f, Color.YELLOW, Color.BLUE, Shader.TileMode.CLAMP)
            canvas.drawCircle(width * 0.75f, height * 0.75f, height / 4f, paint)
            paint.shader = null
        }
    }

    /** Fills its letters with a gradient from red to blue. */
    private class ShadedSpan : CharacterStyle() {
        override fun updateDrawState(paint: TextPaint) {
            paint.shader = LinearGradient(0f, 0f, 100f, 0f, Color.RED, Color.BLUE, Shader.TileMode.CLAMP)
        }
    }

    private companion object {
        val INK = Color.rgb(0x12, 0x34, 0x56)
    }
}
