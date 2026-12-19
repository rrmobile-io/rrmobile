package io.rrmobile.demo.views.catalog.layout

import android.os.Bundle
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.core.graphics.Insets
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsAnimationCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsCompat.Type
import androidx.core.view.insets.GradientProtection
import androidx.core.view.updateLayoutParams
import androidx.fragment.app.Fragment
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatLayInsetsBinding
import io.rrmobile.demo.sdk.Recording
import io.rrmobile.demo.views.ViewsBaseActivity
import io.rrmobile.demo.views.catalog.CatalogNavigator
import io.rrmobile.demo.views.catalog.ViewsCatalogActivity
import io.rrmobile.demo.views.catalog.components.choices
import io.rrmobile.demo.views.ui.themeColor
import kotlin.math.max
import kotlin.math.roundToInt
import com.google.android.material.R as MaterialR

/**
 * LAY-13 on a screen of its own: what each kind of window inset keeps clear. The tinted area is
 * the whole window, edge to edge. The outlined area is the content, moved in from the window's
 * edges by the insets chosen with the chips; with "None" the two are the same.
 *
 * The screen has no top bar, so it handles every inset itself. The field above the bottom edge
 * stays over the keyboard and the navigation bar whatever is chosen, and follows the keyboard
 * frame by frame while it opens and closes.
 */
class WindowInsetsFragment : Fragment(R.layout.views_cat_lay_insets) {

    /** The insets the window has now. While the keyboard moves they are those of its last frame. */
    private var insets: WindowInsetsCompat? = null

    /** True while the system animates an inset, which is how the keyboard opens and closes. */
    private var animating = false

    private var choice = SAFE_DRAWING

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatLayInsetsBinding.bind(view)
        val navigator = requireActivity() as CatalogNavigator
        binding.lay13Back.setOnClickListener { navigator.back() }
        binding.lay13Settings.setOnClickListener { (requireActivity() as ViewsBaseActivity).openSettings() }

        // A gradient in the page color behind the status bar, so its icons stay readable over
        // whatever the content draws there.
        val scrim = requireContext().themeColor(MaterialR.attr.colorSurface)
        binding.lay13Window.setProtections(listOf(GradientProtection(WindowInsetsCompat.Side.TOP, scrim)))

        binding.lay13Choice.choices(selected = SAFE_DRAWING) { index ->
            choice = index
            insets?.let { apply(binding, it) }
        }

        ViewCompat.setOnApplyWindowInsetsListener(view) { _, windowInsets ->
            // While the keyboard moves, its frames come through the animation callback below.
            if (!animating) apply(binding, windowInsets)
            windowInsets
        }
        ViewCompat.setWindowInsetsAnimationCallback(
            view,
            object : WindowInsetsAnimationCompat.Callback(DISPATCH_MODE_STOP) {
                override fun onPrepare(animation: WindowInsetsAnimationCompat) {
                    animating = true
                }

                override fun onProgress(
                    windowInsets: WindowInsetsCompat,
                    runningAnimations: List<WindowInsetsAnimationCompat>,
                ): WindowInsetsCompat {
                    apply(binding, windowInsets)
                    return windowInsets
                }

                override fun onEnd(animation: WindowInsetsAnimationCompat) {
                    animating = false
                    ViewCompat.getRootWindowInsets(view)?.let { apply(binding, it) }
                }
            },
        )
        // A fragment's view is added after the window got its insets, so it asks for them again.
        if (view.isAttachedToWindow) {
            ViewCompat.requestApplyInsets(view)
        } else {
            view.addOnAttachStateChangeListener(object : View.OnAttachStateChangeListener {
                override fun onViewAttachedToWindow(attached: View) {
                    attached.removeOnAttachStateChangeListener(this)
                    ViewCompat.requestApplyInsets(attached)
                }

                override fun onViewDetachedFromWindow(detached: View) = Unit
            })
        }
    }

    override fun onDestroyView() {
        super.onDestroyView()
        insets = null
        animating = false
    }

    override fun onResume() {
        super.onResume()
        Recording.screen("views/catalog/layout/insets", ViewsCatalogActivity.OWNER)
    }

    /** Moves the content in by the chosen insets, keeps the field clear, and shows every size. */
    private fun apply(binding: ViewsCatLayInsetsBinding, windowInsets: WindowInsetsCompat) {
        insets = windowInsets
        val chosen = chosenInsets(windowInsets)
        binding.lay13Content.updateLayoutParams<ViewGroup.MarginLayoutParams> {
            setMargins(chosen.left, chosen.top, chosen.right, chosen.bottom)
        }

        // What the keyboard or the navigation bar still covers of the content, below the field.
        val navigation = windowInsets.getInsets(Type.navigationBars())
        val keyboard = windowInsets.getInsets(Type.ime())
        val covered = max(0, max(navigation.bottom, keyboard.bottom) - chosen.bottom)
        if (binding.lay13KeyboardSpace.layoutParams.height != covered) {
            binding.lay13KeyboardSpace.updateLayoutParams { height = covered }
        }

        val gestures = windowInsets.getInsets(Type.systemGestures())
        binding.lay13SizeStatus.showSize(windowInsets.getInsets(Type.statusBars()).top)
        binding.lay13SizeNavigation.showSize(navigation.bottom)
        binding.lay13SizeCutout.showSize(windowInsets.getInsets(Type.displayCutout()).top)
        binding.lay13SizeKeyboard.showSize(keyboard.bottom)
        binding.lay13SizeGesturesLeft.showSize(gestures.left)
        binding.lay13SizeGesturesRight.showSize(gestures.right)
        binding.lay13SizeGesturesBottom.showSize(gestures.bottom)
    }

    /** The insets of the chosen chip, in the order of the chips. */
    private fun chosenInsets(windowInsets: WindowInsetsCompat): Insets {
        val safeDrawing = Type.systemBars() or Type.displayCutout() or Type.ime()
        val types = when (choice) {
            1 -> Type.statusBars()
            2 -> Type.navigationBars()
            3 -> Type.systemBars()
            4 -> Type.displayCutout()
            5 -> Type.ime()
            SAFE_DRAWING -> safeDrawing
            // Everything the system draws or takes touches on: where content is safe to tap.
            7 -> safeDrawing or Type.systemGestures() or Type.mandatorySystemGestures() or Type.tappableElement()
            8 -> Type.systemGestures()
            else -> return Insets.NONE
        }
        return windowInsets.getInsets(types)
    }

    private fun TextView.showSize(pixels: Int) {
        val size = "${(pixels / resources.displayMetrics.density).roundToInt()} dp"
        if (text.toString() != size) text = size
    }

    private companion object {
        /** The chip chosen at the start: the system bars, the display cutout and the keyboard. */
        const val SAFE_DRAWING = 6
    }
}
