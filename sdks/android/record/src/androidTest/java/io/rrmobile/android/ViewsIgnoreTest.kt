package io.rrmobile.android

import android.content.Context
import android.graphics.drawable.Drawable
import android.view.View
import android.view.ViewGroup
import android.widget.ArrayAdapter
import android.widget.CheckBox
import android.widget.CheckedTextView
import android.widget.LinearLayout
import android.widget.NumberPicker
import android.widget.RadioButton
import android.widget.RatingBar
import android.widget.SeekBar
import android.widget.Spinner
import android.widget.Switch
import android.widget.ToggleButton
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.google.android.material.chip.Chip
import com.google.android.material.materialswitch.MaterialSwitch
import com.google.android.material.slider.RangeSlider
import com.google.android.material.slider.Slider
import com.google.android.material.textfield.TextInputEditText
import com.google.android.material.textfield.TextInputLayout
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Ignore on the inputs of Android Views (specs/api/privacy.md, "Ignore"; specs/platforms/android.md,
 * "Markers on views"): a change of an ignored input's value is recorded nowhere, also not in what
 * the recorder reads from its drawables, its drawing code, its texts and the views inside it.
 *
 * Each input is shown twice, once ignored and once not. Both change; the one with no marker shows
 * that the change would be recorded, so the ignored one is quiet for the right reason.
 */
@RunWith(AndroidJUnit4::class)
class ViewsIgnoreTest : ViewsRecorderTest() {
    /** Makes each input twice, `<name>` with the ignore marker and `<name>_free` without. */
    private fun twins(
        context: Context,
        vararg makers: (Context, String) -> View,
    ): LinearLayout {
        val column = column(context)
        for (make in makers) {
            column.addView(make(context, "").also { it.rrIgnore() })
            column.addView(make(context, "_free"))
        }
        return column
    }

    /** Every ID inside the wireframe named [name], its own included. */
    private fun List<Map<*, *>>.idsIn(name: String): Set<Any?> = flatten(tagged(name)).mapTo(HashSet()) { it["id"] }

    /** The IDs that the events since [mark] change something of, besides where a wireframe is. */
    private fun touched(mark: Int): Set<Any?> {
        val ids = HashSet<Any?>()
        for (event in since(mark)) {
            if (event.type != 3) continue
            val data = event.data
            when (data["source"]) {
                0 -> {
                    for (remove in data.list("removes")) {
                        ids.add(remove["id"])
                        ids.add(remove["parentId"])
                    }
                    for (add in data.list("adds")) {
                        ids.add(add["parentId"])
                        flatten(add["node"] as Map<*, *>).forEach { ids.add(it["id"]) }
                    }
                    for (text in data.list("texts")) ids.add(text["id"])
                    for (change in data.list("attributes")) {
                        val attributes = change["attributes"] as Map<*, *>
                        if (attributes.keys.any { it !in PLACE }) ids.add(change["id"])
                    }
                }

                5 -> {
                    ids.add(data["id"])
                }
            }
        }
        return ids
    }

    /**
     * Records [screen], makes each change of [changes], and checks that nothing is recorded of the
     * ignored inputs while their twins change.
     */
    private fun check(
        name: String,
        screen: View,
        names: List<String>,
        changes: () -> Unit,
    ) {
        val all = recorded(name, RecordOptions { maskAllInputs = false })
        val mark = events.size
        onUi(screen, changes)
        settle()
        val touched = touched(mark)
        for (input in names) {
            val ignored = all.idsIn(input)
            assertEquals("$input is ignored, and nothing of it is recorded", emptySet<Any?>(), touched.intersect(ignored))
            assertTrue("$input with no marker records the change", touched.intersect(all.idsIn("${input}_free")).isNotEmpty())
        }
        // A full snapshot records every input as it is now: the replay of the events is the
        // snapshot before, with the ignored inputs as they were.
        assertReplayMatches(name, unrecorded = names.mapTo(HashSet()) { all.tagged(it)["id"] })
    }

    /** The platform's mark of a row in a list of several choices: a state list of small vector drawables. */
    private fun multipleChoice(context: Context): Drawable? {
        val attributes = context.obtainStyledAttributes(intArrayOf(android.R.attr.listChoiceIndicatorMultiple))
        val drawable = attributes.getDrawable(0)
        attributes.recycle()
        return drawable
    }

    private fun <T : View> T.wide(): T = apply { layoutParams = ViewGroup.LayoutParams(px(200f), ViewGroup.LayoutParams.WRAP_CONTENT) }

