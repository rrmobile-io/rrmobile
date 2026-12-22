package com.facebook.react.views.text.internal.span

import android.graphics.Color

/** How React Native draws a line on a text. A stand-in with the names of React Native's own. */
enum class TextDecorationStyle { SOLID, DOUBLE, DOTTED, DASHED, WAVY }

/** A stand-in for React Native's underline of 0.89, with its two private members. */
class ReactUnderlineSpan(
    private val color: Int = Color.TRANSPARENT,
    private val style: TextDecorationStyle = TextDecorationStyle.SOLID,
) : CanvasEffectSpan()

/** A stand-in for React Native's line through of 0.89, with its two private members. */
class ReactStrikethroughSpan(
    private val color: Int = Color.TRANSPARENT,
    private val style: TextDecorationStyle = TextDecorationStyle.SOLID,
) : CanvasEffectSpan()
