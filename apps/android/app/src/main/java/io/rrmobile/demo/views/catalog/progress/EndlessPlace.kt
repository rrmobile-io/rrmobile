package io.rrmobile.demo.views.catalog.progress

import android.content.Context
import android.util.AttributeSet
import android.view.LayoutInflater
import android.view.View
import android.widget.FrameLayout
import androidx.core.view.children
import androidx.core.view.isVisible
import io.rrmobile.demo.R

/**
 * The place of a sample that moves without end. The sample is what the layout puts inside this
 * view. While the endless samples are switched off the sample is gone and the place says
 * "Switched off" instead. Give it a fixed height, so the page does not jump when the switch is
 * used. It is the twin of Endless in the Compose section.
 */
class EndlessPlace @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : FrameLayout(context, attrs) {

    private val offLabel: View =
        LayoutInflater.from(context).inflate(R.layout.views_cat_prg_switched_off, this, false)

    /** Whether the sample is on the page. It is not until the section says so. */
    var running: Boolean = false
        set(value) {
            field = value
            show()
        }

    override fun onFinishInflate() {
        super.onFinishInflate()
        addView(offLabel)
        show()
    }

    private fun show() {
        children.forEach { child -> child.isVisible = (child === offLabel) != running }
    }
}
