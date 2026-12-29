package io.rrmobile.android.internal.widgets

import android.os.Build
import android.text.InputType
import android.view.FocusFinder
import android.view.View
import android.view.ViewGroup
import android.view.inputmethod.EditorInfo
import android.widget.EditText
import java.util.WeakHashMap

/** What the keyboard of a text editor looks like, where its kind does not say it (feature spec 017, rules 39 to 43). */
internal class EditorKeys {
    /** What Android chose for an editor whose app chose nothing. It is known once the editor had the focus. */
    private val chosen = WeakHashMap<EditText, String>()

    /** What the return key of [view] does. Null for a plain one. */
    fun enterKey(
        view: EditText,
        type: Int,
    ): String? {
        val lines = InputType.TYPE_MASK_CLASS or InputType.TYPE_TEXT_FLAG_MULTI_LINE
        // An editor of several lines has a key for a new line, whatever action the app asked for.
        val isMultiLine = type and lines == InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_MULTI_LINE
        if (isMultiLine || view.imeOptions and EditorInfo.IME_FLAG_NO_ENTER_ACTION != 0) return null
        return when (view.imeOptions and EditorInfo.IME_MASK_ACTION) {
            EditorInfo.IME_ACTION_DONE -> DONE
            EditorInfo.IME_ACTION_GO -> "go"
            EditorInfo.IME_ACTION_NEXT -> NEXT
            EditorInfo.IME_ACTION_SEARCH -> "search"
            EditorInfo.IME_ACTION_SEND -> "send"
            EditorInfo.IME_ACTION_UNSPECIFIED -> if (leavesOnEnter(view, type)) usual(view) else null
            else -> null
        }
    }

    /**
     * The key Android chooses as the keyboard opens: next when a view that can take the focus comes after this
     * one, and done otherwise. Finding that view goes through the window, so it is done for the focused editor only.
     */
    private fun usual(view: EditText): String? {
        val root = view.rootView as? ViewGroup
        if (view.isFocused && root != null) {
            // Not View.focusSearch: a list answers that by laying out more of its rows.
            val next = FocusFinder.getInstance().findNextFocus(root, view, View.FOCUS_DOWN)
            chosen[view] = if (next != null) NEXT else DONE
        }
        return chosen[view]
    }

    /** Whether the return key leaves the editor, as TextView decides it. */
    private fun leavesOnEnter(
        view: EditText,
        type: Int,
    ): Boolean {
        val isSingleLine = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) view.isSingleLine else view.maxLines == 1
        if (isSingleLine) return true
        val variation = type and InputType.TYPE_MASK_VARIATION
        return type and InputType.TYPE_MASK_CLASS == InputType.TYPE_CLASS_TEXT &&
            (
                variation == InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS ||
                    variation == InputType.TYPE_TEXT_VARIATION_EMAIL_SUBJECT
            )
    }

    companion object {
        private const val NEXT = "next"
        private const val DONE = "done"

        /** The keys of an editor's keyboard, when they are not those of its kind. */
        fun keyboard(type: Int): String? =
            when {
                type and InputType.TYPE_MASK_CLASS != InputType.TYPE_CLASS_DATETIME -> null
                type and InputType.TYPE_MASK_VARIATION == InputType.TYPE_DATETIME_VARIATION_TIME -> "time"
                else -> "date"
            }
    }
}
