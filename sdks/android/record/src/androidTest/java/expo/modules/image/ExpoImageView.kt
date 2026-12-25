package expo.modules.image

import android.content.Context
import android.widget.ImageView

/**
 * A stand-in for expo-image's image view: an `ImageView` that Glide draws in, which says whether
 * what it shows is a placeholder (feature spec 010, rule 27).
 */
class ExpoImageView(
    context: Context,
) : ImageView(context) {
    var isPlaceholder: Boolean = false

    init {
        scaleType = ScaleType.FIT_XY
    }
}
