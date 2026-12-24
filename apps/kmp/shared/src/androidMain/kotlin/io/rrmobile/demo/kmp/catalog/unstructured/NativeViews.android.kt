package io.rrmobile.demo.kmp.catalog.unstructured

import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.view.View
import android.widget.TextView
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.viewinterop.AndroidView

internal actual val nativeViewNames = NativeViewNames(
    api = "AndroidView",
    text = "TextView",
    custom = "A custom View",
    toolkit = "the View system",
)

@Composable
internal actual fun NativeText(text: String, color: Color, modifier: Modifier) {
    AndroidView(
        factory = { context -> TextView(context).apply { textSize = 16f } },
        update = {
            it.text = text
            it.setTextColor(color.toArgb())
        },
        modifier = modifier,
    )
}

@Composable
internal actual fun NativeCircles(colors: List<Color>, modifier: Modifier) {
    val argb = IntArray(colors.size) { colors[it].toArgb() }
    AndroidView(
        factory = { context -> CirclesView(context) },
        update = { it.colors = argb },
        modifier = modifier,
    )
}

/** A custom View that draws five circles on its own Canvas. A tap moves their colors one place along. */
private class CirclesView(context: Context) : View(context) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private var shift = 0

    /** The colors of the circles, as ARGB integers. */
    var colors: IntArray = intArrayOf(0xFF3F51B5.toInt())
        set(value) {
            if (!value.contentEquals(field)) {
                field = value
                invalidate()
            }
        }

    init {
        contentDescription = "Five circles drawn by a custom View"
        setOnClickListener {
            shift += 1
            invalidate()
        }
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val count = 5
        val step = width / count.toFloat()
        val radius = minOf(step, height.toFloat()) * 0.4f
        for (index in 0 until count) {
            paint.color = colors[(index + shift) % colors.size]
            canvas.drawCircle(step * index + step / 2, height / 2f, radius, paint)
        }
    }
}

/** Android has no SwiftUI. The row shows a notice and never calls this. */
@Composable
internal actual fun SwiftUiCard(modifier: Modifier) {
}
