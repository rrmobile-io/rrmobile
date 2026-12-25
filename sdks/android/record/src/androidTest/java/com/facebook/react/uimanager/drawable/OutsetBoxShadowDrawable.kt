package com.facebook.react.uimanager.drawable

import android.graphics.BlurMaskFilter
import android.graphics.Canvas
import android.graphics.ColorFilter
import android.graphics.Paint
import android.graphics.PixelFormat
import android.graphics.RectF
import android.graphics.drawable.Drawable

/**
 * A stand-in for React Native's own class of the same name, with its private members: a box
 * shadow outside a view's box, blurred by a mask filter. The recorder knows it by its name
 * (feature spec 010, rule 25). The numbers are in points; the tests draw them as pixels.
 */
class OutsetBoxShadowDrawable(
    private val shadowColor: Int,
    private val offsetX: Float,
    private val offsetY: Float,
    private val blurRadius: Float,
    private val spread: Float,
) : Drawable() {
    private val paint =
        Paint().apply {
            color = shadowColor
            if (blurRadius > 0f) maskFilter = BlurMaskFilter(blurRadius, BlurMaskFilter.Blur.NORMAL)
        }

    override fun draw(canvas: Canvas) {
        val rect =
            RectF(bounds).apply {
                inset(-spread, -spread)
                offset(offsetX, offsetY)
            }
        canvas.drawRect(rect, paint)
    }

    override fun setAlpha(alpha: Int) = Unit

    override fun setColorFilter(colorFilter: ColorFilter?) = Unit

    @Deprecated("Deprecated in Java")
    override fun getOpacity(): Int = PixelFormat.TRANSLUCENT
}
