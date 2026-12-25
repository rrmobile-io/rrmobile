package io.rrmobile.android

import android.content.res.ColorStateList
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ColorFilter
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.PixelFormat
import android.graphics.PorterDuff
import android.graphics.PorterDuffColorFilter
import android.graphics.Shader
import android.graphics.drawable.ColorDrawable
import android.graphics.drawable.Drawable
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.InsetDrawable
import android.graphics.drawable.LayerDrawable
import android.graphics.drawable.RippleDrawable
import android.graphics.drawable.ShapeDrawable
import android.graphics.drawable.StateListDrawable
import android.graphics.drawable.shapes.OvalShape
import android.graphics.drawable.shapes.RectShape
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.google.android.material.button.MaterialButton
import io.rrmobile.android.test.R
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** Backgrounds, foregrounds and other drawables, read without pixels (feature spec 007, rules 10 to 14). */
@RunWith(AndroidJUnit4::class)
class ViewsDrawableTest : ViewsRecorderTest() {
    /** A drawable with drawing code of its own: a line and a circle. */
    private class Sketch : Drawable() {
        private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        var draws = 0

        override fun draw(canvas: Canvas) {
            draws++
            val bounds = bounds
            paint.style = Paint.Style.STROKE
            paint.strokeWidth = 4f
            paint.color = Color.RED
            canvas.drawLine(bounds.left.toFloat(), bounds.top.toFloat(), bounds.right.toFloat(), bounds.bottom.toFloat(), paint)
            paint.style = Paint.Style.FILL
            paint.color = Color.BLUE
            canvas.drawCircle(bounds.exactCenterX(), bounds.exactCenterY(), bounds.height() / 4f, paint)
        }

        override fun setAlpha(alpha: Int) {}

        override fun setColorFilter(colorFilter: ColorFilter?) {}

        @Deprecated("Deprecated in Java")
        override fun getOpacity(): Int = PixelFormat.TRANSLUCENT
    }

    private fun shape(
        color: Int,
        radius: Float = 0f,
    ): GradientDrawable =
        GradientDrawable().also {
            it.setColor(color)
            it.cornerRadius = radius
        }

    @Test
    fun plainBoxesAreStyle() {
        showView { context ->
            fun view(
                name: String,
                background: Drawable,
                width: Float = 80f,
                height: Float = 40f,
            ): View = box(context, name, 0, width, height).also { it.background = background }
            column(
                context,
                view("color", ColorDrawable(0x80FF0000.toInt())),
                // The acceptance check: a shape with a solid color, a corner radius and a stroke.
                view(
                    "shape",
                    shape(Color.rgb(0x33, 0x66, 0xCC), px(8f).toFloat()).also { it.setStroke(px(2f), Color.rgb(0x11, 0x22, 0x44)) },
                ),
                view(
                    "oval",
                    GradientDrawable().also {
                        it.shape = GradientDrawable.OVAL
                        it.setColor(Color.GREEN)
                    },
                    40f,
                    40f,
                ),
                view(
                    "corners",
                    shape(Color.CYAN).also {
                        val a = px(4f).toFloat()
                        val b = px(8f).toFloat()
                        val c = px(12f).toFloat()
                        it.cornerRadii = floatArrayOf(a, a, b, b, c, c, 0f, 0f)
                    },
                ),
                view(
                    "outline",
                    GradientDrawable().also {
                        it.cornerRadius = px(6f).toFloat()
                        it.setStroke(px(1f), Color.BLACK)
                    },
                ),
                view(
                    "linear",
                    GradientDrawable(GradientDrawable.Orientation.LEFT_RIGHT, intArrayOf(Color.RED, Color.BLUE)).also {
                        it.cornerRadius = px(4f).toFloat()
                    },
                ),
                view("diagonal", GradientDrawable(GradientDrawable.Orientation.TL_BR, intArrayOf(Color.RED, Color.GREEN, Color.BLUE))),
                view(
                    "radial",
                    GradientDrawable().also {
                        it.colors = intArrayOf(Color.WHITE, Color.BLACK)
                        it.gradientType = GradientDrawable.RADIAL_GRADIENT
                        it.gradientRadius = px(20f).toFloat()
                    },
                ),
                view("shape_drawable", ShapeDrawable(OvalShape()).also { it.paint.color = Color.MAGENTA }, 30f, 30f),
            )
        }
        val all = recorded("views-boxes")
        assertEquals(mapOf("backgroundColor" to "#ff000080"), all.tagged("color").style())

        val shape = all.tagged("shape").style()
        assertEquals("#3366cc", shape["backgroundColor"])
        assertEquals("#112244", shape["borderColor"])
        assertEquals(2f, shape.float("borderWidth"), 0.3f)
        // The radius of the outer edge: the shape's radius is the one of the middle of its outline.
        assertEquals(9f, shape.float("borderRadius"), 0.6f)
        assertNull(all.tagged("shape")["children"])

        assertEquals("#00ff00", all.tagged("oval").style()["backgroundColor"])
        assertEquals(20f, all.tagged("oval").style().float("borderRadius"), 0.3f)

        val corners = all.tagged("corners").style()["borderRadius"] as List<*>
        assertEquals(listOf(4f, 8f, 12f, 0f), corners.map { Math.round(it as Float).toFloat() })

        // An outline with nothing inside it.
        val outline = all.tagged("outline").style()
        assertNull(outline["backgroundColor"])
        assertEquals("#000000", outline["borderColor"])
        assertEquals(1f, outline.float("borderWidth"), 0.3f)

        val linear = all.tagged("linear").style()["backgroundGradient"] as Map<*, *>
        assertEquals("linear", linear["type"])
        assertEquals(listOf(0f, 0f), linear["from"])
        assertEquals(listOf(1f, 0f), linear["to"])
        assertEquals(listOf(mapOf("offset" to 0f, "color" to "#ff0000"), mapOf("offset" to 1f, "color" to "#0000ff")), linear["stops"])
        assertEquals(4f, all.tagged("linear").style().float("borderRadius"), 0.3f)
        assertNull(all.tagged("linear").style()["backgroundColor"])

        val diagonal = all.tagged("diagonal").style()["backgroundGradient"] as Map<*, *>
        assertEquals(listOf(0f, 0f), diagonal["from"])
        assertEquals(listOf(1f, 1f), diagonal["to"])
        assertEquals(listOf(0f, 0.5f, 1f), (diagonal["stops"] as List<*>).map { (it as Map<*, *>)["offset"] })

        val radial = all.tagged("radial").style()["backgroundGradient"] as Map<*, *>
        assertEquals("radial", radial["type"])
        assertEquals(listOf(0.5f, 0.5f), radial["center"])
        assertEquals(20f, (radial["radius"] as Number).toFloat(), 0.3f)

        assertEquals("#ff00ff", all.tagged("shape_drawable").style()["backgroundColor"])
        assertEquals(15f, all.tagged("shape_drawable").style().float("borderRadius"), 0.3f)
    }

