package io.rrmobile.android.internal.widgets

import android.view.View
import android.widget.CheckedTextView
import android.widget.ImageView
import android.widget.TextView
import io.rrmobile.android.internal.Wireframe
import io.rrmobile.android.internal.views.ViewReading
import io.rrmobile.android.internal.views.ViewSlots

/**
 * A `TextView`: its text or its hint, the drawables beside it, and the check mark of a
 * `CheckedTextView` (feature spec 007, rules 15 to 20 and 24).
 */
internal object TextWidget : Widget {
    override fun read(
        view: View,
        wireframe: Wireframe,
        reading: ViewReading,
    ): ViewParts? {
        if (view !is TextView) return null
        val parts = ViewParts()
        if (!view.text.isNullOrEmpty()) {
            val text = reading.part(view, ViewSlots.TEXT, Wireframe.TYPE_TEXT, 0f, 0f, 0f, 0f)
            if (reading.texts.text(view, text, reading)) {
                reading.box(view, text)
                val mask = reading.textMask()
                text.mask = mask
                // A text recorded paragraph by paragraph is masked in every paragraph (rule 17).
                text.children?.forEach { if (it.type == Wireframe.TYPE_TEXT) it.mask = mask }
                parts.main = text
            }
        } else if (!view.hint.isNullOrEmpty()) {
            val hint = reading.part(view, ViewSlots.HINT, Wireframe.TYPE_TEXT, 0f, 0f, 0f, 0f)
            if (reading.texts.hint(view, hint)) {
                reading.box(view, hint)
                hint.mask = reading.textMask(keywords = false)
                parts.main = hint
            }
        }
        parts.behind = compound(view, reading)
        if (view is CheckedTextView) parts.over = checkMark(view, reading)
        return parts
    }

    /**
     * The check mark of a `CheckedTextView`, which is a text and not a control (rule 24): its
     * drawable, read like a drawable beside a text (rule 19), where the view draws it. The view
     * places the mark each time it draws, by its gravity, padding and direction, so its bounds are
     * where it was last drawn, moved by the view's scroll position. Null when there is none.
     */
    private fun checkMark(
        view: CheckedTextView,
        reading: ViewReading,
    ): ArrayList<Wireframe>? {
        val drawable = view.checkMarkDrawable ?: return null
        if (drawable.bounds.isEmpty) return null
        val list = ArrayList<Wireframe>(1)
        reading
            .drawable(
                view,
                drawable,
                true,
                ViewSlots.CHECK_MARK,
                ViewSlots.MOST_CHECK_MARK,
                -view.scrollX.toFloat(),
                0f,
                1f,
                1f,
                list,
                view.checkMarkTintList,
            )
        return list.takeIf { it.isNotEmpty() }
    }

    /**
     * The drawables at the sides of the text, each where the view draws it (rule 19), placed in
     * the view. Null when it has none.
     */
    fun compound(
        view: TextView,
        reading: ViewReading,
    ): ArrayList<Wireframe>? {
        val drawables = view.compoundDrawables
        var out: ArrayList<Wireframe>? = null
        for (side in 0 until 4) {
            val drawable = drawables[side] ?: continue
            val bounds = drawable.bounds
            if (bounds.isEmpty) continue
            // Where TextView.onDraw moves the canvas to before it draws each one.
            val padLeft = view.compoundPaddingLeft
            val padTop = view.compoundPaddingTop
            val across = view.width - view.compoundPaddingRight - padLeft
            val down = view.height - view.compoundPaddingBottom - padTop
            val dx: Float
            val dy: Float
            when (side) {
                LEFT -> {
                    dx = view.paddingLeft.toFloat()
                    dy = padTop + (down - bounds.height()) / 2f
                }

                TOP -> {
                    dx = padLeft + (across - bounds.width()) / 2f
                    dy = view.paddingTop.toFloat()
                }

                RIGHT -> {
                    dx = (view.width - view.paddingRight - bounds.width()).toFloat()
                    dy = padTop + (down - bounds.height()) / 2f
                }

                else -> {
                    dx = padLeft + (across - bounds.width()) / 2f
                    dy = (view.height - view.paddingBottom - bounds.height()).toFloat()
                }
            }
            val list = out ?: ArrayList<Wireframe>(2).also { out = it }
            // An icon beside a text is what the view shows there: a picture is an image, as in an ImageView.
            reading
                .drawable(
                    view,
                    drawable,
                    true,
                    ViewSlots.COMPOUND + side * ViewSlots.PER_SIDE,
                    ViewSlots.PER_SIDE,
                    dx,
                    dy,
                    1f,
                    1f,
                    list,
                    view.compoundDrawableTintList,
                )
        }
        return out?.takeIf { it.isNotEmpty() }
    }

    // The order TextView.getCompoundDrawables gives them in.
    private const val LEFT = 0
    private const val TOP = 1
    private const val RIGHT = 2
}
