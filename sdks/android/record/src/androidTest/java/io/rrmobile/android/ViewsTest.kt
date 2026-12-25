package io.rrmobile.android

import android.app.Dialog
import android.content.Context
import android.graphics.Color
import android.graphics.Outline
import android.graphics.Rect
import android.os.Build
import android.view.View
import android.view.ViewGroup
import android.view.ViewOutlineProvider
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import androidx.test.ext.junit.runners.AndroidJUnit4
import io.rrmobile.android.test.R
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** The walk of Android views (feature spec 007, rules 1 to 9), on real views. */
@RunWith(AndroidJUnit4::class)
class ViewsTest : ViewsRecorderTest() {
    /** Draws its children from the last to the first. */
    private class Reversed(
        context: Context,
    ) : FrameLayout(context) {
        init {
            isChildrenDrawingOrderEnabled = true
        }

        override fun getChildDrawingOrder(
            childCount: Int,
            drawingPosition: Int,
        ): Int = childCount - 1 - drawingPosition
    }

    @Test
    fun aLayoutWithALabelAndAButton() {
        showLayout(R.layout.views_basic)
        val all = recorded("views-layout")
        // Every window is recorded from its root view (rule 1), and the root of a window is always a view.
        val root = events[1].data["node"] as Map<*, *>
        assertEquals("root", root["type"])
        assertEquals(listOf("view"), children(root).map { it["type"] })

        // The layout is a view that holds what is inside it.
        val form = all.tagged("form")
        assertEquals("view", form["type"])
        // A view that shows only letters is a text, with the view's identifier.
        val title = all.tagged("title")
        assertEquals("text", title["type"])
        assertEquals("Hello views", title["text"])
        assertEquals("#112233", title.style()["color"])
        assertEquals(20f, title.style().float("fontSize"), 1f)
        assertEquals(16f, title.float("x"), 0.3f)
        assertEquals(16f, title.float("y"), 0.3f)
        assertEquals(form["id"], all.holderOf(title)["id"])

        // A button with a shape for a background is a view with that style, and holds its text.
        val go = all.tagged("go")
        assertEquals("view", go["type"])
        assertEquals("#3366cc", go.style()["backgroundColor"])
        assertEquals("#112244", go.style()["borderColor"])
        assertEquals(2f, go.style().float("borderWidth"), 0.3f)
        assertEquals(9f, go.style().float("borderRadius"), 0.6f)
        assertEquals(48f, go.float("height"), 0.3f)
        val label = children(go).single()
        assertEquals("text", label["type"])
        assertEquals("Go", label["text"])
        assertEquals("#ffffff", label.style()["color"])
        assertNull(label["identifier"])

        // An ID is unique across the tree.
        assertEquals(all.size, all.map { it["id"] }.toSet().size)
    }

    @Test
    fun viewsThatDoNotShowAreLeftOut() {
        showView { context ->
            column(
                context,
                text(context, "shown", "Shown"),
                text(context, "gone", "Gone").also { it.visibility = View.GONE },
                text(context, "invisible", "Invisible").also { it.visibility = View.INVISIBLE },
                text(context, "clear", "Clear").also { it.alpha = 0f },
                text(context, "flat", "Flat").also { it.layoutParams = ViewGroup.LayoutParams(px(40f), 0) },
                // Everything inside a view that does not show is left out with it.
                FrameLayout(context).also {
                    it.visibility = View.INVISIBLE
                    it.addView(text(context, "inside", "Inside"))
                },
            )
        }
        val all = recorded("views-visibility")
        assertEquals(listOf("Shown"), all.texts())
        assertEquals(listOf("screen", "shown"), all.mapNotNull { it["identifier"] })
    }

    @Test
    fun childrenAreInTheOrderTheyAreDrawn() {
        showView { context ->
            column(
                context,
                // A child that is raised is drawn after the ones that are not.
                FrameLayout(context).named("raised").also {
                    it.addView(box(context, "a", Color.RED))
                    it.addView(box(context, "b", Color.GREEN).also { b -> b.translationZ = px(8f).toFloat() })
                    it.addView(box(context, "c", Color.BLUE))
                },
                // A view can draw its children in an order of its own.
                Reversed(context).named("reversed").also {
                    it.addView(box(context, "x", Color.RED))
                    it.addView(box(context, "y", Color.GREEN))
                    it.addView(box(context, "z", Color.BLUE))
                },
            )
        }
        val all = recorded("views-order")
        assertEquals(listOf("a", "c", "b"), children(all.tagged("raised")).map { it["identifier"] })
        // Android says which child it draws at each place from Android 10 on.
        val expected = if (Build.VERSION.SDK_INT >= 29) listOf("z", "y", "x") else listOf("x", "y", "z")
        assertEquals(expected, children(all.tagged("reversed")).map { it["identifier"] })
    }

