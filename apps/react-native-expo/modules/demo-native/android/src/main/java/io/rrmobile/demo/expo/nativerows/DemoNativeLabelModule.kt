package io.rrmobile.demo.expo.nativerows

import android.content.Context
import android.graphics.Color
import android.view.Gravity
import androidx.appcompat.widget.AppCompatTextView
import expo.modules.kotlin.AppContext
import expo.modules.kotlin.modules.Module
import expo.modules.kotlin.modules.ModuleDefinition
import expo.modules.kotlin.views.ExpoView

/** Catalog row PLC-01: a TextView of the app's own, inside an Expo view. */
class DemoNativeLabelView(context: Context, appContext: AppContext) :
    ExpoView(context, appContext) {
  val label =
      AppCompatTextView(context).apply {
        textSize = DEFAULT_SIZE
        maxLines = 2
        gravity = Gravity.CENTER_VERTICAL or Gravity.START
        textAlignment = TEXT_ALIGNMENT_VIEW_START
      }

  init {
    addView(label, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
  }

  companion object {
    const val DEFAULT_SIZE = 16f
  }
}

/** Catalog row PLC-01: the DemoNativeLabel view, with its text, color and size. */
class DemoNativeLabelModule : Module() {
  override fun definition() = ModuleDefinition {
    Name("DemoNativeLabel")

    View(DemoNativeLabelView::class) {
      Prop("text") { view: DemoNativeLabelView, text: String? -> view.label.text = text.orEmpty() }
      // The color comes as an ARGB integer, from processColor in src/DemoNative.ts.
      Prop("textColor") { view: DemoNativeLabelView, color: Int? ->
        view.label.setTextColor(color ?: Color.BLACK)
      }
      Prop("fontSize") { view: DemoNativeLabelView, size: Float? ->
        view.label.textSize =
            if (size != null && size > 0f) size else DemoNativeLabelView.DEFAULT_SIZE
      }
    }
  }
}
