package io.rrmobile.android

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ColorFilter
import android.graphics.Paint
import android.graphics.PixelFormat
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.ColorDrawable
import android.graphics.drawable.Drawable
import android.graphics.drawable.GradientDrawable
import android.view.ViewGroup
import android.widget.ImageView
import androidx.test.ext.junit.runners.AndroidJUnit4
import io.rrmobile.android.test.R
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith

/** An `ImageView` as an image (feature spec 007, rules 27 and 28). */
@RunWith(AndroidJUnit4::class)
class ViewsImageTest : ViewsRecorderTest() {
    /** A drawable that draws a small disc in its middle, [size] pixels wide and high. */
    private class Disc(
        private val size: Int,
    ) : Drawable() {
        private val paint = Paint(Paint.ANTI_ALIAS_FLAG).also { it.color = Color.RED }

        override fun draw(canvas: Canvas) = canvas.drawCircle(bounds.exactCenterX(), bounds.exactCenterY(), bounds.width() / 4f, paint)

        override fun getIntrinsicWidth(): Int = size

        override fun getIntrinsicHeight(): Int = size

        override fun setAlpha(alpha: Int) {}

        override fun setColorFilter(colorFilter: ColorFilter?) {}

        @Deprecated("Deprecated in Java")
        override fun getOpacity(): Int = PixelFormat.TRANSLUCENT
    }

    /** A picture the app made: twice as wide as it is high. Its pixels are the app's, and are never read. */
    private fun photo(context: Context): Drawable =
        BitmapDrawable(context.resources, Bitmap.createBitmap(px(200f), px(100f), Bitmap.Config.ARGB_8888))

    private fun image(
        context: Context,
        name: String,
        drawable: Drawable?,
        scale: ImageView.ScaleType,
        width: Float = 100f,
        height: Float = 100f,
    ): ImageView {
        val view = ImageView(context)
        view.scaleType = scale
        view.setImageDrawable(drawable)
        view.layoutParams = ViewGroup.LayoutParams(px(width), px(height))
        return view.named(name)
    }

    private fun Map<*, *>.box(): List<Float> = listOf("x", "y", "width", "height").map { Math.round(float(it)).toFloat() }

    @Test
    fun whereThePictureIsDrawn() {
        showView { context ->
            column(
                context,
                // The acceptance check: center crop, and the address the marker gives.
                image(context, "crop", photo(context), ImageView.ScaleType.CENTER_CROP, 80f, 60f).also {
                    it.rrImageUrl("https://example.com/a.png")
                },
                // The whole picture, as large as fits: a box in the middle of the view.
                image(context, "fit", photo(context), ImageView.ScaleType.FIT_CENTER),
                image(context, "stretch", photo(context), ImageView.ScaleType.FIT_XY).also {
                    it.setPadding(px(10f), px(5f), px(10f), px(5f))
                },
                // Its own size, in the middle. The view is smaller, so it shows part of it.
                image(context, "center", photo(context), ImageView.ScaleType.CENTER, 60f, 120f),
                image(context, "start", photo(context), ImageView.ScaleType.FIT_START).also { it.rrImageUrl("https://example.com/b.png") },
            )
        }
        val all = recorded("views-images")
        val crop = all.tagged("crop")
        assertEquals("image", crop["type"])
        assertEquals("https://example.com/a.png", crop["src"])
        assertEquals("cover", crop["fit"])
        assertEquals(listOf(80f, 60f), crop.box().drop(2))

        // A picture is an image with no address and no drawing, stretched to where it is drawn.
        val fit = all.tagged("fit")
        assertEquals("image", fit["type"])
        assertNull(fit["src"])
        assertNull(fit["vector"])
        assertEquals("fill", fit["fit"])
        assertEquals(
            listOf(0f, 25f, 100f, 50f),
            fit.box().mapIndexed { index, value -> if (index == 1) value - Math.round(crop.float("height")) else value },
        )

        val stretch = all.tagged("stretch")
        assertEquals("fill", stretch["fit"])
        assertEquals(listOf(10f, 80f, 90f), listOf(stretch.box()[0], stretch.box()[2], stretch.box()[3]))

        // The part of the picture the view shows.
        val center = all.tagged("center")
        assertEquals("cover", center["fit"])
        assertEquals(listOf(0f, 60f, 100f), listOf(center.box()[0], center.box()[2], center.box()[3]))

        val start = all.tagged("start")
        assertEquals("https://example.com/b.png", start["src"])
        assertEquals("fill", start["fit"])
        assertEquals(listOf(100f, 50f), start.box().drop(2))
    }

