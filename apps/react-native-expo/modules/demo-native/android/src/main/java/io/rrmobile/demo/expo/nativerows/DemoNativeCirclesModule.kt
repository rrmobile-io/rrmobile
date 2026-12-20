package io.rrmobile.demo.expo.nativerows

import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import expo.modules.kotlin.AppContext
import expo.modules.kotlin.modules.Module
import expo.modules.kotlin.modules.ModuleDefinition
import expo.modules.kotlin.viewevent.EventDispatcher
import expo.modules.kotlin.views.ExpoView

/**
 * Catalog row PLC-01: an Expo view that draws five circles on its own Canvas, the same as the
 * Android app's CirclesView. A tap moves their colors one place along and sends onShift.
 */
class DemoNativeCirclesView(context: Context, appContext: AppContext) :
    ExpoView(context, appContext) {
  private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
  private var shift = 0
  private val onShift by EventDispatcher()

  /** The colors of the circles, as ARGB integers. */
  var colors: IntArray = intArrayOf(0xFF121212.toInt())
    set(value) {
      if (!value.contentEquals(field)) {
        field = value
        invalidate()
      }
    }

  init {
    // A view group draws nothing of its own unless it is told to.
    setWillNotDraw(false)
    contentDescription = "Five circles drawn by a custom View"
    setOnClickListener {
      shift += 1
      invalidate()
      onShift(mapOf("shift" to shift))
    }
  }

  override fun onDraw(canvas: Canvas) {
    super.onDraw(canvas)
    if (colors.isEmpty()) return
    val count = 5
    val step = width / count.toFloat()
    val radius = minOf(step, height.toFloat()) * 0.4f
    for (index in 0 until count) {
      paint.color = colors[(index + shift) % colors.size]
      canvas.drawCircle(step * index + step / 2, height / 2f, radius, paint)
    }
  }
}

/** Catalog row PLC-01: the DemoNativeCircles view, with its colors and its onShift event. */
class DemoNativeCirclesModule : Module() {
  override fun definition() = ModuleDefinition {
    Name("DemoNativeCircles")

    View(DemoNativeCirclesView::class) {
      Events("onShift")
      // ARGB integers, from processColor in src/DemoNative.ts.
      Prop("colors") { view: DemoNativeCirclesView, colors: IntArray? ->
        if (colors != null && colors.isNotEmpty()) {
          view.colors = colors
        }
      }
    }
  }
}
