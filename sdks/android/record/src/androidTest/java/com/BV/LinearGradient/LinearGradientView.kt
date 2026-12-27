// The package is the library's own: the SDK finds the view by its whole name.
@file:Suppress("ktlint:standard:package-name", "PackageNaming")

package com.BV.LinearGradient

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Shader
import android.view.View

/** A stand-in for the view of react-native-linear-gradient: what the app gave it is in private fields (feature spec 010, rule 32). */
@Suppress("unused")
class LinearGradientView(
    context: Context,
    private val mColors: IntArray,
    private val mLocations: FloatArray?,
    private val mAngle: Float = 45f,
    private val mUseAngle: Boolean = false,
    private val mBorderRadii: FloatArray = FloatArray(8),
) : View(context) {
    private val mStartPoint = floatArrayOf(0f, 0f)
    private val mEndPoint = floatArrayOf(1f, 0.5f)
    private val mAngleCenter = floatArrayOf(0.5f, 0.5f)

    override fun onDraw(canvas: Canvas) {
        val paint = Paint()
        paint.shader = LinearGradient(0f, 0f, width.toFloat(), height.toFloat(), Color.RED, Color.BLUE, Shader.TileMode.CLAMP)
        canvas.drawPaint(paint)
    }
}
