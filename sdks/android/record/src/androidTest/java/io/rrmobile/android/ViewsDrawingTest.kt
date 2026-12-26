package io.rrmobile.android

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.drawable.ColorDrawable
import android.os.Debug
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import androidx.recyclerview.widget.DividerItemDecoration
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.RecyclerView
import androidx.test.ext.junit.runners.AndroidJUnit4
import io.rrmobile.android.internal.RecordingCanvas
import io.rrmobile.android.internal.drawing.PlatformPaths
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import java.util.concurrent.atomic.AtomicInteger

/** What a view draws in its own drawing code (feature spec 007, rules 29 and 34). */
@RunWith(AndroidJUnit4::class)
class ViewsDrawingTest : ViewsRecorderTest() {
    /** A view of the app's own that draws with [code], and counts who ran its drawing code. */
    private open class Drawn(
        context: Context,
        private val code: Drawn.(Canvas) -> Unit,
    ) : View(context) {
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)

        /** How often Android drew the view, and how often anything else ran its drawing code. */
        val frames = AtomicInteger()
        val readings = AtomicInteger()
        val invalidations = AtomicInteger()
        val canvases = HashSet<String>()

        override fun onDraw(canvas: Canvas) {
            if (canvas.isHardwareAccelerated) frames.incrementAndGet() else readings.incrementAndGet()
            canvases += canvas.javaClass.name
            code(canvas)
        }

