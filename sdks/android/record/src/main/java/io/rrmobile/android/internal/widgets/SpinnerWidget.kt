package io.rrmobile.android.internal.widgets

import android.view.View
import android.view.ViewGroup
import android.widget.Spinner
import android.widget.TextView
import io.rrmobile.android.InputKind
import io.rrmobile.android.internal.Wireframe
import io.rrmobile.android.internal.text.hintSide
import io.rrmobile.android.internal.views.ViewReading
import io.rrmobile.android.internal.views.ViewSlots

/** A `Spinner`: an input of kind `select` that shows one chosen item (feature spec 007, rule 23). */
internal object SpinnerWidget : Widget {
    override fun read(
        view: View,
        wireframe: Wireframe,
        reading: ViewReading,
    ): ViewParts? {
        if (view !is Spinner) return null
        val parts = ViewParts()
        // The views of the item it shows are not recorded: the input's value says what they show.
        parts.leaf = true
        var left = view.paddingLeft.toFloat()
        var top = view.paddingTop.toFloat()
        var right = (view.width - view.paddingRight).toFloat()
        var bottom = (view.height - view.paddingBottom).toFloat()
        if (right <= left || bottom <= top) {
            left = 0f
            top = 0f
            right = view.width.toFloat()
            bottom = view.height.toFloat()
        }
        val input = reading.part(view, ViewSlots.TEXT, Wireframe.TYPE_INPUT, left, top, right, bottom)
        val label = textIn(view.selectedView, 0)
        // An item that is no text has no value the recorder can read.
        input.value = label?.text?.toString() ?: (view.selectedItem as? CharSequence)?.toString().orEmpty()
        input.inputKind = InputKind.Select
        input.put("inputType", InputKind.Select.key)
        input.mask = reading.inputMask(InputKind.Select, false)
        input.ignored = reading.ignored
        input.focused = view.isFocused
        if (label != null) {
            val style = LinkedHashMap<String, Any?>()
            reading.texts.style(label, label.currentTextColor, null, 0, style)
            // The value sits on the side the item's text does, such as the right in a right-to-left layout (feature spec 007, rule 23).
            val layout = label.layout
            if (layout != null && !style.containsKey("textAlign")) {
                hintSide(label, layout, label.text)?.takeIf { it.isNotEmpty() }?.let { style["textAlign"] = it }
            }
            if (style.isNotEmpty()) input.style = style
        }
        parts.main = input
        return parts
    }

    /** The first text inside the item a spinner shows. */
    private fun textIn(
        view: View?,
        depth: Int,
    ): TextView? {
        if (view is TextView) return view
        if (view !is ViewGroup || depth > 4) return null
        for (index in 0 until view.childCount) textIn(view.getChildAt(index), depth + 1)?.let { return it }
        return null
    }
}
