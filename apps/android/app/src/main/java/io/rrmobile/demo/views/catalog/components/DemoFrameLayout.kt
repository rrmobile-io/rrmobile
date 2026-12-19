package io.rrmobile.demo.views.catalog.components

import android.content.Context
import android.util.AttributeSet
import android.widget.FrameLayout
import androidx.appcompat.content.res.AppCompatResources
import io.rrmobile.demo.R

/**
 * A box with an outline and rounded corners that clips what it holds, for a demo that needs room
 * of its own: a list, a whole screen frame, a drawer. Give it `match_parent` width and a fixed
 * height. It is the twin of DemoFrame in the Compose catalog.
 */
class DemoFrameLayout @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : FrameLayout(context, attrs) {

    init {
        background = AppCompatResources.getDrawable(context, R.drawable.views_bg_demo_frame)
        foreground = AppCompatResources.getDrawable(context, R.drawable.views_fg_demo_frame)
        clipToOutline = true
    }
}
