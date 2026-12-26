package io.rrmobile.android.internal.views

import android.view.View
import android.widget.AbsSeekBar
import android.widget.CalendarView
import android.widget.Checkable
import android.widget.DatePicker
import android.widget.EditText
import android.widget.NumberPicker
import android.widget.RatingBar
import android.widget.Spinner
import android.widget.TimePicker
import io.rrmobile.android.internal.PrivacyRules
import io.rrmobile.android.internal.widgets.MaterialTextFields

/**
 * Which views are inputs for the ignore marker and selector (specs/api/privacy.md, "Ignore";
 * specs/platforms/android.md, "Markers on views"). On any other view, ignore has no effect.
 */
internal object Inputs {
    /**
     * True for a view that takes input: an editor, a spinner, anything that can be checked (a
     * check box, a switch, a toggle button, a chip, a checked text, a checkable Material button
     * or card), a bar the user can set, any Material slider, and Android's pickers. A picker is
     * one input with the editors and lists inside it.
     */
    fun takesInput(
        view: View,
        trait: Int,
    ): Boolean =
        view is EditText || view is Spinner || view is Checkable ||
            (view is AbsSeekBar && !(view is RatingBar && view.isIndicator)) ||
            trait and ViewTraits.ANY_SLIDER != 0 ||
            view is NumberPicker || view is DatePicker || view is TimePicker || view is CalendarView

    /**
     * True for a Material text field whose editor is ignored: the field draws the editor's
     * label, and holds its counter, its icons and its messages, which change with what is typed.
     */
    fun fieldIgnored(
        view: View,
        marks: ViewMarks,
        rules: PrivacyRules,
    ): Boolean {
        val editor =
            try {
                MaterialTextFields.editor(view)
            } catch (_: Throwable) {
                null
            } ?: return false
        val identifier = marks.identifier(editor)
        return marks.markers(editor) and ViewMarks.IGNORE != 0 ||
            (rules.flags(identifier) or marks.otherFlags(editor, identifier, rules)) and PrivacyRules.IGNORE != 0
    }
}
