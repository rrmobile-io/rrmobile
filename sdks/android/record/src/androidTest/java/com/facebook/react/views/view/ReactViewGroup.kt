package com.facebook.react.views.view

import android.content.Context
import android.graphics.Canvas
import android.widget.FrameLayout

/**
 * A stand-in for React Native's view group: it does not let Android clip its children, and clips
 * them itself while its overflow is `hidden` or `scroll` (feature spec 010, rule 17).
 */
class ReactViewGroup(
    context: Context,
) : FrameLayout(context) {
    var overflow: String? = "visible"
        set(value) {
            field = value
            invalidate()
        }

    init {
        clipChildren = false
    }

    override fun dispatchDraw(canvas: Canvas) {
        if (overflow != "visible") canvas.clipRect(0, 0, width, height)
        super.dispatchDraw(canvas)
    }
}
