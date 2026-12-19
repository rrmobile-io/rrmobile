package io.rrmobile.demo.views.catalog.animation

import android.os.Bundle
import android.view.View
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatAniBinding
import io.rrmobile.demo.views.catalog.components.SectionFragment

private const val KEY_ROWS = "ani_rows"

/**
 * Catalog section ANI of the Views catalog: animation. Rows ANI-01 to ANI-10 show what the same
 * rows of the Compose catalog show, with the animation APIs of Views; rows ANI-V01 to ANI-V08
 * show the APIs only Views have: the old view animations, state list animators, layout
 * animations, Material's motion, MotionLayout, circular reveals and the view animators.
 *
 * Nothing here moves until it is asked to. What repeats without end, the pulsing dot of ANI-06
 * and the ViewFlipper of ANI-V07 that flips by itself, is behind a switch that is off at first.
 * The animations are slower than an app would make them, so that the frames between the start
 * and the end can be seen.
 *
 * What a row shows is written in its layout, views_cat_ani_01.xml and so on; what it does is in
 * the files of this package, one class a row. Each row keeps where things came to rest when the
 * activity is made again.
 */
class AnimationSectionFragment : SectionFragment(title = "Animation", route = "animation", content = R.layout.views_cat_ani) {

    private var rows: List<AniRow> = emptyList()

    // What the rows showed when their views went away, for views that are made again.
    private var kept = Bundle()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        savedInstanceState?.getBundle(KEY_ROWS)?.let { kept = it }
    }

    override fun onSectionCreated(content: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatAniBinding.bind(content)
        val saved = kept
        rows = listOf(
            VisibilityRow(binding.ani01, saved),
            ContentSwapRow(binding.ani02, saved),
            CrossfadeRow(binding.ani03, saved),
            AnimatedValuesRow(binding.ani04, saved),
            LayoutChangesRow(binding.ani05, saved),
            AnimatorSetRow(binding.ani06, saved),
            SharedElementsRow(binding.ani07, childFragmentManager, saved),
            SeekRow(binding.ani08, saved),
            PhysicsRow(binding.ani09, saved),
            AnimationsOffRow(binding.ani10, saved),
            ViewAnimationsRow(binding.aniV01, saved),
            StateListAnimatorRow(binding.aniV02, saved),
            LayoutAnimationRow(binding.aniV03, saved),
            MaterialMotionRow(binding.aniV04, saved),
            MotionLayoutRow(binding.aniV05, saved),
            CircularRevealRow(binding.aniV06, saved),
            ViewAnimatorsRow(binding.aniV07, saved),
            CarouselRow(binding.aniV08, saved),
        )
    }

    override fun onViewStateRestored(savedInstanceState: Bundle?) {
        super.onViewStateRestored(savedInstanceState)
        rows.forEach { it.restored() }
    }

    override fun onResume() {
        super.onResume()
        rows.forEach { it.resumed() }
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putBundle(KEY_ROWS, current())
    }

    override fun onDestroyView() {
        kept = current()
        rows.forEach { it.destroy() }
        rows = emptyList()
        super.onDestroyView()
    }

    private fun current(): Bundle = if (rows.isEmpty()) kept else Bundle().also { out -> rows.forEach { it.save(out) } }
}