    @Test
    fun drawablesMadeOfDrawablesAreReadPartByPart() {
        showView { context ->
            fun view(
                name: String,
                background: Drawable,
            ): View = box(context, name, 0, 80f, 40f).also { it.background = background }
            column(
                context,
                // A layer list: the first layer fills the view, the second sits inside it.
                view(
                    "layers",
                    LayerDrawable(arrayOf(ColorDrawable(Color.YELLOW), shape(Color.RED, px(4f).toFloat()))).also {
                        it.setLayerInset(1, px(4f), px(6f), px(8f), px(10f))
                    },
                ),
                view("inset", InsetDrawable(shape(Color.BLUE), px(6f))),
                // A state list shows one of its drawables.
                view(
                    "states",
                    StateListDrawable().also {
                        it.addState(intArrayOf(android.R.attr.state_pressed), ColorDrawable(Color.GREEN))
                        it.addState(intArrayOf(), ColorDrawable(Color.GRAY))
                    },
                ),
                // A ripple shows its content at rest. Its mask only shapes the ripple.
                view("ripple", RippleDrawable(ColorStateList.valueOf(Color.RED), ColorDrawable(Color.WHITE), ColorDrawable(Color.BLACK))),
                // A picture is never read for its pixels: as a background it is left out.
                view("picture", context.getDrawable(R.drawable.test_tinted)!!),
                view(
                    "picture_in_layers",
                    LayerDrawable(arrayOf(ColorDrawable(Color.LTGRAY), context.getDrawable(R.drawable.test_tinted)!!)),
                ),
            )
        }
        val all = recorded("views-parts")
        val layers = all.tagged("layers")
        assertEquals("#ffff00", layers.style()["backgroundColor"])
        val inner = children(layers).single()
        assertEquals("view", inner["type"])
        assertEquals("#ff0000", inner.style()["backgroundColor"])
        assertEquals(4f, inner.style().float("borderRadius"), 0.3f)
        assertEquals(listOf(4f, 6f, 68f, 24f), listOf("x", "y", "width", "height").map { Math.round(inner.float(it)).toFloat() })

        val inset = all.tagged("inset")
        assertNull(inset.style()["backgroundColor"])
        val inside = children(inset).single()
        assertEquals("#0000ff", inside.style()["backgroundColor"])
        assertEquals(listOf(6f, 6f, 68f, 28f), listOf("x", "y", "width", "height").map { Math.round(inside.float(it)).toFloat() })

        assertEquals("#888888", all.tagged("states").style()["backgroundColor"])
        assertEquals(mapOf("backgroundColor" to "#ffffff"), all.tagged("ripple").style())
        assertNull(all.tagged("ripple")["children"])

        val picture = all.tagged("picture")
        assertEquals("view", picture["type"])
        assertNull(picture["style"])
        assertNull(picture["children"])
        assertEquals(mapOf("backgroundColor" to "#cccccc"), all.tagged("picture_in_layers").style())
        assertNull(all.tagged("picture_in_layers")["children"])
    }

