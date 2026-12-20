package io.rrmobile.demo.views.catalog.navigation

import android.os.Bundle
import android.view.View
import androidx.core.view.isVisible
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentManager
import androidx.fragment.app.commit
import com.google.android.material.transition.MaterialFadeThrough
import com.google.android.material.transition.MaterialSharedAxis
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatNav20Binding
import io.rrmobile.demo.databinding.ViewsCatNav20PageBinding
import io.rrmobile.demo.views.catalog.components.choices
import io.rrmobile.demo.views.ui.themeColor
import com.google.android.material.R as MaterialR

/*
 * Row NAV-20: pages in a frame, each a fragment on the section's own back stack, with the
 * transition the chips pick.
 */

private const val TRANSITION_SLIDE = 1
private const val TRANSITION_FADE = 2
private const val TRANSITION_SHARED_AXIS = 3
private const val TRANSITION_FADE_THROUGH = 4

/** NAV-20: a new first page for each transition, so each choice starts from page 1. */
internal fun Fragment.setUpTransitions(row: ViewsCatNav20Binding, state: Bundle) {
    val manager = childFragmentManager
    var shown = if (manager.findFragmentById(R.id.nav_20_host) == null) -1 else state.getInt(KEY_TRANSITION, TRANSITION_SLIDE)
    row.nav20Transition.choices(selected = state.getInt(KEY_TRANSITION, TRANSITION_SLIDE)) { choice ->
        if (choice == shown) return@choices
        shown = choice
        state.putInt(KEY_TRANSITION, choice)
        if (manager.backStackEntryCount > 0) {
            manager.popBackStack(manager.getBackStackEntryAt(0).id, FragmentManager.POP_BACK_STACK_INCLUSIVE)
        }
        manager.commit {
            setReorderingAllowed(true)
            replace(R.id.nav_20_host, NavTransitionPageFragment.create(number = 1, transition = choice))
        }
    }
}

/**
 * One page of NAV-20. Slide and fade are animators the transaction is given
 * (setCustomAnimations); the two Material transitions belong to the fragments, which carry
 * them from the moment they are made.
 */
class NavTransitionPageFragment : Fragment(R.layout.views_cat_nav_20_page) {

    private val number: Int get() = requireArguments().getInt(ARG_NUMBER)
    private val transition: Int get() = requireArguments().getInt(ARG_TRANSITION)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        when (transition) {
            TRANSITION_SHARED_AXIS -> {
                // Forward when this page comes or the next one covers it, backward on the way back.
                enterTransition = MaterialSharedAxis(MaterialSharedAxis.X, true)
                exitTransition = MaterialSharedAxis(MaterialSharedAxis.X, true)
                reenterTransition = MaterialSharedAxis(MaterialSharedAxis.X, false)
                returnTransition = MaterialSharedAxis(MaterialSharedAxis.X, false)
            }
            TRANSITION_FADE_THROUGH -> {
                enterTransition = MaterialFadeThrough()
                exitTransition = MaterialFadeThrough()
                reenterTransition = MaterialFadeThrough()
                returnTransition = MaterialFadeThrough()
            }
        }
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatNav20PageBinding.bind(view)
        // Three colors in turn, so the page that leaves and the page that comes differ.
        val (color, onColor) = when (number % 3) {
            1 -> MaterialR.attr.colorPrimaryContainer to MaterialR.attr.colorOnPrimaryContainer
            2 -> MaterialR.attr.colorTertiaryContainer to MaterialR.attr.colorOnTertiaryContainer
            else -> MaterialR.attr.colorSurfaceContainerHighest to MaterialR.attr.colorOnSurface
        }
        view.setBackgroundColor(view.context.themeColor(color))
        binding.nav20PageTitle.text = "Page $number"
        binding.nav20PageTitle.setTextColor(view.context.themeColor(onColor))
        binding.nav20Back.isVisible = number > 1
        binding.nav20Back.setOnClickListener { parentFragmentManager.popBackStack() }
        binding.nav20Next.text = "Open page ${number + 1}"
        binding.nav20Next.setOnClickListener { openNext() }
    }

    private fun openNext() {
        val transition = transition
        parentFragmentManager.commit {
            setReorderingAllowed(true)
            when (transition) {
                TRANSITION_SLIDE -> setCustomAnimations(
                    R.animator.views_cat_nav_slide_in_right,
                    R.animator.views_cat_nav_slide_out_left,
                    R.animator.views_cat_nav_slide_in_left,
                    R.animator.views_cat_nav_slide_out_right,
                )
                TRANSITION_FADE -> setCustomAnimations(
                    R.animator.views_cat_nav_fade_in,
                    R.animator.views_cat_nav_fade_out,
                    R.animator.views_cat_nav_fade_in,
                    R.animator.views_cat_nav_fade_out,
                )
            }
            replace(R.id.nav_20_host, create(number = number + 1, transition = transition))
            addToBackStack(null)
        }
    }

    companion object {
        private const val ARG_NUMBER = "number"
        private const val ARG_TRANSITION = "transition"

        fun create(number: Int, transition: Int): NavTransitionPageFragment =
            NavTransitionPageFragment().apply {
                arguments = Bundle().apply {
                    putInt(ARG_NUMBER, number)
                    putInt(ARG_TRANSITION, transition)
                }
            }
    }
}

private const val KEY_TRANSITION = "nav20Transition"
