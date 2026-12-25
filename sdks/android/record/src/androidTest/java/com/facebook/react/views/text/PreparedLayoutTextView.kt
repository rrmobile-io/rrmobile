package com.facebook.react.views.text

import android.content.Context
import android.graphics.Canvas
import android.view.ViewGroup

/**
 * A stand-in for React Native's text view of 0.89: a view group, not a `TextView`, that draws
 * the layout of its prepared layout at its padding, moved down by the layout's vertical offset.
 */
class PreparedLayoutTextView(
    context: Context,
) : ViewGroup(context) {
    var preparedLayout: PreparedLayout? = null
        set(value) {
            field = value
            invalidate()
        }

    /** As React Native's: `hidden` cuts the text off at the view's padding box; null is `visible`. */
    var overflow: String? = null

    /** As React Native's: the whole text. */
    val text: CharSequence?
        get() = preparedLayout?.sourceText

    init {
        setWillNotDraw(false)
    }

    override fun onLayout(
        changed: Boolean,
        l: Int,
        t: Int,
        r: Int,
        b: Int,
    ) {}

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val prepared = preparedLayout ?: return
        canvas.save()
        if (overflow == "hidden") canvas.clipRect(0, 0, width, height)
        canvas.translate(paddingLeft.toFloat(), paddingTop + prepared.verticalOffset)
        prepared.layout.draw(canvas)
        canvas.restore()
    }
}
