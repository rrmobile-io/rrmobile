package io.rrmobile.demo.flutter

import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.util.TypedValue
import android.view.View
import android.widget.TextView
import androidx.compose.ui.platform.ComposeView
import androidx.compose.ui.platform.ViewCompositionStrategy
import androidx.fragment.app.FragmentActivity
import androidx.lifecycle.setViewTreeLifecycleOwner
import androidx.lifecycle.setViewTreeViewModelStoreOwner
import androidx.savedstate.setViewTreeSavedStateRegistryOwner
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

// The app's own native views, shown inside Flutter screens as platform views. They hold
// made-up text only. Their creation parameters come with the StandardMessageCodec.

/** The creation parameters as a map, or an empty map. */
private fun Any?.params(): Map<*, *> = this as? Map<*, *> ?: emptyMap<Any, Any>()

/** PLC-01, PLC-F01 and SDK-F03: a plain TextView with the text, color and size Flutter sends. */
class NativeLabelFactory : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
  override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
    val params = args.params()
    val view =
        TextView(context).apply {
          text = params["text"] as? String ?: ""
          (params["textColor"] as? Number)?.let { setTextColor(it.toInt()) }
          val size = (params["fontSize"] as? Number)?.toFloat() ?: 16f
          setTextSize(TypedValue.COMPLEX_UNIT_DIP, size)
          gravity = android.view.Gravity.CENTER_VERTICAL
        }
    return SimplePlatformView(view)
  }
}

/** PLC-01: a View that draws five circles in onDraw, and reports each tap on its channel. */
class NativeCirclesFactory(private val messenger: BinaryMessenger) :
    PlatformViewFactory(StandardMessageCodec.INSTANCE) {
  override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
    val colors =
        (args.params()["colors"] as? List<*>)?.mapNotNull { (it as? Number)?.toInt() }.orEmpty()
    val channel = MethodChannel(messenger, "io.rrmobile.demo/native-circles/$viewId")
    val view = CirclesView(context, colors.toIntArray()) { shift -> channel.invokeMethod("shift", shift) }
    return SimplePlatformView(view)
  }
}

/** A View that draws five circles on its own Canvas. A tap moves their colors one place along. */
class CirclesView(
    context: Context,
    private val colors: IntArray,
    private val onShift: (Int) -> Unit,
) : View(context) {
  private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
  private var shift = 0

  init {
    contentDescription = "Five circles drawn by a custom View"
    setOnClickListener {
      shift += 1
      invalidate()
      onShift(shift)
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

/**
 * PLC-02: a small Compose screen in a ComposeView. The activity's lifecycle, saved state and
 * view models are set on the view itself, because the view may be drawn away from the
 * activity's own views.
 */
class NativeScreenFactory(private val activity: FragmentActivity) :
    PlatformViewFactory(StandardMessageCodec.INSTANCE) {
  override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
    val title = args.params()["title"] as? String ?: "A Compose screen"
    val view =
        ComposeView(context).apply {
          setViewTreeLifecycleOwner(activity)
          setViewTreeSavedStateRegistryOwner(activity)
          setViewTreeViewModelStoreOwner(activity)
          setViewCompositionStrategy(ViewCompositionStrategy.DisposeOnDetachedFromWindow)
          setContent { DemoTheme { EmbeddedScreen(title) } }
        }
    return object : PlatformView {
      override fun getView(): View = view

      override fun dispose() = view.disposeComposition()
    }
  }
}

/** A platform view that is one View and needs nothing done when it goes. */
private class SimplePlatformView(private val view: View) : PlatformView {
  override fun getView(): View = view

  override fun dispose() {}
}
