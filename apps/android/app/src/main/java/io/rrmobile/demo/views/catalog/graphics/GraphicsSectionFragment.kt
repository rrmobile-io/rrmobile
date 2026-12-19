package io.rrmobile.demo.views.catalog.graphics

import android.graphics.Rect
import android.os.Bundle
import android.view.View
import androidx.core.view.ViewCompat
import androidx.core.view.doOnLayout
import com.google.android.material.slider.Slider
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatGfxBinding
import io.rrmobile.demo.views.catalog.components.SectionFragment

/**
 * Catalog section GFX of the Views catalog: images and graphics. Rows GFX-01 to GFX-13 show what
 * the same rows of the Compose catalog show, with the View widget that does the same job. Rows
 * GFX-V01 to GFX-V09 show the drawables and the canvas features only Views have.
 *
 * What a row shows is written in its layout, views_cat_gfx_01.xml and so on. The code here sets
 * what XML cannot say and makes the controls work:
 * - bundled, loaded, runtime and animated images (GFX-01 to GFX-06) in Images.kt,
 * - the views that draw in onDraw (GFX-07, GFX-08, GFX-V08) in Drawing.kt,
 * - effects and transforms (GFX-08, GFX-09) in Effects.kt,
 * - shapes built in code and the two surfaces (GFX-11 to GFX-13) in ShapesAndSurfaces.kt,
 * - the drawable rows (GFX-V01 to GFX-V07, GFX-V09) in Drawables.kt.
 */
class GraphicsSectionFragment : SectionFragment(title = "Images and graphics", route = "graphics", content = R.layout.views_cat_gfx) {

    private var parts: List<GraphicsPart> = emptyList()

    // What the parts saved when the view was last destroyed, for a view that is made again
    // while the fragment lives on.
    private var kept: Bundle? = null

    override fun onSectionCreated(content: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatGfxBinding.bind(content)
        val state = savedInstanceState ?: kept
        parts = listOf(
            BundledImages(binding),
            LoadedImages(binding, state),
            AnimatedVectors(binding.gfx06, state),
            Effects(binding, state),
            ShapesInCode(binding),
            Surfaces(binding.gfx13),
            DrawableRows(binding, state),
        )
    }

    override fun onResume() {
        super.onResume()
        parts.forEach { it.resume() }
    }

    override fun onPause() {
        parts.forEach { it.pause() }
        super.onPause()
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        if (parts.isEmpty()) kept?.let(outState::putAll) else parts.forEach { it.save(outState) }
    }

    override fun onDestroyView() {
        kept = Bundle().also { bundle -> parts.forEach { it.save(bundle) } }
        parts.forEach { it.destroy() }
        parts = emptyList()
        super.onDestroyView()
    }
}

/**
 * The code behind a few rows of the section. It is made when the section's view is made and
 * thrown away with it, so it may hold views.
 */
internal interface GraphicsPart {
    /** Writes what the views do not keep themselves when the activity is made again. */
    fun save(state: Bundle) = Unit

    /** The section is in front: things that move may move. */
    fun resume() = Unit

    /** The section is no longer in front: everything that moves stops. */
    fun pause() = Unit

    /** The section's view is going away. */
    fun destroy() = Unit
}

/**
 * Keeps a sideways drag on this slider from starting the system's back gesture: the sliders of
 * this section start close to the screen edge.
 */
internal fun Slider.keepFromBackGesture() {
    doOnLayout { ViewCompat.setSystemGestureExclusionRects(this, listOf(Rect(0, 0, width, height))) }
}
