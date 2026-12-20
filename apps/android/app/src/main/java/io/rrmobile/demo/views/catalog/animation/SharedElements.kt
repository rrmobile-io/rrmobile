package io.rrmobile.demo.views.catalog.animation

import android.content.Context
import android.content.res.ColorStateList
import android.graphics.Color
import android.os.Bundle
import android.view.View
import androidx.core.widget.ImageViewCompat
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentManager
import androidx.fragment.app.commit
import androidx.transition.ChangeBounds
import androidx.transition.ChangeImageTransform
import androidx.transition.ChangeTransform
import androidx.transition.Fade
import androidx.transition.Transition
import androidx.transition.TransitionSet
import com.google.android.material.transition.MaterialContainerTransform
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatAni07Binding
import io.rrmobile.demo.databinding.ViewsCatAni07DetailBinding
import io.rrmobile.demo.databinding.ViewsCatAni07ListBinding
import io.rrmobile.demo.views.catalog.components.choices
import io.rrmobile.demo.views.ui.themeColor
import com.google.android.material.R as MaterialR

private const val KEY_WITH = "ani_07_with"
private const val ARG_ITEM = "item"
private const val ARG_WITH = "with"

/** One product of ANI-07: its name, its icon, its square and the color of the icon on it. */
private class SharedItem(val name: String, val icon: Int, val square: Int, val onSquare: Int)

private val SharedItems = listOf(
    SharedItem("Linen shirt", R.drawable.ic_shopping_bag, R.drawable.views_cat_ani_07_square_1, MaterialR.attr.colorOnTertiaryContainer),
    SharedItem("Tote bag", R.drawable.ic_local_offer, R.drawable.views_cat_ani_07_square_2, MaterialR.attr.colorOnSecondary),
    SharedItem("Sunglasses", R.drawable.ic_visibility, R.drawable.views_cat_ani_07_square_3, MaterialR.attr.colorOnSurfaceInverse),
)

/**
 * ANI-07: shared elements between two fragments in a frame. A row of the list fragment opens
 * the detail fragment with a fragment transaction that names its square and its name with
 * `addSharedElement`; the detail fragment's shared element transition carries them over, and
 * the way back does the same. The chips pick the transition: a MaterialContainerTransform of the
 * whole row into the whole detail, or a TransitionSet of ChangeBounds, ChangeTransform and
 * ChangeImageTransform on the square and the name.
 *
 * The fragments live in the section's child fragment manager, which keeps the one shown when the
 * activity is made again. They are wired here when their views are made.
 */