    @Test
    fun drawablesOfAnIgnoredControlKeepTheirState() {
        // Read from their drawables: a seek bar's track and thumb, a rating bar's stars, the
        // track and thumb of a switch, and the button of a check box and a radio button.
        val screen =
            showView { context ->
                twins(
                    context,
                    { c, suffix ->
                        SeekBar(c).named("seek$suffix").wide().also {
                            it.max = 100
                            it.progress = 10
                        }
                    },
                    { c, suffix ->
                        RatingBar(c).named("rating$suffix").also {
                            it.numStars = 5
                            it.stepSize = 1f
                            it.rating = 1f
                        }
                    },
                    { c, suffix -> Switch(c).named("switch$suffix") },
                    { c, suffix -> CheckBox(c).named("check$suffix") },
                    { c, suffix -> RadioButton(c).named("radio$suffix") },
                )
            }
        val group = screen as ViewGroup
        check("views-ignore-drawables", screen, listOf("seek", "rating", "switch", "check", "radio")) {
            for (index in 0 until group.childCount) {
                when (val view = group.getChildAt(index)) {
                    is RatingBar -> view.rating = 4f
                    is SeekBar -> view.progress = 80
                    is Switch -> view.isChecked = true
                    is CheckBox -> view.isChecked = true
                    is RadioButton -> view.isChecked = true
                }
            }
        }
    }

    @Test
    fun drawingCodeOfAnIgnoredSliderKeepsItsState() {
        // Read from Material's drawing code: a slider, and a range slider, which is recorded as
        // its drawing. A Material switch draws icons on its thumb, recorded with their pixels.
        val screen =
            showView { context ->
                twins(
                    context,
                    { c, suffix ->
                        Slider(c).named("slider$suffix").wide().also {
                            it.valueFrom = 0f
                            it.valueTo = 10f
                            it.value = 1f
                        }
                    },
                    { c, suffix ->
                        RangeSlider(c).named("range$suffix").wide().also {
                            it.valueFrom = 0f
                            it.valueTo = 10f
                            it.values = listOf(1f, 2f)
                        }
                    },
                    { c, suffix ->
                        MaterialSwitch(c).named("material_switch$suffix").also {
                            it.setThumbIconResource(com.google.android.material.R.drawable.mtrl_ic_check_mark)
                        }
                    },
                )
            }
        val group = screen as ViewGroup
        check("views-ignore-drawing", screen, listOf("slider", "range", "material_switch")) {
            for (index in 0 until group.childCount) {
                when (val view = group.getChildAt(index)) {
                    is RangeSlider -> view.values = listOf(6f, 9f)
                    is Slider -> view.value = 9f
                    is MaterialSwitch -> view.isChecked = true
                }
            }
        }
    }

    @Test
    fun textsAndViewsOfAnIgnoredInputKeepTheirState() {
        // Read as texts and views: a toggle button's text and background, a checkable chip, the
        // mark of a checked text, the item a spinner shows, the editor inside a picker, and the
        // label and counter of a Material text field.
        val screen =
            showView { context ->
                val column = column(context)

                fun field(
                    c: Context,
                    suffix: String,
                    ignored: Boolean,
                ) {
                    // The marker is on the editor, and the field around it is the input.
                    val layout = TextInputLayout(c).named("field$suffix")
                    layout.hint = "Message"
                    layout.isCounterEnabled = true
                    val editor = TextInputEditText(layout.context).named("editor$suffix")
                    if (ignored) editor.rrIgnore()
                    layout.addView(editor, LinearLayout.LayoutParams(px(200f), ViewGroup.LayoutParams.WRAP_CONTENT))
                    column.addView(layout)
                }
                val makers =
                    listOf<(Context, String) -> View>(
                        { c, suffix -> ToggleButton(c).named("toggle$suffix") },
                        { c, suffix ->
                            Chip(c).named("chip$suffix").also {
                                it.text = "Chip"
                                it.isCheckable = true
                            }
                        },
                        { c, suffix ->
                            CheckedTextView(c).named("checked$suffix").wide().also {
                                it.text = "Row"
                                it.checkMarkDrawable = multipleChoice(c)
                            }
                        },
                        { c, suffix ->
                            Spinner(c).named("spinner$suffix").also {
                                it.adapter = ArrayAdapter(c, android.R.layout.simple_spinner_item, listOf("Small", "Large"))
                            }
                        },
                        { c, suffix ->
                            NumberPicker(c).named("picker$suffix").also {
                                it.minValue = 1
                                it.maxValue = 30
                                it.value = 3
                            }
                        },
                    )
                for (make in makers) {
                    column.addView(make(context, "").also { it.rrIgnore() })
                    column.addView(make(context, "_free"))
                }
                field(context, "", true)
                field(context, "_free", false)
                column
            }
        val group = screen as ViewGroup
        check("views-ignore-texts", screen, listOf("toggle", "chip", "checked", "spinner", "picker", "field")) {
            for (index in 0 until group.childCount) {
                when (val view = group.getChildAt(index)) {
                    is ToggleButton -> view.isChecked = true
                    is Chip -> view.isChecked = true
                    is CheckedTextView -> view.isChecked = true
                    is Spinner -> view.setSelection(1)
                    is NumberPicker -> view.value = 25
                    is TextInputLayout -> view.editText?.setText("Hello there")
                }
            }
        }
    }

    private companion object {
        val PLACE = setOf("x", "y", "width", "height")
    }
}
