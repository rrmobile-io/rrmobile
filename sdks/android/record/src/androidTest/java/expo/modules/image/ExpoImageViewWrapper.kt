package expo.modules.image

import android.content.Context
import android.widget.FrameLayout
import expo.modules.image.records.SourceMap

/**
 * A stand-in for the view expo-image shows an image in. It keeps the sources the app gave the
 * image, and its two image views in a layout of its own (feature spec 010, rule 27).
 */
class ExpoImageViewWrapper(
    context: Context,
) : FrameLayout(context) {
    internal var sources: List<SourceMap> = emptyList()

    val firstView = ExpoImageView(context)
    val secondView = ExpoImageView(context)

    init {
        val layout = FrameLayout(context)
        layout.addView(firstView, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
        layout.addView(secondView, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
        addView(layout, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
    }
}
