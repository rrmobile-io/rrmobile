package io.rrmobile.demo.reactnative.nativerows

import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.view.View
import com.facebook.react.bridge.Arguments
import com.facebook.react.bridge.ReactContext
import com.facebook.react.bridge.ReadableArray
import com.facebook.react.bridge.WritableMap
import com.facebook.react.module.annotations.ReactModule
import com.facebook.react.uimanager.SimpleViewManager
import com.facebook.react.uimanager.ThemedReactContext
import com.facebook.react.uimanager.UIManagerHelper
import com.facebook.react.uimanager.ViewManagerDelegate
import com.facebook.react.uimanager.events.Event
import com.facebook.react.viewmanagers.DemoNativeCirclesManagerDelegate
import com.facebook.react.viewmanagers.DemoNativeCirclesManagerInterface

/**
 * A View of the app's own for catalog row PLC-01, the same as the Android app's CirclesView: it
 * draws five circles on its own Canvas, and a tap moves their colors one place along.
 */
class CirclesView(context: Context) : View(context) {
  private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
  private var shift = 0

  /** Called with the number of places the colors have moved, after each tap. */
  var onShift: ((Int) -> Unit)? = null

  /** The colors of the circles, as ARGB integers. */
  var colors: IntArray = intArrayOf(0xFF121212.toInt())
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
      onShift?.invoke(shift)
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

/** The event a tap on the circles sends to TypeScript, as onShift. */
private class ShiftEvent(surfaceId: Int, viewId: Int, private val shift: Int) :
    Event<ShiftEvent>(surfaceId, viewId) {
  override fun getEventName(): String = EVENT_NAME

  override fun getEventData(): WritableMap = Arguments.createMap().apply { putInt("shift", shift) }

  companion object {
    const val EVENT_NAME = "topShift"
  }
}

/** Catalog row PLC-01: the CirclesView, used from TypeScript as DemoNativeCircles. */
@ReactModule(name = DemoNativeCirclesManager.NAME)
class DemoNativeCirclesManager :
    SimpleViewManager<CirclesView>(), DemoNativeCirclesManagerInterface<CirclesView> {
  private val delegate = DemoNativeCirclesManagerDelegate(this)

  override fun getDelegate(): ViewManagerDelegate<CirclesView> = delegate

  override fun getName(): String = NAME

  override fun createViewInstance(context: ThemedReactContext): CirclesView =
      CirclesView(context).apply {
        onShift = { shift ->
          val reactContext = context as ReactContext
          UIManagerHelper.getEventDispatcherForReactTag(reactContext, id)
              ?.dispatchEvent(ShiftEvent(UIManagerHelper.getSurfaceId(reactContext), id, shift))
        }
      }

  override fun setColors(view: CirclesView, value: ReadableArray?) {
    if (value == null || value.size() == 0) return
    view.colors = IntArray(value.size()) { value.getInt(it) }
  }

  override fun getExportedCustomDirectEventTypeConstants(): MutableMap<String, Any> =
      (super.getExportedCustomDirectEventTypeConstants() ?: mutableMapOf()).apply {
        put(ShiftEvent.EVENT_NAME, mapOf("registrationName" to "onShift"))
      }

  companion object {
    const val NAME = "DemoNativeCircles"
  }
}
