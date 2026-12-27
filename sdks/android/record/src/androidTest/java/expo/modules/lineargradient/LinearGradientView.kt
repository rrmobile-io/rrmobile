package expo.modules.lineargradient

import android.content.Context
import android.view.View

/** A stand-in for the view of expo-linear-gradient, whose fields have other names (feature spec 010, rule 32). */
@Suppress("unused")
class LinearGradientView(
    context: Context,
    private val mColors: IntArray?,
) : View(context) {
    private val mLocations: FloatArray? = null
    private val mStartPos = floatArrayOf(0.5f, 0f)
    private val mEndPos = floatArrayOf(0.5f, 1f)
    private val mBorderRadii = FloatArray(8)
}
