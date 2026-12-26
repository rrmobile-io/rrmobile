package io.rrmobile.android

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.drawable.ClipDrawable
import android.graphics.drawable.Drawable
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.LayerDrawable
import android.os.SystemClock
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.CheckBox
import android.widget.CheckedTextView
import android.widget.ProgressBar
import android.widget.RadioButton
import android.widget.RatingBar
import android.widget.SeekBar
import android.widget.Switch
import android.widget.ToggleButton
import androidx.appcompat.widget.AppCompatSeekBar
import androidx.appcompat.widget.SwitchCompat
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.google.android.material.checkbox.MaterialCheckBox
import com.google.android.material.chip.Chip
import com.google.android.material.materialswitch.MaterialSwitch
import com.google.android.material.progressindicator.CircularProgressIndicator
import com.google.android.material.progressindicator.LinearProgressIndicator
import com.google.android.material.radiobutton.MaterialRadioButton
import com.google.android.material.slider.RangeSlider
import com.google.android.material.slider.Slider
import com.google.android.material.switchmaterial.SwitchMaterial
import io.rrmobile.android.test.R
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** Controls of Android Views (feature spec 007, rules 24 to 26). */
@RunWith(AndroidJUnit4::class)
class ViewsControlTest : ViewsRecorderTest() {
    /** A drawable the recorder reads whole: a shape of one color, [width] by [height] dp. */
    private fun shape(
        color: Int,
        width: Float,
        height: Float,
        oval: Boolean = false,
    ): GradientDrawable {
        val shape = GradientDrawable()
        shape.shape = if (oval) GradientDrawable.OVAL else GradientDrawable.RECTANGLE
        shape.setColor(color)
        shape.setSize(px(width), px(height))
        return shape
    }

    private fun <T : View> T.sized(
        width: Float,
        height: Float,
    ): T = apply { layoutParams = ViewGroup.LayoutParams(px(width), px(height)) }

    /** The control of the view named [name]: the view itself, or the one control it holds. */
    private fun List<Map<*, *>>.control(name: String): Map<*, *> = flatten(tagged(name)).single { it["type"] in CONTROLS }