    @Test
    fun movedTurnedFadedAndRaised() {
        showView { context ->
            column(
                context,
                box(context, "moved", Color.RED).also {
                    it.translationX = px(10f).toFloat()
                    it.translationY = px(20f).toFloat()
                },
                box(context, "turned", Color.GREEN, 40f, 20f).also {
                    it.rotation = 30f
                    it.scaleX = 1.5f
                    it.scaleY = 0.5f
                    it.pivotX = 0f
                    it.pivotY = px(20f).toFloat()
                },
                box(context, "middle", Color.GREEN).also { it.rotation = -90f },
                box(context, "faded", Color.BLUE).also { it.alpha = 0.5f },
                box(context, "raised", Color.WHITE).also {
                    it.elevation = px(6f).toFloat()
                    it.translationZ = px(2f).toFloat()
                },
                // A view with no background has no outline that casts a shadow.
                FrameLayout(context).named("bare").also {
                    it.elevation = px(6f).toFloat()
                    it.layoutParams = ViewGroup.LayoutParams(px(40f), px(40f))
                },
                // Nor has one whose shadow colors are transparent, from Android 9 on.
                box(context, "unshaded", Color.WHITE).also {
                    it.elevation = px(6f).toFloat()
                    if (Build.VERSION.SDK_INT >= 28) {
                        it.outlineAmbientShadowColor = Color.TRANSPARENT
                        it.outlineSpotShadowColor = Color.TRANSPARENT
                    }
                },
            )
        }
        val all = recorded("views-look")
        // A move is in the position, not in a transform.
        val moved = all.tagged("moved")
        assertEquals(10f, moved.float("x"), 0.3f)
        assertEquals(20f, moved.float("y"), 0.3f)
        assertNull(moved.style()["transform"])
        // A turn and a scale are a transform around the view's pivot, and the box is the one before it.
        val turned = all.tagged("turned")
        assertEquals(40f, turned.float("width"), 0.3f)
        assertEquals(
            mapOf("rotation" to 30f, "scaleX" to 1.5f, "scaleY" to 0.5f, "originX" to 0f, "originY" to 1f),
            turned.style()["transform"],
        )
        // The middle of the box is the format's default pivot.
        assertEquals(mapOf("rotation" to -90f), all.tagged("middle").style()["transform"])
        assertEquals(0.5f, all.tagged("faded").style()["opacity"])
        // Two lengths, each rounded to a whole pixel: up to a pixel away, which is 0.4 on a dense screen.
        assertEquals(8f, all.tagged("raised").style().float("elevation"), 0.5f)
        assertNull(all.tagged("bare").style()["elevation"])
        if (Build.VERSION.SDK_INT >= 28) assertNull(all.tagged("unshaded").style()["elevation"])
    }

