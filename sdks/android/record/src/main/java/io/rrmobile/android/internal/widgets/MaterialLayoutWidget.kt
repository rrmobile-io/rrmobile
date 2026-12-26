package io.rrmobile.android.internal.widgets

import android.graphics.drawable.Drawable
import android.view.View
import android.view.ViewGroup
import io.rrmobile.android.internal.RecordingCanvas
import io.rrmobile.android.internal.Reflection
import io.rrmobile.android.internal.Wireframe
import io.rrmobile.android.internal.drawing.PlatformPaths
import io.rrmobile.android.internal.views.ViewReading
import io.rrmobile.android.internal.views.ViewSlots
import io.rrmobile.android.internal.views.ViewTraits

/**
 * What two layouts of Material Components draw in code over the views inside them (feature spec
 * 007, rule 30): the label of a `TextInputLayout` and the line under a filled one, and the title
 * and the scrim of a `CollapsingToolbarLayout`.
 *
 * A text drawn in code is otherwise left out. These two are what a screen is read by, so the
 * helper that draws them draws into the recorder's canvas, which keeps the letters with their
 * place, size and color: the text is recorded where and as large as the library draws it.
 *
 * Material keeps the helper, the two lines and the state of the scrim in fields that are not
 * public. They are read by name, each looked up once ([Reflection]), and consumer-rules.pro keeps
 * the names in a shrunk app. A field that cannot be read leaves that one detail out.
 */
internal class MaterialLayoutWidget : Widget {
    private val fields = Reflection()

    /** Only the letters it was asked to draw are read, so it needs no room for paths. */
    private val canvas = RecordingCanvas(PlatformPaths, longest = 0)

    override fun read(
        view: View,
        wireframe: Wireframe,
        reading: ViewReading,
    ): ViewParts? {
        val trait = reading.trait
        if (trait and (ViewTraits.TEXT_FIELD or ViewTraits.COLLAPSING) == 0) return null
        val parts = ViewParts()
        try {
            if (trait and ViewTraits.TEXT_FIELD != 0) textField(view, parts, reading) else collapsing(view, parts, reading)
        } catch (_: Throwable) {
            // A release of Material that this recorder cannot read: the layout is recorded as any view.
        }
        return parts
    }

    /** A `TextInputLayout`: its label, then the line under it, both over the editor inside. */
    private fun textField(
        view: View,
        parts: ViewParts,
        reading: ViewReading,
    ) {
        val label = MaterialTextFields.label(view)
        val editor = MaterialTextFields.editor(view)
        if (!label.isNullOrEmpty()) {
            // The label is the editor's hint, which names the field: the keywords of the
            // identifier are about what is typed into it.
            val text =
                text(view, fields.get(view, "collapsingTextHelper"), ViewSlots.LABEL, label, reading.textMask(keywords = false), reading)
            if (text != null) {
                parts.over(text)
                reading.labelled = editor
            }
        }
        // A filled field has a line at its lower edge, and a second one over it while it is
        // focused. Each has the bounds the layout gave it when it last drew.
        (fields.get(view, "boxUnderlineDefault") as? Drawable)?.let { line ->
            val lines = ArrayList<Wireframe>(2)
            reading.drawable(view, line, false, ViewSlots.UNDERLINE, ViewSlots.MOST_UNDERLINE, 0f, 0f, 1f, 1f, lines)
            if (editor?.isFocused == true) {
                (fields.get(view, "boxUnderlineFocused") as? Drawable)?.let {
                    reading
                        .drawable(
                            view,
                            it,
                            false,
                            ViewSlots.UNDERLINE + ViewSlots.MOST_UNDERLINE,
                            ViewSlots.MOST_UNDERLINE,
                            0f,
                            0f,
                            1f,
                            1f,
                            lines,
                        )
                }
            }
            for (part in lines) parts.over(part)
        }
    }

    /**
     * A `CollapsingToolbarLayout`: its scrim, which it draws under its toolbar and over every
     * view before it, and its title and subtitle, over everything.
     */
    private fun collapsing(
        view: View,
        parts: ViewParts,
        reading: ViewReading,
    ) {
        val scrim = MaterialCollapsing.scrim(view)
        // How much of the scrim shows, from 0 to 255. The layout gives the drawable that
        // transparency each time it draws it, and does not draw it at 0.
        val alpha = fields.get(view, "scrimAlpha") as? Int
        if (scrim != null && alpha != null && alpha > 0) {
            val layers = ArrayList<Wireframe>(1)
            reading.drawable(view, scrim, false, ViewSlots.SCRIM, ViewSlots.MOST_SCRIM, 0f, 0f, 1f, 1f, layers)
            if (layers.isNotEmpty()) {
                val toolbar = toolbarIn(view)
                if (toolbar != null) {
                    parts.between = layers
                    parts.beforeChild = toolbar
                } else {
                    for (layer in layers) parts.over(layer)
                }
            }
        }
        // The layout draws its title only while its toolbar has room for one, and keeps that to itself.
        if (MaterialCollapsing.titleEnabled(view) && fields.get(view, "drawCollapsingTitle") == true) {
            // The helper's field was renamed when the layout learned to draw a subtitle.
            val helper = fields.get(view, "collapsingTitleHelper") ?: fields.get(view, "collapsingTextHelper")
            text(view, helper, ViewSlots.LABEL, MaterialCollapsing.title(view), reading.textMask(), reading)?.let(parts::over)
            text(view, fields.get(view, "collapsingSubtitleHelper"), ViewSlots.SUBTITLE, null, reading.textMask(), reading)
                ?.let(parts::over)
        }
    }

    /** The view directly inside [layout] that is a toolbar: the layout draws its scrim under it. */
    private fun toolbarIn(layout: View): View? {
        if (layout !is ViewGroup) return null
        for (index in 0 until layout.childCount) {
            val child = layout.getChildAt(index) ?: continue
            if (child is android.widget.Toolbar || CompatToolbars.isToolbar(child)) return child
        }
        return null
    }

    /**
     * The text [helper] draws in [view], as a part of the view, masked by [mask]. Null when the
     * helper could not be read or draws no letters now. [whole] is the text it was given.
     */
    private fun text(
        view: View,
        helper: Any?,
        slot: Int,
        whole: CharSequence?,
        mask: Int,
        reading: ViewReading,
    ): Wireframe? {
        if (helper == null || !MaterialTexts.isHelper(helper)) return null
        canvas.reset(reading.density, view.width, view.height, ofView = true, texts = true)
        try {
            MaterialTexts.draw(helper, canvas)
        } catch (_: Throwable) {
            return null
        }
        val runs = canvas.texts
        if (runs.isNullOrEmpty()) return null
        val text = reading.part(view, slot, Wireframe.TYPE_TEXT, 0f, 0f, 0f, 0f)
        if (!reading.texts.drawn(runs, whole, text)) return null
        reading.box(view, text)
        text.mask = mask
        return text
    }
}