    @Test
    fun aControlIsFoundByItsClass() {
        showView { context ->
            column(
                context,
                Switch(context).named("switch"),
                SwitchCompat(context).named("switch_compat"),
                MaterialSwitch(context).named("switch_material3"),
                SwitchMaterial(context).named("switch_material"),
                RadioButton(context).named("radio"),
                MaterialRadioButton(context).named("radio_material"),
                CheckBox(context).named("check"),
                MaterialCheckBox(context).named("check_material"),
                ToggleButton(context).named("toggle"),
                Chip(context).named("chip_filter").also {
                    it.text = "Filter"
                    it.isCheckable = true
                },
                Chip(context).named("chip").also { it.text = "Chip" },
                SeekBar(context).named("seek"),
                Slider(context).named("slider"),
                RatingBar(context).named("rating").also {
                    it.layoutParams = ViewGroup.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT)
                },
                RatingBar(context).named("rating_shown").also {
                    it.layoutParams = ViewGroup.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT)
                    it.setIsIndicator(true)
                },
                ProgressBar(context).named("progress").sized(40f, 40f),
                LinearProgressIndicator(context).named("linear"),
                CircularProgressIndicator(context).named("circular"),
                // A text that can be checked is not a control of rule 24: it is recorded as the text it is.
                CheckedTextView(context).named("checked_text").also { it.text = "Checked text" },
            )
        }
        val all = recorded("views-control-classes")

        fun type(name: String): Any? = all.control(name)["type"]
        for (name in listOf("switch", "switch_compat", "switch_material3", "switch_material")) assertEquals(name, "switch", type(name))
        for (name in listOf("radio", "radio_material")) assertEquals(name, "radio", type(name))
        for (name in listOf("check", "check_material", "toggle", "chip_filter")) assertEquals(name, "checkbox", type(name))
        for (name in listOf("seek", "slider", "rating")) assertEquals(name, "slider", type(name))
        for (name in listOf("rating_shown", "progress", "linear", "circular")) assertEquals(name, "progress", type(name))
        // A chip that cannot be checked is a text, and so is a text that can.
        assertTrue(flatten(all.tagged("chip")).none { it["type"] in CONTROLS })
        assertEquals(listOf("Chip"), flatten(all.tagged("chip")).texts())
        assertTrue(flatten(all.tagged("checked_text")).none { it["type"] in CONTROLS })
        // Every check box, radio button and switch says whether it is checked.
        for (name in listOf(
            "switch",
            "switch_compat",
            "switch_material3",
            "switch_material",
            "radio",
            "radio_material",
            "check",
            "check_material",
            "toggle",
            "chip_filter",
        )) {
            assertEquals(name, false, all.control(name)["checked"])
        }
        // An indicator that is about square is a circular one.
        assertEquals("circular", all.control("progress")["shape"])
        assertEquals("circular", all.control("circular")["shape"])
        assertEquals("linear", all.control("linear")["shape"])
    }

    @Test
    fun aCheckBoxWithATextHoldsTheControlAndTheText() {
        val box =
            showView { context ->
                CheckBox(context).named("agree").also {
                    it.text = "I agree"
                    it.buttonDrawable = shape(Color.RED, 20f, 20f)
                    it.isChecked = true
                }
            }
        val all = recorded("views-control-labelled")
        val view = all.tagged("agree")
        assertEquals("view", view["type"])
        // The text first, then the control: the order they are drawn in.
        assertEquals(listOf("text", "checkbox"), children(view).map { it["type"] })
        assertEquals("I agree", children(view)[0]["text"])
        val control = children(view)[1]
        assertEquals(true, control["checked"])
        // The control is where the button drawable is drawn.
        val bounds = box.buttonDrawable!!.bounds
        assertEquals(bounds.left / density, control.float("x"), 0.1f)
        assertEquals(bounds.top / density, control.float("y"), 0.1f)
        assertEquals(20f, control.float("width"), 0.4f)
        assertEquals(20f, control.float("height"), 0.4f)
        // It holds what the drawable shows, in its own box.
        val look = children(control).single()
        assertEquals("view", look["type"])
        assertEquals("#ff0000", look.style()["backgroundColor"])
        assertEquals(0f, look.float("x"), 0.1f)
        assertEquals(control.float("width"), look.float("width"), 0.1f)
    }

    @Test
    fun aControlThatShowsNothingElseIsTheViewItself() {
        showView { context ->
            column(
                context,
                CheckBox(context).named("check").also { it.buttonDrawable = shape(Color.RED, 20f, 20f) },
                RadioButton(context).named("radio").also { it.buttonDrawable = shape(Color.BLUE, 20f, 20f, oval = true) },
            )
        }
        val all = recorded("views-control-alone")
        val check = all.tagged("check")
        assertEquals("checkbox", check["type"])
        assertEquals(false, check["checked"])
        assertEquals("#ff0000", children(check).single().style()["backgroundColor"])
        val radio = all.tagged("radio")
        assertEquals("radio", radio["type"])
        assertEquals("#0000ff", children(radio).single().style()["backgroundColor"])
    }

    @Test
    fun aControlWithAPartThatCannotBeReadHoldsNothing() {
        showView { context ->
            column(
                context,
                // The theme's check mark, radio mark and thumbs are vector drawables.
                CheckBox(context).named("check").also { it.text = "Check" },
                RadioButton(context).named("radio"),
                SeekBar(context).named("seek"),
                Switch(context).named("switch"),
                MaterialSwitch(context).named("switch_material3"),
                MaterialCheckBox(context).named("check_material"),
                // One part that reads and one that does not: the control still holds nothing.
                SeekBar(context).named("half").also { it.progressDrawable = shape(Color.GRAY, 100f, 4f) },
                // A word on the thumb is a text drawn in code.
                Switch(context).named("worded").also {
                    it.trackDrawable = shape(Color.GRAY, 40f, 20f)
                    it.thumbDrawable = shape(Color.BLUE, 20f, 20f, oval = true)
                    it.showText = true
                },
            )
        }
        // With no picture recorded with its pixels: the theme's marks and thumbs are vector
        // drawables, which are recorded so when they are small and in one color (feature spec 005).
        val all = recorded("views-control-unread", RecordOptions { inlineIconSize = 0 })
        for (name in listOf("check", "radio", "seek", "switch", "switch_material3", "check_material", "half", "worded")) {
            assertEquals(name, emptyList<Map<*, *>>(), children(all.control(name)))
        }
        // The control still has the box of its drawables, and the text is recorded beside it.
        assertEquals(listOf("Check"), flatten(all.tagged("check")).texts())
        assertTrue(all.control("check").float("width") in 16f..48f)
    }

    /**
     * A track the recorder reads: a gray line with a green line over it that is cut at the value.
     * The line that is cut is recorded as a drawing with a clip.
     */
    private fun track(): Drawable {
        val layers =
            LayerDrawable(
                arrayOf(shape(Color.GRAY, 100f, 4f), ClipDrawable(shape(Color.GREEN, 100f, 4f), Gravity.START, ClipDrawable.HORIZONTAL)),
            )
        layers.setId(0, android.R.id.background)
        layers.setId(1, android.R.id.progress)
        return layers
    }

    @Test
    fun aSeekBarIsASliderThatHoldsItsTrackAndItsThumb() {
        val bar =
            showView { context ->
                column(
                    context,
                    SeekBar(context).named("seek").also {
                        it.max = 10
                        it.progress = 4
                        it.progressDrawable = track()
                        it.thumb = shape(Color.BLUE, 16f, 16f, oval = true)
                    },
                )
            }.getChildAt(0) as SeekBar
        val all = recorded("views-control-seek")
        val slider = all.tagged("seek")
        assertEquals("slider", slider["type"])
        assertEquals(4f, slider.float("value"))
        assertEquals(0f, slider.float("min"))
        assertEquals(10f, slider.float("max"))
        val held = children(slider)
        assertEquals(listOf("view", "image", "view"), held.map { it["type"] })
        assertEquals("#888888", held[0].style()["backgroundColor"])
        assertEquals("#00ff00", paths(held[1]).single()["fill"])
        // The track starts after the padding.
        assertEquals(bar.paddingLeft / density, held[0].float("x"), 0.3f)
        assertEquals((bar.width - bar.paddingLeft - bar.paddingRight) / density, held[0].float("width"), 0.3f)
        // The thumb is round, and sits at the value: four tenths along the track.
        val thumb = held[2]
        assertEquals("#0000ff", thumb.style()["backgroundColor"])
        assertEquals(16f, thumb.float("width"), 0.4f)
        assertEquals(thumb.float("width") / 2, thumb.style().let { (it["borderRadius"] as Number).toFloat() }, 0.1f)
        assertEquals(held[0].float("x") + held[0].float("width") * 0.4f, thumb.float("x") + thumb.float("width") / 2, 1.5f)

        // Moving the thumb is an input event with the new value, and the look follows.
        val mark = events.size
        onUi(bar) { bar.progress = 8 }
        settle()
        assertEquals(listOf(slider["id"] to "8"), since(mark).incremental(5).map { it["id"] to it["text"] })
        assertReplayMatches("views-control-seek-moved")
        assertTrue(children(latestSnapshot().tagged("seek"))[2].float("x") > thumb.float("x") + 10f)
    }

    /** A bar of the app's own that draws something of its own in place of Android's track. */
    private class OwnBar(
        context: Context,
    ) : ProgressBar(context, null, android.R.attr.progressBarStyleHorizontal) {
        var readings = 0
        private val paint = Paint().apply { color = Color.RED }

        override fun onDraw(canvas: Canvas) {
            if (!canvas.isHardwareAccelerated) readings++
            canvas.drawRect(0f, 0f, width * progress / 100f, height.toFloat(), paint)
        }
    }

    @Test
    fun aBarWithDrawingCodeOfItsOwn() {
        val made =
            showView { context ->
                column(
                    context,
                    // AppCompat's seek bar, which a layout file makes of a SeekBar: it draws what Android's draws.
                    AppCompatSeekBar(context).named("compat").also {
                        it.progress = 40
                        it.progressDrawable = track()
                        it.thumb = shape(Color.BLUE, 16f, 16f, oval = true)
                    },
                    AppCompatSeekBar(context).named("compat_theme"),
                    // What a bar of the app's own draws cannot be told from its drawables: it holds nothing.
                    OwnBar(context).named("own").also {
                        it.progress = 40
                        it.progressDrawable = track()
                    },
                )
            }
        val all = recorded("views-control-own-bar")
        val compat = all.tagged("compat")
        assertEquals("slider", compat["type"])
        assertEquals(40f, compat.float("value"))
        assertEquals(listOf("view", "image", "view"), children(compat).map { it["type"] })
        // The theme's thumb is a small vector drawable in one color: an image with its pixels
        // (feature spec 005, rule 16).
        assertTrue(
            children(all.control("compat_theme")).any { it["type"] == "image" && (it["src"] as? String)?.startsWith("data:") == true },
        )
        val own = all.control("own")
        assertEquals("progress", own["type"])
        assertEquals(0.4f, own.float("value"))
        assertEquals(emptyList<Map<*, *>>(), children(own))
        // Android's own drawing code for a bar is never run by the recorder, nor is the app's.
        assertEquals(0, (made.getChildAt(2) as OwnBar).readings)
    }

    @Test
    fun aSwitchHoldsItsTrackAndItsThumb() {
        val made =
            showView { context ->
                column(
                    context,
                    Switch(context).named("switch").also {
                        it.trackDrawable = shape(Color.GRAY, 40f, 20f)
                        it.thumbDrawable = shape(Color.BLUE, 20f, 20f, oval = true)
                    },
                    SwitchCompat(context).named("compat").also {
                        it.text = "Wi-Fi"
                        it.trackDrawable = shape(Color.GRAY, 40f, 20f)
                        it.thumbDrawable = shape(Color.BLUE, 20f, 20f, oval = true)
                    },
                )
            }
        val view = made.getChildAt(0) as Switch
        val all = recorded("views-control-switch")
        val switch = all.tagged("switch")
        assertEquals("switch", switch["type"])
        assertEquals(false, switch["checked"])
        assertEquals(listOf("#888888", "#0000ff"), children(switch).map { it.style()["backgroundColor"] })
        val off = children(switch)[1].float("x")
        // AppCompat's switch with a text: a view that holds the text and the switch.
        val compat = all.tagged("compat")
        assertEquals("view", compat["type"])
        assertEquals(listOf("text", "switch"), children(compat).map { it["type"] })
        assertEquals(2, children(children(compat)[1]).size)

        // Checking it is an input event, and the thumb is recorded at the other end.
        val mark = events.size
        onUi(view) { view.isChecked = true }
        // The thumb slides to the other end.
        Thread.sleep(600)
        assertReplayMatches("views-control-switch-checked")
        assertEquals(listOf(switch["id"] to true), since(mark).incremental(5).map { it["id"] to it["isChecked"] })
        val now = latestSnapshot().tagged("switch")
        assertEquals(true, now["checked"])
        assertTrue(children(now)[1].float("x") > off + 15f)
    }

    @Test
    fun aToggleButtonAndAChipAreControlsThatHoldTheirText() {
        showView { context ->
            column(
                context,
                ToggleButton(context).named("toggle").also {
                    it.background = shape(Color.YELLOW, 60f, 40f)
                    it.isChecked = true
                },
                Chip(context).named("chip").also {
                    it.text = "Filter"
                    it.isCheckable = true
                },
            )
        }
        val all = recorded("views-control-whole")
        // No part of the view is the control: the view is, and holds its background and its text.
        val toggle = all.tagged("toggle")
        assertEquals("checkbox", toggle["type"])
        assertEquals(true, toggle["checked"])
        assertEquals(listOf("view", "text"), children(toggle).map { it["type"] })
        assertEquals("#ffff00", children(toggle)[0].style()["backgroundColor"])
        assertEquals("ON", children(toggle)[1]["text"])
        val chip = all.tagged("chip")
        assertEquals("checkbox", chip["type"])
        assertEquals(false, chip["checked"])
        assertEquals(listOf("Filter"), flatten(chip).texts())
    }

    @Test
    fun aChipHoldsTheIconsItsDrawableDraws() {
        val screen = showLayout(R.layout.views_chips)
        val all = recorded("views-control-chip-icons")

        fun icons(name: String) = children(all.tagged(name)).filter { it["type"] == "image" }

        fun text(name: String) = children(all.tagged(name)).single { it["type"] == "text" }

        fun right(part: Map<*, *>) = part.float("x") + part.float("width")

        fun middle(part: Map<*, *>) = part.float("y") + part.float("height") / 2f
        for (icon in listOf("chip_assist", "chip_filter", "chip_input", "chip_rtl").flatMap(::icons)) {
            assertTrue((icon["src"] as String).startsWith("data:image/png;base64,"))
        }
        // The icon at the start, after the chip's padding, in the middle of the chip, drawn before the text.
        val assist = all.tagged("chip_assist")
        assertEquals(listOf("view", "image", "text"), children(assist).map { it["type"] })
        val shape = children(assist)[0]
        val icon = icons("chip_assist").single()
        assertEquals(middle(shape), middle(icon), 0.5f)
        assertTrue(icon.float("x") > shape.float("x") && right(icon) <= text("chip_assist").float("x") + 0.5f)
        // The check mark of a checked chip, in the same place.
        assertTrue(right(icons("chip_filter").single()) <= text("chip_filter").float("x") + 0.5f)
        // The close icon at the end, inside the chip; in a right-to-left layout the two change sides.
        val (start, close) = icons("chip_input")
        assertTrue(right(start) <= text("chip_input").float("x") + 0.5f)
        assertTrue(close.float("x") >= right(text("chip_input")) - 0.5f && right(close) < all.tagged("chip_input").float("width"))
        assertEquals(middle(start), middle(close), 0.5f)
        val (rtlStart, rtlClose) = icons("chip_rtl")
        assertTrue(rtlStart.float("x") >= right(text("chip_rtl")) - 0.5f)
        assertTrue(right(rtlClose) <= text("chip_rtl").float("x") + 0.5f && rtlClose.float("x") > 0f)

        // A chip that is no longer checked shows no check mark.
        onUi(screen) { screen.findViewById<Chip>(R.id.chip_filter).isChecked = false }
        settle()
        assertTrue(children(again("views-control-chip-unchecked").tagged("chip_filter")).none { it["type"] == "image" })
        assertReplayMatches("views-control-chip-icons")
    }

    @Test
    fun aProgressBarSaysHowFarAlongItIs() {
        showView { context ->
            column(
                context,
                ProgressBar(context, null, android.R.attr.progressBarStyleHorizontal).named("bar").also {
                    it.max = 200
                    it.progress = 50
                    it.progressDrawable = track()
                },
                ProgressBar(context, null, android.R.attr.progressBarStyleHorizontal).named("empty").also { it.max = 0 },
                ProgressBar(context).named("busy").sized(40f, 40f),
                RatingBar(context).named("rating").also {
                    it.layoutParams = ViewGroup.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT)
                    it.setIsIndicator(true)
                    it.numStars = 5
                    it.stepSize = 0.5f
                    it.rating = 2.5f
                },
                LinearProgressIndicator(context).named("linear").also {
                    it.max = 4
                    it.progress = 3
                },
            )
        }
        val all = recorded("views-control-progress")
        val bar = all.tagged("bar")
        assertEquals("progress", bar["type"])
        assertEquals(0.25f, bar.float("value"))
        assertNull(bar["min"])
        assertNull(bar["max"])
        // It holds its track: the line, and the filled part of it.
        val held = children(bar)
        assertEquals(listOf("view", "image"), held.map { it["type"] })
        assertEquals("#888888", held[0].style()["backgroundColor"])
        assertEquals("#00ff00", paths(held[1]).single()["fill"])
        // An indicator with no range, and one that turns, show no amount.
        assertNull(all.control("empty")["value"])
        assertNull(all.control("busy")["value"])
        assertEquals(0.5f, all.control("rating").float("value"))
        assertEquals(0.75f, all.control("linear").float("value"))
    }

    @Test
    fun materialsSliderAndIndicatorsHoldWhatTheyDrawInCode() {
        val made =
            showView { context ->
                column(
                    context,
                    Slider(context).named("slider").also {
                        it.valueFrom = 10f
                        it.valueTo = 20f
                        it.value = 12.5f
                    },
                    LinearProgressIndicator(context).named("linear").also {
                        it.max = 4
                        it.progress = 3
                    },
                    RangeSlider(context).named("range").also {
                        it.valueFrom = 0f
                        it.valueTo = 100f
                        it.setValues(20f, 60f)
                    },
                )
            }
        val view = made.getChildAt(0) as Slider
        val all = recorded("views-control-material")
        val slider = all.tagged("slider")
        assertEquals("slider", slider["type"])
        assertEquals(12.5f, slider.float("value"))
        assertEquals(10f, slider.float("min"))
        assertEquals(20f, slider.float("max"))
        // What it holds is one drawing: its track and its thumb, drawn by its own code.
        val drawing = children(slider).single()
        assertEquals("image", drawing["type"])
        assertTrue(paths(drawing).size >= 2)
        assertEquals(slider.float("width"), drawing.float("width"), 0.1f)
        val linear = children(all.control("linear")).single()
        assertEquals("image", linear["type"])
        assertTrue(paths(linear).isNotEmpty())

        // A slider with two thumbs is not a slider of the format: it is recorded as what it draws.
        val range = all.tagged("range")
        assertTrue(flatten(range).none { it["type"] in CONTROLS })
        assertTrue(paths(flatten(range).single { it["type"] == "image" }).size >= 3)

        // Moving the thumb is an input event, and the drawing follows.
        val mark = events.size
        onUi(view) { view.value = 17.5f }
        settle()
        assertEquals(listOf(slider["id"] to "17.5"), since(mark).incremental(5).map { it["id"] to it["text"] })
        assertReplayMatches("views-control-material-moved")
        assertNotEquals(drawing["vector"], children(latestSnapshot().tagged("slider")).single()["vector"])
    }

    @Test
    fun aViewThatIsNotEnabledIsDisabled() {
        showView { context ->
            column(
                context,
                CheckBox(context).named("check").also {
                    it.text = "Check"
                    it.isEnabled = false
                },
                SeekBar(context).named("seek").also { it.isEnabled = false },
                text(context, "label", "Label").also { it.isEnabled = false },
                box(context, "box", Color.RED).also { it.isEnabled = false },
                CheckBox(context).named("enabled"),
            )
        }
        val all = recorded("views-control-disabled")
        assertEquals(true, all.tagged("check")["disabled"])
        assertEquals(true, all.control("check")["disabled"])
        assertEquals(true, all.tagged("seek")["disabled"])
        assertEquals(true, all.tagged("label")["disabled"])
        assertEquals(true, all.tagged("box")["disabled"])
        assertNull(all.tagged("enabled")["disabled"])
        assertNull(all.tagged("screen")["disabled"])
    }

    @Test
    fun aMovingProgressIndicatorKeepsAStillFrame() {
        val made =
            showView { context ->
                column(
                    context,
                    CircularProgressIndicator(context).named("moving").also { it.isIndeterminate = true },
                    LinearProgressIndicator(context).named("amount").also {
                        it.max = 10
                        it.progress = 2
                    },
                )
            }
        val amount = made.getChildAt(1) as LinearProgressIndicator
        record()
        val snapshot = events[1]
        val indicator = latestSnapshot().tagged("moving")
        assertEquals("progress", indicator["type"])
        assertNull(indicator["value"])
        val drawing = children(indicator).single()["id"]

        fun changes(
            from: Int,
            id: Any?,
        ) = events
            .toList()
            .drop(from)
            .filter { e -> e.type == 3 && e.data["source"] == 0 && e.data.list("attributes").any { it["id"] == id } }

        // The indicator turns on every frame. What it holds is read once more a second after it
        // appeared, and then held.
        waitFor("the second reading", 6000) { changes(2, drawing).isNotEmpty() }
        assertTrue(changes(2, drawing).single().timestamp - snapshot.timestamp >= 900)
        val end = SystemClock.uptimeMillis() + 1500
        while (SystemClock.uptimeMillis() < end) Thread.sleep(50)
        assertEquals(1, changes(2, drawing).size)
        assertFalse(events.toList().drop(2).any { it.type == 2 })

        // A new value is read at once.
        val before = events.size
        val bar = latestSnapshot().tagged("amount")
        rule.runOnUiThread { amount.setProgressCompat(7, false) }
        waitFor("the new value") { changes(before, bar["id"]).isNotEmpty() || changes(before, children(bar).single()["id"]).isNotEmpty() }
        assertEquals(0.7f, again("views-control-amount").tagged("amount").float("value"))
        assertEquals(emptyList<Throwable>(), errors.toList())
    }

    private companion object {
        val CONTROLS = setOf("checkbox", "radio", "switch", "slider", "progress")
    }
}