    @Test
    fun viewsThatCutOffWhatIsInside() {
        showView { context ->
            fun wide(name: String) = box(context, name, Color.RED, 100f, 20f)
            column(
                context,
                // A view that clips to its outline, with the outline's corner radius.
                FrameLayout(context).named("rounded").also {
                    it.layoutParams = ViewGroup.LayoutParams(px(80f), px(40f))
                    it.outlineProvider =
                        object : ViewOutlineProvider() {
                            override fun getOutline(
                                view: View,
                                outline: Outline,
                            ) = outline.setRoundRect(0, 0, view.width, view.height, px(12f).toFloat())
                        }
                    it.clipToOutline = true
                    it.addView(text(context, "in_rounded", "Rounded"))
                },
                // A view whose child reaches outside it, while the view around it clips its children.
                FrameLayout(context).named("window").also {
                    it.layoutParams = LinearLayout.LayoutParams(px(60f), px(20f))
                    it.addView(wide("too_wide"))
                },
                // The same, in a view that does not clip its children.
                LinearLayout(context).named("free").also { free ->
                    free.clipChildren = false
                    free.addView(
                        FrameLayout(context).named("open").also {
                            it.layoutParams = LinearLayout.LayoutParams(px(60f), px(20f))
                            it.addView(wide("spills"))
                        },
                    )
                },
                // A child that reaches into the padding is cut off there.
                FrameLayout(context).named("padded").also {
                    it.setPadding(px(10f), px(10f), px(10f), px(10f))
                    it.addView(box(context, "nudged", Color.BLUE).also { child -> child.translationX = -px(5f).toFloat() })
                },
                // Unless the view does not clip to its padding.
                FrameLayout(context).named("loose").also {
                    it.setPadding(px(10f), px(10f), px(10f), px(10f))
                    it.clipToPadding = false
                    it.addView(box(context, "nudged_loose", Color.BLUE).also { child -> child.translationX = -px(5f).toFloat() })
                },
                // A child that stays inside the padding needs no box around it.
                FrameLayout(context).named("calm").also {
                    it.setPadding(px(10f), px(10f), px(10f), px(10f))
                    it.addView(box(context, "still", Color.BLUE))
                },
            )
        }
        val all = recorded("views-clips")
        val rounded = all.tagged("rounded")
        assertEquals(true, rounded.style()["clip"])
        assertEquals(12f, rounded.style().float("borderRadius"), 0.3f)

        assertEquals(true, all.tagged("window").style()["clip"])
        assertEquals(100f, all.tagged("too_wide").float("width"), 0.3f)
        assertNull(all.tagged("open").style()["clip"])

        // The box of the padding holds the child, and cuts it off.
        val padded = all.tagged("padded")
        val inner = children(padded).single()
        assertEquals("view", inner["type"])
        assertEquals(true, inner.style()["clip"])
        assertEquals(10f, inner.float("x"), 0.3f)
        assertEquals(10f, inner.float("y"), 0.3f)
        assertEquals(padded.float("width") - 20f, inner.float("width"), 0.5f)
        assertEquals(40f, inner.float("height"), 0.3f)
        val nudged = all.tagged("nudged")
        assertEquals(inner["id"], all.holderOf(nudged)["id"])
        assertEquals(-5f, nudged.float("x"), 0.3f)
        assertEquals(0f, nudged.float("y"), 0.3f)

        val loose = all.tagged("loose")
        assertEquals(loose["id"], all.holderOf(all.tagged("nudged_loose"))["id"])
        assertEquals(5f, all.tagged("nudged_loose").float("x"), 0.3f)
        assertNull(loose.style()["clip"])
        assertEquals(all.tagged("calm")["id"], all.holderOf(all.tagged("still"))["id"])
        assertEquals(10f, all.tagged("still").float("x"), 0.3f)
    }

    @Test
    fun aViewWithClipBoundsShowsOnlyWhatIsInsideThem() {
        showView { context ->
            column(
                context,
                FrameLayout(context).named("cut").also {
                    it.layoutParams = ViewGroup.LayoutParams(px(100f), px(60f))
                    it.setBackgroundColor(Color.YELLOW)
                    it.addView(box(context, "inside_cut", Color.BLUE, 80f, 40f))
                    it.clipBounds = Rect(px(10f), px(5f), px(60f), px(45f))
                },
            )
        }
        val all = recorded("views-clip-bounds")
        val cut = all.tagged("cut")
        // Its own background is cut off too, so it is not the view's style.
        assertNull(cut.style()["backgroundColor"])
        val holder = children(cut).single()
        assertEquals(true, holder.style()["clip"])
        assertEquals(10f, holder.float("x"), 0.3f)
        assertEquals(5f, holder.float("y"), 0.3f)
        assertEquals(50f, holder.float("width"), 0.3f)
        assertEquals(40f, holder.float("height"), 0.3f)
        val (background, inside) = children(holder)
        assertEquals("#ffff00", background.style()["backgroundColor"])
        assertEquals(-10f, background.float("x"), 0.3f)
        assertEquals("inside_cut", inside["identifier"])
        assertEquals(-5f, inside.float("y"), 0.3f)
        assertReplayMatches("views-clip-bounds")
    }

