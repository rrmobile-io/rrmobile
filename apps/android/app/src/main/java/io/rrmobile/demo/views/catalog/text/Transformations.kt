package io.rrmobile.demo.views.catalog.text

import android.graphics.Rect
import android.os.Bundle
import android.text.method.PasswordTransformationMethod
import android.text.method.ScrollingMovementMethod
import android.text.method.SingleLineTransformationMethod
import android.text.method.TransformationMethod
import android.view.MotionEvent
import android.view.View
import android.widget.TextView
import androidx.core.view.doOnLayout
import io.rrmobile.demo.databinding.ViewsCatTxtV05Binding
import io.rrmobile.demo.databinding.ViewsCatTxtV06Binding

private const val KEY_SCROLL_Y = "txt_v06_scroll_y"
private const val KEY_SCROLL_X = "txt_v06_scroll_x"

/**
 * TXT-V05: text views that show something else than they hold. Each sample gets its
 * transformation method here, and the line under it gets what getText() still returns.
 */
internal class Transformations(row: ViewsCatTxtV05Binding) : TextPart {

    init {
        row.txtV05Password.transformationMethod = PasswordTransformationMethod.getInstance()
        row.txtV05SingleLine.transformationMethod = SingleLineTransformationMethod.getInstance()
        row.txtV05LastFour.transformationMethod = LastFourDigitsTransformationMethod()

        stored(row.txtV05AllCaps, row.txtV05AllCapsStored)
        stored(row.txtV05Password, row.txtV05PasswordStored)
        stored(row.txtV05SingleLine, row.txtV05SingleLineStored)
        stored(row.txtV05LastFour, row.txtV05LastFourStored)
    }

    private fun stored(sample: TextView, line: TextView) {
        line.text = "getText(): ${sample.text}"
    }
}

/**
 * Shows only the last four digits of a number: every digit before them becomes a dot. Spaces
 * and other signs stay, so the number keeps its groups.
 */
internal class LastFourDigitsTransformationMethod : TransformationMethod {

    override fun getTransformation(source: CharSequence?, view: View?): CharSequence? {
        source ?: return null
        val hidden = source.count { it.isDigit() } - 4
        var digits = 0
        return buildString(source.length) {
            for (sign in source) {
                append(if (sign.isDigit() && digits++ < hidden) '•' else sign)
            }
        }
    }

    override fun onFocusChanged(
        view: View?,
        sourceText: CharSequence?,
        focused: Boolean,
        direction: Int,
        previouslyFocusedRect: Rect?,
    ) = Unit
}

/**
 * TXT-V06: two text views that scroll their own text with a ScrollingMovementMethod, one up
 * and down and one sideways. A text view does not keep how far it is scrolled, so this does.
 */
internal class ScrollingTexts(private val row: ViewsCatTxtV06Binding, state: Bundle?) : TextPart {

    init {
        listOf(row.txtV06Vertical, row.txtV06Horizontal).forEach { view ->
            view.movementMethod = ScrollingMovementMethod()
            // The page around the view scrolls too. A drag that starts in the view belongs to
            // the view.
            view.setOnTouchListener { touched, event ->
                if (event.actionMasked == MotionEvent.ACTION_DOWN) {
                    touched.parent?.requestDisallowInterceptTouchEvent(true)
                }
                false
            }
        }
        if (state != null) {
            val y = state.getInt(KEY_SCROLL_Y)
            val x = state.getInt(KEY_SCROLL_X)
            row.txtV06Vertical.doOnLayout { it.scrollTo(0, y) }
            row.txtV06Horizontal.doOnLayout { it.scrollTo(x, 0) }
        }
    }

    override fun save(state: Bundle) {
        state.putInt(KEY_SCROLL_Y, row.txtV06Vertical.scrollY)
        state.putInt(KEY_SCROLL_X, row.txtV06Horizontal.scrollX)
    }
}
