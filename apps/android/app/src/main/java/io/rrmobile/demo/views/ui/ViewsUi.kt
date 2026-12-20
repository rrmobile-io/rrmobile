package io.rrmobile.demo.views.ui

import android.content.Context
import android.graphics.drawable.ColorDrawable
import android.util.TypedValue
import android.view.View
import android.widget.ImageView
import androidx.annotation.AttrRes
import androidx.annotation.ColorInt
import androidx.core.graphics.Insets
import androidx.core.view.ViewCompat
import io.rrmobile.android.rrImageUrl
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.updatePadding
import androidx.fragment.app.Fragment
import coil3.load
import coil3.request.crossfade
import coil3.request.error
import coil3.request.placeholder
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsTopBarBinding
import io.rrmobile.demo.views.ViewsBaseActivity

/** [value] dp in pixels. */
fun Context.dp(value: Int): Int = (value * resources.displayMetrics.density + 0.5f).toInt()

/** [value] dp in pixels, as a float. */
fun Context.dp(value: Float): Float = value * resources.displayMetrics.density

/** A color of the theme, such as `com.google.android.material.R.attr.colorTertiary`. */
@ColorInt
fun Context.themeColor(@AttrRes attr: Int): Int {
    val value = TypedValue()
    theme.resolveAttribute(attr, value, true)
    return if (value.resourceId != 0) getColor(value.resourceId) else value.data
}

/**
 * Keeps a screen clear of the system bars, the display cutout and the keyboard. Every activity
 * of the app draws edge to edge, so each screen does this for its own root.
 *
 * [top] gets the top inset as padding: the app bar. [bottom] gets the bottom inset as padding,
 * the keyboard included: the scrolling content, or a bar at the bottom. The left and right
 * insets go on [root].
 */
fun applyWindowInsets(root: View, top: View?, bottom: View?) {
    val topPadding = top?.paddingTop ?: 0
    val bottomPadding = bottom?.paddingBottom ?: 0
    val leftPadding = root.paddingLeft
    val rightPadding = root.paddingRight
    ViewCompat.setOnApplyWindowInsetsListener(root) { _, insets ->
        val bars: Insets = insets.getInsets(
            WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.displayCutout(),
        )
        val keyboard = insets.getInsets(WindowInsetsCompat.Type.ime())
        root.updatePadding(left = leftPadding + bars.left, right = rightPadding + bars.right)
        top?.updatePadding(top = topPadding + bars.top)
        bottom?.updatePadding(bottom = bottomPadding + maxOf(bars.bottom, keyboard.bottom))
        insets
    }
    // A fragment's view is added after the window got its insets, so it asks for them again.
    if (root.isAttachedToWindow) {
        ViewCompat.requestApplyInsets(root)
    } else {
        root.addOnAttachStateChangeListener(object : View.OnAttachStateChangeListener {
            override fun onViewAttachedToWindow(view: View) {
                view.removeOnAttachStateChangeListener(this)
                ViewCompat.requestApplyInsets(view)
            }

            override fun onViewDetachedFromWindow(view: View) = Unit
        })
    }
}

/**
 * Sets up the top bar every screen uses (`@layout/views_top_bar`): the title, a back arrow when
 * [onBack] is given, and the button that opens the settings and SDK panel.
 */
fun Fragment.setUpTopBar(bar: ViewsTopBarBinding, title: CharSequence, onBack: (() -> Unit)?) {
    val toolbar = bar.viewsToolbar
    toolbar.title = title
    if (onBack != null) {
        toolbar.setNavigationIcon(R.drawable.ic_arrow_back)
        toolbar.navigationContentDescription = "Back"
        toolbar.setNavigationOnClickListener { onBack() }
    } else {
        toolbar.navigationIcon = null
    }
    toolbar.setOnMenuItemClickListener { item ->
        if (item.itemId == R.id.views_action_settings) {
            (requireActivity() as ViewsBaseActivity).openSettings()
            true
        } else {
            false
        }
    }
}

/**
 * Loads a network image with Coil. This is the one place where the Views side loads one, so the
 * recorder can be told the address of every picture here.
 *
 * The product renders have transparent backgrounds: give the ImageView the backdrop
 * `@drawable/views_bg_image_backdrop` as its background, which also shows while the picture
 * loads or when it fails.
 *
 * When the load fails the marker comes off, because the view no longer shows the picture at
 * that address: the recorder then records an image with no address, which a replay shows as an
 * empty image box. Left on, the replay would load the address itself and show whatever the
 * server answers, such as a "not found" picture of its own.
 */
fun ImageView.loadImage(url: String) {
    // Coil keeps the address to itself, so the recorder is told it here.
    rrImageUrl(url)
    val backdrop = ColorDrawable(0)
    load(url) {
        crossfade(true)
        placeholder(backdrop)
        error(backdrop)
        listener(onError = { _, _ -> rrImageUrl(null) })
    }
}