    @Test
    fun otherDrawablesAreDrawings() {
        val sketch = Sketch()
        val view =
            showView { context ->
                column(
                    context,
                    box(context, "sketch", 0, 60f, 40f).also { it.background = sketch },
                    // The drawing is behind what the view holds, and a foreground is over it.
                    FrameLayout(context).named("stack").also {
                        it.background = Sketch()
                        it.foreground = ColorDrawable(0x40000000)
                        it.addView(text(context, "on_sketch", "On a sketch"))
                    },
                    // A shape filled by a shader has nothing the recorder can read: a placeholder.
                    box(context, "shaded", 0, 60f, 20f).also {
                        it.background =
                            ShapeDrawable(RectShape()).also { shape ->
                                shape.paint.shader = LinearGradient(0f, 0f, 100f, 0f, Color.RED, Color.BLUE, Shader.TileMode.CLAMP)
                            }
                    },
                )
            }
        val all = recorded("views-drawings")
        // A view that shows only a drawing is that drawing, in the bounds of the drawable.
        val drawing = all.tagged("sketch")
        assertEquals("image", drawing["type"])
        assertEquals(60f, drawing.float("width"), 0.3f)
        val vector = drawing["vector"] as Map<*, *>
        assertEquals(60f, (vector["width"] as Number).toFloat(), 0.3f)
        assertEquals(40f, (vector["height"] as Number).toFloat(), 0.3f)
        val paths = paths(drawing)
        assertEquals(2, paths.size)
        assertEquals("#ff0000", paths[0]["stroke"])
        assertEquals("#0000ff", paths[1]["fill"])

        val stack = all.tagged("stack")
        assertEquals(listOf("image", "text", "view"), children(stack).map { it["type"] })
        assertEquals("#00000040", children(stack)[2].style()["backgroundColor"])
        assertEquals(stack.float("width"), children(stack)[2].float("width"), 0.3f)

        val shaded = all.tagged("shaded")
        assertEquals("placeholder", shaded["type"])
        assertEquals("drawing", shaded["label"])

        // Reading a drawable runs its drawing code, and changes nothing the app shows: the
        // screen is not drawn again because of it.
        settle()
        val draws = sketch.draws
        val mark = events.size
        RRMobile.takeFullSnapshot()
        waitFor("a full snapshot") { events.size > mark && events.last().type == 2 }
        settle()
        assertTrue(sketch.draws > draws)
        assertTrue(view.isLaidOut)
        assertEquals(emptyList<Throwable>(), errors.toList())
    }

    @Test
    fun tints() {
        showView { context ->
            column(
                context,
                // A tint of the platform's own.
                box(context, "tinted", 0, 60f, 20f).also {
                    it.background = shape(Color.WHITE)
                    it.backgroundTintList = ColorStateList.valueOf(Color.rgb(0, 0x99, 0x33))
                },
                // A color filter on the paint, as AppCompat and Material tint.
                box(context, "filtered", 0, 60f, 20f).also {
                    it.background =
                        ShapeDrawable(RectShape()).also { shape ->
                            shape.paint.color = 0x80FFFFFF.toInt()
                            shape.paint.colorFilter = PorterDuffColorFilter(Color.rgb(0xCC, 0x33, 0), PorterDuff.Mode.SRC_IN)
                        }
                },
                // A Material button draws its shape in the tint of its background, inside an inset.
                MaterialButton(context).named("button").also {
                    it.text = "Buy"
                    it.backgroundTintList = ColorStateList.valueOf(Color.rgb(0, 0x66, 0xAA))
                    it.layoutParams = ViewGroup.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT)
                },
            )
        }
        val all = recorded("views-tints")
        assertEquals("#009933", all.tagged("tinted").style()["backgroundColor"])
        assertEquals("#cc330080", all.tagged("filtered").style()["backgroundColor"])
        val button = all.tagged("button")
        assertEquals("view", button["type"])
        val parts = children(button)
        assertEquals(listOf("view", "text"), parts.map { it["type"] })
        assertEquals("#0066aa", parts[0].style()["backgroundColor"])
        assertTrue(parts[0].style().float("borderRadius") > 4f)
        assertTrue(parts[0].float("height") < button.float("height"))
        // The label is recorded as the button shows it.
        assertEquals("Buy", parts[1]["text"])
        assertFalse(events[1].toJson().contains("\"vector\""))
    }

    @Test
    fun theShadowFollowsTheOutline() {
        showView { context ->
            column(
                context,
                box(context, "card", 0, 80f, 40f).also {
                    it.background = shape(Color.WHITE, px(8f).toFloat())
                    it.elevation = px(4f).toFloat()
                },
                // The outline of an inset background is the shape inside it.
                box(context, "inset_card", 0, 80f, 40f).also {
                    it.background = InsetDrawable(shape(Color.WHITE, px(8f).toFloat()), px(6f))
                    it.elevation = px(4f).toFloat()
                },
            )
        }
        val all = recorded("views-shadow")
        val card = all.tagged("card").style()
        assertEquals(4f, card.float("elevation"), 0.3f)
        assertEquals(8f, card.float("borderRadius"), 0.3f)
        val inset = all.tagged("inset_card")
        assertNull(inset.style()["elevation"])
        assertEquals(4f, children(inset).single().style().float("elevation"), 0.3f)
    }
}
