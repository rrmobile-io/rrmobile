package io.rrmobile.demo.views.catalog.graphics

import android.graphics.BlendMode
import android.graphics.ColorMatrix
import android.graphics.ColorMatrixColorFilter
import android.graphics.Paint
import android.graphics.RenderEffect
import android.graphics.Shader
import android.os.Build
import android.os.Bundle
import android.view.View
import androidx.core.content.ContextCompat
import androidx.core.view.isVisible
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatGfxBinding
import io.rrmobile.demo.views.ui.dp
import kotlin.math.roundToInt

/**
 * GFX-08 and GFX-09: the effects and transforms a layout cannot set. The rest, such as alpha,
 * rotation and scale, are attributes in the two layouts.
 */
internal class Effects(binding: ViewsCatGfxBinding, state: Bundle?) : GraphicsPart {

    private val row = binding.gfx09
    private var taps = state?.getInt(KEY_TAPS) ?: 0

    init {
        val context = binding.root.context
        val effects = binding.gfx08
        val canBlur = Build.VERSION.SDK_INT >= Build.VERSION_CODES.S

        // GFX-08.
        if (canBlur) {
            val radius = context.dp(4f)
            effects.gfx08Blur.setRenderEffect(RenderEffect.createBlurEffect(radius, radius, Shader.TileMode.CLAMP))
        } else {
            effects.gfx08Note.isVisible = true
            effects.gfx08Note.text = "Android ${Build.VERSION.RELEASE} cannot blur: the blur sample is drawn sharp. " +
                "It needs Android 12 or later."
        }
        // The view is drawn into a layer, and the layer is drawn with this paint, which takes
        // the color out of it.
        val gray = Paint().apply { colorFilter = ColorMatrixColorFilter(ColorMatrix().apply { setSaturation(0f) }) }
        effects.gfx08LayerGray.setLayerType(View.LAYER_TYPE_HARDWARE, gray)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val orange = ContextCompat.getColor(context, R.color.views_cat_gfx_orange)
            effects.gfx08ShadowColor.outlineSpotShadowColor = orange
            effects.gfx08ShadowColor.outlineAmbientShadowColor = orange
        }

        // GFX-09. A camera close to the view makes the turn around the X and Y axis look deep.
        val camera = 800f * context.resources.displayMetrics.density
        row.gfx09RotationX.cameraDistance = camera
        row.gfx09RotationY.cameraDistance = camera
        row.gfx09Clip.clipToOutline = true
        if (canBlur) {
            row.gfx09RenderEffect.setRenderEffect(RenderEffect.createBlurEffect(12f, 12f, Shader.TileMode.CLAMP))
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            // The disc's layer is mixed with the picture under it instead of covering it.
            row.gfx09BlendMode.setLayerType(View.LAYER_TYPE_HARDWARE, Paint().apply { blendMode = BlendMode.DIFFERENCE })
        }
        if (!canBlur) {
            row.gfx09Note.isVisible = true
            row.gfx09Note.text = "Android ${Build.VERSION.RELEASE} has no render effects: that sample is drawn sharp. " +
                "They need Android 12 or later." +
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) " The blend mode needs Android 10: the disc covers the picture." else ""
        }

        row.gfx09Turn.keepFromBackGesture()
        row.gfx09Turn.addOnChangeListener { _, value, _ -> turn(value) }
        turn(row.gfx09Turn.value)
        row.gfx09Turning.setOnClickListener {
            taps++
            showTaps()
        }
        showTaps()
    }

    override fun save(state: Bundle) = state.putInt(KEY_TAPS, taps)

    private fun turn(degrees: Float) {
        row.gfx09Turning.rotation = degrees
        row.gfx09TurnCaption.text = "Turn the block: rotation = ${degrees.roundToInt()} degrees"
    }

    private fun showTaps() {
        row.gfx09Taps.text = "Taps on the block: $taps"
    }

    private companion object {
        const val KEY_TAPS = "gfx_09_taps"
    }
}
