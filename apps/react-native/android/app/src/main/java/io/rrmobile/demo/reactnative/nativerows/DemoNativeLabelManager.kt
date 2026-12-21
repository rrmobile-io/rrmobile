package io.rrmobile.demo.reactnative.nativerows

import android.graphics.Color
import android.view.Gravity
import androidx.appcompat.widget.AppCompatTextView
import com.facebook.react.module.annotations.ReactModule
import com.facebook.react.uimanager.SimpleViewManager
import com.facebook.react.uimanager.ThemedReactContext
import com.facebook.react.uimanager.ViewManagerDelegate
import com.facebook.react.viewmanagers.DemoNativeLabelManagerDelegate
import com.facebook.react.viewmanagers.DemoNativeLabelManagerInterface

/**
 * Catalog row PLC-01: a TextView of the app's own, used from TypeScript as DemoNativeLabel. Its
 * props come through the delegate codegen wrote from src/native/DemoNativeLabelNativeComponent.ts.
 */
@ReactModule(name = DemoNativeLabelManager.NAME)
class DemoNativeLabelManager :
    SimpleViewManager<AppCompatTextView>(), DemoNativeLabelManagerInterface<AppCompatTextView> {
  private val delegate = DemoNativeLabelManagerDelegate(this)

  override fun getDelegate(): ViewManagerDelegate<AppCompatTextView> = delegate

  override fun getName(): String = NAME

  override fun createViewInstance(context: ThemedReactContext): AppCompatTextView =
      AppCompatTextView(context).apply {
        textSize = DEFAULT_SIZE
        maxLines = 2
        gravity = Gravity.CENTER_VERTICAL or Gravity.START
        textAlignment = AppCompatTextView.TEXT_ALIGNMENT_VIEW_START
      }

  override fun setText(view: AppCompatTextView, value: String?) {
    view.text = value.orEmpty()
  }

  override fun setTextColor(view: AppCompatTextView, value: Int?) {
    view.setTextColor(value ?: Color.BLACK)
  }

  override fun setFontSize(view: AppCompatTextView, value: Float) {
    view.textSize = if (value > 0f) value else DEFAULT_SIZE
  }

  companion object {
    const val NAME = "DemoNativeLabel"
    private const val DEFAULT_SIZE = 16f
  }
}
