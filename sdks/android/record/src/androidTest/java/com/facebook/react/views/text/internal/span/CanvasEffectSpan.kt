package com.facebook.react.views.text.internal.span

import android.graphics.Canvas
import android.text.Layout

/**
 * A stand-in for React Native's own class of the same name (0.89): a span that draws on the text
 * after its letters. The recorder knows it by its name (feature spec 010, rule 24).
 */
abstract class CanvasEffectSpan {
    open fun onDraw(
        start: Int,
        end: Int,
        canvas: Canvas,
        layout: Layout,
    ) = Unit
}