        override fun invalidate() {
            invalidations.incrementAndGet()
            super.invalidate()
        }
    }

    /** A layout of the app's own that draws behind the views inside it. */
    private class DrawnLayout(
        context: Context,
    ) : FrameLayout(context) {
        private val paint = Paint().apply { color = Color.GREEN }

        override fun onDraw(canvas: Canvas) {
            canvas.drawRect(0f, 0f, width / 2f, height.toFloat(), paint)
        }
    }

    /** A subclass that leaves the drawing code to the class it extends. */
    private class Inherits(
        context: Context,
        code: Drawn.(Canvas) -> Unit,
    ) : Drawn(context, code)

    private fun <T : View> T.sized(
        width: Float,
        height: Float,
    ): T = apply { layoutParams = LinearLayout.LayoutParams(px(width), px(height)) }

    @Test
    fun whatAViewDrawsInCodeIsADrawing() {
        showView { context ->
            column(
                context,
                Drawn(context) { canvas ->
                    paint.color = Color.RED
                    paint.style = Paint.Style.FILL
                    canvas.drawRect(0f, 0f, width / 2f, height / 2f, paint)
                    paint.color = Color.BLUE
                    canvas.drawCircle(width / 2f, height / 2f, height / 4f, paint)
                    paint.style = Paint.Style.STROKE
                    paint.strokeWidth = 2f * resources.displayMetrics.density
                    canvas.drawLine(0f, height.toFloat(), width.toFloat(), 0f, paint)
                }.named("custom").sized(80f, 40f),
                Inherits(context) { canvas ->
                    paint.color = Color.BLACK
                    canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), paint)
                }.named("inherits").sized(20f, 20f),
                // A dot is drawn with the width of the line: round or square, by the line's ends.
                Drawn(context) { canvas ->
                    paint.color = Color.MAGENTA
                    paint.strokeWidth = 4f * resources.displayMetrics.density
                    paint.strokeCap = Paint.Cap.ROUND
                    canvas.drawPoint(width / 2f, height / 2f, paint)
                }.named("dot").sized(20f, 20f),
            )
        }
        val all = recorded("views-drawing")
        // A view that shows only its drawing is the image itself.
        val custom = all.tagged("custom")
        assertEquals("image", custom["type"])
        assertEquals(80f, custom.float("width"), 0.3f)
        assertEquals(40f, custom.float("height"), 0.3f)
        val vector = custom["vector"] as Map<*, *>
        assertEquals(custom.float("width"), (vector["width"] as Number).toFloat(), 0.1f)
        val drawn = paths(custom)
        assertEquals(listOf("#ff0000", "#0000ff", null), drawn.map { it["fill"] })
        assertEquals("#0000ff", drawn[2]["stroke"])
        assertEquals(2f, (drawn[2]["strokeWidth"] as Number).toFloat(), 0.1f)
        // The drawing is in points, in the view's box.
        assertTrue((drawn[0]["d"] as String).startsWith("M0 0"))
        assertEquals("#000000", paths(all.tagged("inherits")).single()["fill"])
        val dot = paths(all.tagged("dot")).single()
        assertEquals("#ff00ff", dot["fill"])
        assertNull(dot["stroke"])
    }

    @Test
    fun theDrawingIsBehindTheViewsInside() {
        showView { context ->
            column(
                context,
                DrawnLayout(context).named("layout").also {
                    // A layout draws nothing of its own unless it says it does.
                    it.setWillNotDraw(false)
                    it.addView(text(context, "inside", "Inside"))
                    it.layoutParams = LinearLayout.LayoutParams(px(100f), px(40f))
                },
                DrawnLayout(context).named("quiet").also {
                    it.addView(text(context, "inside_quiet", "Inside"))
                    it.layoutParams = LinearLayout.LayoutParams(px(100f), px(40f))
                },
                // With a background Android runs the drawing code of a layout all the same.
                DrawnLayout(context).named("backed").also {
                    it.background = ColorDrawable(Color.WHITE)
                    it.layoutParams = LinearLayout.LayoutParams(px(100f), px(40f))
                },
            )
        }
        val all = recorded("views-drawing-layout")
        val layout = all.tagged("layout")
        assertEquals("view", layout["type"])
        assertEquals(listOf("image", "text"), children(layout).map { it["type"] })
        val drawing = children(layout)[0]
        assertEquals("#00ff00", paths(drawing).single()["fill"])
        assertEquals(0f, drawing.float("x"), 0.1f)
        assertEquals(layout.float("width"), drawing.float("width"), 0.1f)
        // Android does not run the drawing code of a layout that draws nothing, and neither does the recorder.
        assertEquals("Inside", all.tagged("inside_quiet")["text"])
        val backed = all.tagged("backed")
        assertEquals("#ffffff", backed.style()["backgroundColor"])
        assertEquals("#00ff00", paths(children(backed).single()).single()["fill"])
        assertEquals(2, all.count { it["type"] == "image" })
    }

    @Test
    fun aDrawingFollowsTheView() {
        var color = Color.RED
        val view =
            showView { context ->
                column(
                    context,
                    Drawn(context) { canvas ->
                        paint.color = color
                        canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), paint)
                    }.named("custom").sized(40f, 40f),
                )
            }.getChildAt(0)
        val all = recorded("views-drawing-before")
        val id = all.tagged("custom")["id"]
        assertEquals("#ff0000", paths(all.tagged("custom")).single()["fill"])
        onUi(view) {
            color = Color.BLUE
            view.invalidate()
        }
        assertReplayMatches("views-drawing-changed")
        val now = latestSnapshot().tagged("custom")
        assertEquals(id, now["id"])
        assertEquals("#0000ff", paths(now).single()["fill"])
    }

    @Test
    fun readingDoesNotChangeWhenTheViewIsDrawn() {
        val view =
            showView { context ->
                column(
                    context,
                    Drawn(context) { canvas ->
                        paint.color = Color.RED
                        canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), paint)
                    }.named("custom").sized(40f, 40f),
                )
            }.getChildAt(0) as Drawn
        val frames = view.frames.get()
        val invalidations = view.invalidations.get()
        recorded("views-drawing-quiet")
        repeat(3) { again("views-drawing-quiet-again") }
        // The recorder ran the drawing code, into a canvas of its own that draws nothing.
        assertTrue(view.readings.get() >= 4)
        assertEquals(setOf(RecordingCanvas::class.java.name), view.canvases.filterNot { it.startsWith("android.") }.toSet())
        // Android drew the view no more often for it, and nobody asked it to.
        assertEquals(frames, view.frames.get())
        assertEquals(invalidations, view.invalidations.get())
        var dirty = true
        rule.runOnUiThread { dirty = view.isDirty }
        assertFalse(dirty)
    }

    @Test
    fun aViewThatAsksForAFrameWhenItIsReadIsNotReadForEver() {
        var color = Color.RED
        val view =
            showView { context ->
                column(
                    context,
                    // Drawing code that asks for another frame whenever it is not Android that runs it.
                    Drawn(context) { canvas ->
                        paint.color = color
                        canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), paint)
                        if (!canvas.isHardwareAccelerated) invalidate()
                    }.named("restless").sized(40f, 40f),
                )
            }.getChildAt(0) as Drawn
        val all = recorded("views-drawing-restless")
        assertEquals("#ff0000", paths(all.tagged("restless")).single()["fill"])
        // Left alone, the screen comes to rest: the recorder does not keep the view drawing.
        Thread.sleep(500)
        val readings = view.readings.get()
        val frames = view.frames.get()
        Thread.sleep(1000)
        assertEquals(readings, view.readings.get())
        assertEquals(frames, view.frames.get())
        // The view keeps its drawing in the recording.
        assertEquals("#ff0000", paths(again("views-drawing-restless-again").tagged("restless")).single()["fill"])

        // A change to the view is still found, and the screen comes to rest again.
        onUi(view) {
            color = Color.BLUE
            view.invalidate()
        }
        waitFor("the new color") {
            events.toList().any { it.type == 3 && it.data["source"] == 0 && it.toJson().contains("#0000ff") }
        }
        Thread.sleep(500)
        val rested = view.readings.get()
        Thread.sleep(1000)
        assertEquals(rested, view.readings.get())
        assertReplayMatches("views-drawing-restless-changed")
        assertEquals("#0000ff", paths(latestSnapshot().tagged("restless")).single()["fill"])
    }

    @Test
    fun theMostPathDataOfADrawingIsAnOption() {
        showView { context ->
            column(
                context,
                Drawn(context) { canvas ->
                    paint.color = Color.RED
                    canvas.drawRect(0f, 0f, 10f, 10f, paint)
                }.named("drawn").sized(80f, 20f),
            )
        }
        val path = paths(recorded("views-drawing-length").tagged("drawn")).single()["d"] as String

        startOver()
        val without = recorded("views-drawing-too-long", RecordOptions { maxDrawingLength = path.length - 1 }).tagged("drawn")
        assertEquals("placeholder", without["type"])
        assertEquals("drawing", without["label"])
        startOver()
        val with = recorded("views-drawing-long-enough", RecordOptions { maxDrawingLength = path.length }).tagged("drawn")
        assertEquals(path, paths(with).single()["d"])
    }

    @Test
    fun whatCannotBeReadIsLeftOut() {
        val picture = Bitmap.createBitmap(4, 4, Bitmap.Config.ARGB_8888)
        var fail = false
        val made =
            showView { context ->
                column(
                    context,
                    // A text and a picture drawn in code are not recorded: the shape beside them is.
                    Drawn(context) { canvas ->
                        paint.color = Color.RED
                        canvas.drawRect(0f, 0f, 10f, 10f, paint)
                        paint.textSize = 30f
                        canvas.drawText("Drawn secret", 0f, 30f, paint)
                        canvas.drawBitmap(picture, 0f, 0f, null)
                    }.named("mixed").sized(80f, 20f),
                    // Nothing left to record, and nothing else to show: a placeholder.
                    Drawn(context) { canvas ->
                        paint.textSize = 30f
                        canvas.drawText("Drawn secret", 0f, 30f, paint)
                    }.named("only_text").sized(80f, 20f),
                    // Drawing code that draws nothing is no drawing.
                    Drawn(context) { }.named("nothing").sized(80f, 20f),
                    // Drawing code that fails is skipped, and the view is recorded without it.
                    Drawn(context) { canvas ->
                        paint.color = Color.BLUE
                        canvas.drawRect(0f, 0f, 10f, 10f, paint)
                        if (fail && !canvas.isHardwareAccelerated) throw IllegalStateException("drawing code that fails")
                    }.named("fails").sized(80f, 20f).also { it.setBackgroundColor(Color.YELLOW) },
                    text(context, "after", "After"),
                )
            }
        fail = true
        val all = recorded("views-drawing-left-out")
        assertEquals("#ff0000", paths(all.tagged("mixed")).single()["fill"])
        assertFalse(events[1].toJson().contains("Drawn secret"))
        val placeholder = all.tagged("only_text")
        assertEquals("placeholder", placeholder["type"])
        assertEquals("drawing", placeholder["label"])
        assertEquals("view", all.tagged("nothing")["type"])
        assertEquals(emptyList<Map<*, *>>(), children(all.tagged("nothing")))
        val fails = all.tagged("fails")
        assertEquals("view", fails["type"])
        assertEquals("#ffff00", fails.style()["backgroundColor"])
        assertEquals(emptyList<Map<*, *>>(), children(fails))
        // The recording goes on, and the app is not told of a failure it did not cause.
        assertEquals(listOf("After"), flatten(all.tagged("after")).texts())
        assertEquals(emptyList<Throwable>(), errors.toList())
        // Drawing code that keeps failing is not run again.
        repeat(4) { again("views-drawing-left-out-again") }
        assertEquals(3, (made.getChildAt(3) as Drawn).readings.get())
    }

    @Test
    fun textViewsAndImageViewsAreReadByTheirContent() {
        class Label(
            context: Context,
        ) : TextView(context) {
            var readings = 0

            override fun onDraw(canvas: Canvas) {
                if (!canvas.isHardwareAccelerated) readings++
                super.onDraw(canvas)
            }
        }

        class Picture(
            context: Context,
        ) : ImageView(context) {
            var readings = 0

            override fun onDraw(canvas: Canvas) {
                if (!canvas.isHardwareAccelerated) readings++
                super.onDraw(canvas)
            }
        }
        val made =
            showView { context ->
                column(
                    context,
                    Label(context).named("label").also { it.text = "Label" },
                    Picture(context).named("picture").also {
                        it.setImageDrawable(ColorDrawable(Color.RED))
                        it.layoutParams = LinearLayout.LayoutParams(px(20f), px(20f))
                    },
                )
            }
        val all = recorded("views-drawing-content")
        assertEquals("Label", all.tagged("label")["text"])
        assertEquals(0, (made.getChildAt(0) as Label).readings)
        assertEquals(0, (made.getChildAt(1) as Picture).readings)
    }

    @Test
    fun theDividersOfAList() {
        class Rows : RecyclerView.Adapter<RecyclerView.ViewHolder>() {
            override fun getItemCount() = 3

            override fun onCreateViewHolder(
                parent: ViewGroup,
                viewType: Int,
            ): RecyclerView.ViewHolder {
                val row = TextView(parent.context)
                row.layoutParams = RecyclerView.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, px(30f))
                return object : RecyclerView.ViewHolder(row) {}
            }

            override fun onBindViewHolder(
                holder: RecyclerView.ViewHolder,
                position: Int,
            ) {
                (holder.itemView as TextView).text = "row $position"
            }
        }
        showView { context ->
            column(
                context,
                RecyclerView(context).named("list").also {
                    it.layoutManager = LinearLayoutManager(context)
                    it.adapter = Rows()
                    it.itemAnimator = null
                    it.addItemDecoration(
                        DividerItemDecoration(context, DividerItemDecoration.VERTICAL).also { divider ->
                            divider.setDrawable(Line(px(2f)))
                        },
                    )
                    it.layoutParams = LinearLayout.LayoutParams(px(160f), px(120f))
                },
            )
        }
        val all = recorded("views-drawing-dividers")
        val list = all.tagged("list")
        // The dividers are one drawing, behind the rows.
        assertEquals(listOf("image", "text", "text", "text"), children(list).map { it["type"] })
        val lines = paths(children(list)[0])
        assertEquals(3, lines.size)
        assertTrue(lines.all { it["fill"] == "#ff0000" })
    }

    /** A red line of a height of its own, as a list's divider. */
    private class Line(
        private val height: Int,
    ) : ColorDrawable(Color.RED) {
        override fun getIntrinsicHeight(): Int = height
    }

    @Test
    fun aVectorDrawnInCodeIsNotMadeIntoPixels() {
        // Android draws a vector drawable by making a bitmap of it, as large as the canvas shows
        // it. The recorder's canvas shows nothing, so there is no bitmap to make.
        val size = 2048
        val canvas = RecordingCanvas(PlatformPaths, longest = 10_000)
        var grown = 0L
        rule.runOnUiThread {
            val vector = themed().getDrawable(io.rrmobile.android.test.R.drawable.test_tinted)!!.mutate()
            vector.setBounds(0, 0, size, size)
            canvas.reset(1f, size, size, ofView = true)
            Runtime.getRuntime().gc()
            val before = Debug.getNativeHeapAllocatedSize()
            vector.draw(canvas)
            grown = Debug.getNativeHeapAllocatedSize() - before
        }
        // The bitmap would take four bytes for each of its pixels.
        assertTrue("the native heap grew by $grown bytes", grown < size * size)
    }
}