    @Test
    fun aViewThatShowsOneThingIsThatThing() {
        var kept: View? = null
        showView { context ->
            column(
                context,
                text(context, "label", "Only letters").also { it.setPadding(px(4f), px(2f), 0, 0) },
                text(context, "chip", "Chip").also {
                    it.setBackgroundColor(Color.YELLOW)
                    it.setPadding(px(8f), px(6f), px(8f), px(6f))
                },
                box(context, "swatch", Color.MAGENTA),
                // A view with no identifier that shows nothing is left out.
                FrameLayout(context).also { it.layoutParams = ViewGroup.LayoutParams(px(30f), px(30f)) },
                // A view with an identifier is always recorded.
                FrameLayout(context).named("kept").also {
                    it.layoutParams = ViewGroup.LayoutParams(px(30f), px(30f))
                    kept = it
                },
                // A view with no identifier, no style and one child gives way to that child.
                FrameLayout(context).also { outer ->
                    outer.setPadding(px(12f), px(3f), 0, 0)
                    outer.addView(
                        FrameLayout(context).also { inner ->
                            inner.setPadding(px(5f), px(4f), 0, 0)
                            inner.addView(text(context, "deep", "Deep"))
                        },
                    )
                },
            )
        }
        val all = recorded("views-one-thing")
        val screen = all.tagged("screen")
        // The text is the view's wireframe, in the box the letters were laid out in.
        val label = all.tagged("label")
        assertEquals("text", label["type"])
        assertEquals(4f, label.float("x"), 0.3f)
        assertEquals(2f, label.float("y"), 0.3f)
        // A text with a background is a view that holds its background and its text.
        val chip = all.tagged("chip")
        assertEquals("view", chip["type"])
        assertEquals("#ffff00", chip.style()["backgroundColor"])
        val letters = children(chip).single()
        assertEquals("Chip", letters["text"])
        assertEquals(8f, letters.float("x"), 0.3f)
        assertEquals(6f, letters.float("y"), 0.3f)
        // A plain background is a view with that style.
        val swatch = all.tagged("swatch")
        assertEquals("view", swatch["type"])
        assertEquals("#ff00ff", swatch.style()["backgroundColor"])
        assertNull(swatch["children"])

        assertEquals("view", all.tagged("kept")["type"])
        assertEquals(listOf("label", "chip", "swatch", "kept", "deep"), children(screen).map { it["identifier"] })
        // The child that took the place of the views around it stays where it is on the screen.
        val deep = all.tagged("deep")
        assertEquals(17f, deep.float("x"), 0.3f)
        assertEquals(all.tagged("kept").float("y") + 30f + 7f, deep.float("y"), 0.5f)

        // A view keeps its ID for as long as it exists.
        val before = all.associate { it["identifier"] to it["id"] }
        onUi(kept!!) { kept!!.setBackgroundColor(Color.CYAN) }
        val after = again("views-one-thing-again")
        assertEquals("#00ffff", after.tagged("kept").style()["backgroundColor"])
        assertEquals(before, after.associate { it["identifier"] to it["id"] })
    }

    @Test
    fun aDialogIsAWindowOfItsOwn() {
        showView { context -> column(context, text(context, "behind", "Behind")) }
        var dialog: Dialog? = null
        rule.runOnUiThread {
            dialog =
                Dialog(rule.activity).also {
                    it.setContentView(
                        TextView(rule.activity).apply {
                            text = "In a dialog"
                            rrIdentifier("in_dialog")
                        },
                    )
                    it.show()
                }
        }
        try {
            rule.waitForIdle()
            drawn(dialog!!.window!!.decorView)
            val all = recorded("views-dialog")
            val root = events[1].data["node"] as Map<*, *>
            val windows = children(root)
            assertEquals(2, windows.size)
            assertTrue(windows.all { it["type"] == "view" })
            assertTrue(flatten(windows[0]).any { it["identifier"] == "behind" })
            assertTrue(flatten(windows[1]).any { it["identifier"] == "in_dialog" })
            assertFalse(flatten(windows[0]).any { it["identifier"] == "in_dialog" })
            assertEquals(all.size, all.map { it["id"] }.toSet().size)
        } finally {
            rule.runOnUiThread { dialog?.dismiss() }
        }
    }
}