internal class SharedElementsRow(
    private val row: ViewsCatAni07Binding,
    private val fragments: FragmentManager,
    saved: Bundle,
) : AniRow() {

    private var with = saved.getInt(KEY_WITH, 0)

    private val callbacks = object : FragmentManager.FragmentLifecycleCallbacks() {
        override fun onFragmentViewCreated(fm: FragmentManager, f: Fragment, v: View, savedInstanceState: Bundle?) = wire(f, v)
    }

    init {
        row.ani07With.choices(selected = with) { with = it }
        fragments.registerFragmentLifecycleCallbacks(callbacks, false)
        val shown = fragments.findFragmentById(R.id.ani_07_host)
        if (shown == null) {
            fragments.commit { replace(R.id.ani_07_host, AniSharedListFragment()) }
        } else {
            shown.view?.let { wire(shown, it) }
        }
    }

    override fun save(out: Bundle) = out.putInt(KEY_WITH, with)

    override fun destroy() = fragments.unregisterFragmentLifecycleCallbacks(callbacks)

    private fun wire(fragment: Fragment, view: View) {
        when (fragment) {
            is AniSharedListFragment -> {
                val list = ViewsCatAni07ListBinding.bind(view)
                val rows = listOf(
                    Triple(list.ani07Row1, list.ani07Square1, list.ani07Name1),
                    Triple(list.ani07Row2, list.ani07Square2, list.ani07Name2),
                    Triple(list.ani07Row3, list.ani07Square3, list.ani07Name3),
                )
                rows.forEachIndexed { index, (whole, square, name) ->
                    whole.setOnClickListener { go(AniSharedDetailFragment.of(index, with), whole, square, name) }
                }
                row.ani07State.text = "List screen"
            }
            is AniSharedDetailFragment -> {
                val detail = ViewsCatAni07DetailBinding.bind(view)
                val item = fragment.item
                detail.ani07Back.setOnClickListener {
                    go(AniSharedListFragment.of(with), detail.root, detail.ani07Square, detail.ani07Name)
                }
                row.ani07State.text = "Detail screen: ${SharedItems[item].name}"
            }
        }
    }

    /** Replaces the fragment shown with [next], carrying [whole] or [square] and [name] over to it. */
    private fun go(next: Fragment, whole: View, square: View, name: View) {
        if (fragments.isStateSaved) return
        val current = fragments.findFragmentById(R.id.ani_07_host) ?: return
        current.exitTransition = Fade().setDuration(SLOW)
        next.enterTransition = Fade().setDuration(SLOW)
        next.sharedElementEnterTransition = sharedTransition(whole.context, with)
        fragments.commit {
            setReorderingAllowed(true)
            if (with == 0) {
                addSharedElement(whole, whole.transitionName)
            } else {
                addSharedElement(square, square.transitionName)
                addSharedElement(name, name.transitionName)
            }
            replace(R.id.ani_07_host, next)
        }
    }
}

/** The transition that carries the shared elements over: see [SharedElementsRow]. */
private fun sharedTransition(context: Context, with: Int): Transition = if (with == 0) {
    MaterialContainerTransform().apply {
        drawingViewId = R.id.ani_07_host
        scrimColor = Color.TRANSPARENT
        setAllContainerColors(context.themeColor(MaterialR.attr.colorSurface))
        duration = SLOW
    }
} else {
    TransitionSet()
        .setOrdering(TransitionSet.ORDERING_TOGETHER)
        .addTransition(ChangeBounds())
        .addTransition(ChangeTransform())
        .addTransition(ChangeImageTransform())
        .setDuration(SLOW)
}

/** The list fragment of ANI-07. Its layout says it all; the row wires its clicks. */
class AniSharedListFragment : Fragment(R.layout.views_cat_ani_07_list) {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        arguments?.let { sharedElementEnterTransition = sharedTransition(requireContext(), it.getInt(ARG_WITH)) }
    }

    companion object {
        fun of(with: Int) = AniSharedListFragment().apply { arguments = Bundle().apply { putInt(ARG_WITH, with) } }
    }
}

/**
 * The detail fragment of ANI-07: one product, whose square, name and whole view carry the same
 * transition names as their twins in the list.
 */
class AniSharedDetailFragment : Fragment(R.layout.views_cat_ani_07_detail) {

    val item: Int get() = requireArguments().getInt(ARG_ITEM)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Set again when the fragment is made again, for the way back after a change of setting.
        sharedElementEnterTransition = sharedTransition(requireContext(), requireArguments().getInt(ARG_WITH))
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatAni07DetailBinding.bind(view)
        val shared = SharedItems[item]
        val number = item + 1
        binding.root.transitionName = "ani_07_row_$number"
        binding.ani07Square.transitionName = "ani_07_square_$number"
        binding.ani07Name.transitionName = "ani_07_name_$number"
        binding.ani07Square.setBackgroundResource(shared.square)
        binding.ani07Square.setImageResource(shared.icon)
        binding.ani07Square.contentDescription = shared.name
        ImageViewCompat.setImageTintList(binding.ani07Square, ColorStateList.valueOf(view.context.themeColor(shared.onSquare)))
        binding.ani07Name.text = shared.name
    }

    companion object {
        fun of(item: Int, with: Int) = AniSharedDetailFragment().apply {
            arguments = Bundle().apply {
                putInt(ARG_ITEM, item)
                putInt(ARG_WITH, with)
            }
        }
    }
}
