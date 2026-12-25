package com.facebook.react.views.text.internal.span

import android.text.TextPaint
import android.text.style.ClickableSpan
import android.view.View

/** A stand-in for the span React Native gives a text with `onPress` (0.89): it draws nothing. */
class ReactClickableSpan(
    val reactTag: Int,
) : ClickableSpan() {
    override fun onClick(view: View) = Unit

    override fun updateDrawState(ds: TextPaint) = Unit
}