    @Test
    fun whatAnImageViewShows() {
        var pending: ImageView? = null
        val screen =
            showView { context ->
                column(
                    context,
                    // The acceptance check: a vector drawable is a picture. Android gives no path of it.
                    image(context, "vector", context.getDrawable(R.drawable.test_tinted), ImageView.ScaleType.FIT_CENTER, 48f, 48f),
                    // A drawable that draws shapes is a drawing, as large as the view draws it.
                    image(context, "disc", Disc(px(24f)), ImageView.ScaleType.FIT_CENTER, 48f, 48f),
                    // A plain shape is a view with its style.
                    image(
                        context,
                        "shape",
                        GradientDrawable().also {
                            it.setColor(Color.BLUE)
                            it.cornerRadius = px(6f).toFloat()
                        },
                        ImageView.ScaleType.FIT_XY,
                        48f,
                        24f,
                    ),
                    // An image view with a background shows two things: a view that holds both.
                    image(context, "framed", photo(context), ImageView.ScaleType.FIT_CENTER, 60f, 60f).also {
                        it.background = ColorDrawable(Color.BLACK)
                    },
                    // The marker before the picture has arrived: the image is known by its address.
                    image(context, "pending", null, ImageView.ScaleType.CENTER_CROP, 40f, 40f).also {
                        it.rrImageUrl("https://example.com/later.png")
                        pending = it
                    },
                    image(context, "nothing", null, ImageView.ScaleType.FIT_CENTER, 40f, 40f),
                )
            }
        val all = recorded("views-image-content")
        val vector = all.tagged("vector")
        assertEquals("image", vector["type"])
        assertNull(vector["src"])
        assertNull(vector["vector"])
        assertEquals(listOf(48f, 48f), vector.box().drop(2))

        val disc = all.tagged("disc")
        assertEquals("image", disc["type"])
        assertEquals(listOf(48f, 48f), disc.box().drop(2))
        assertEquals("#ff0000", paths(disc).single()["fill"])
        // The drawing has the drawable's own size. The image stretches it to its box.
        assertEquals(24f, ((disc["vector"] as Map<*, *>)["width"] as Number).toFloat(), 0.3f)
        assertEquals("fill", disc["fit"])

        val shape = all.tagged("shape")
        assertEquals("view", shape["type"])
        assertEquals("#0000ff", shape.style()["backgroundColor"])
        assertEquals(6f, shape.style().float("borderRadius"), 0.3f)

        val framed = all.tagged("framed")
        assertEquals("view", framed["type"])
        assertEquals("#000000", framed.style()["backgroundColor"])
        assertEquals(listOf(0f, 15f, 60f, 30f), children(framed).single().box())
        assertEquals("image", children(framed).single()["type"])

        val waiting = all.tagged("pending")
        assertEquals("https://example.com/later.png", waiting["src"])
        assertEquals("cover", waiting["fit"])
        assertEquals(listOf(40f, 40f), waiting.box().drop(2))
        // An image view that shows nothing is a view that shows nothing.
        assertEquals("view", all.tagged("nothing")["type"])

        // Taking the marker off: the image has no address any more.
        onUi(screen) { pending!!.rrImageUrl(null) }
        val after = again("views-image-unmarked")
        assertEquals("view", after.tagged("pending")["type"])
        assertFalse(events.last().toJson().contains("later.png"))
    }
}
