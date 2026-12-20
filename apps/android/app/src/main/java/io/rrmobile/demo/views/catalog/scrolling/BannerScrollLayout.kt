package io.rrmobile.demo.views.catalog.scrolling

import android.content.Context
import android.os.Bundle
import android.os.Parcelable
import android.util.AttributeSet
import android.view.View
import android.widget.LinearLayout
import androidx.core.os.BundleCompat
import androidx.core.view.NestedScrollingChild3
import androidx.core.view.NestedScrollingChildHelper
import androidx.core.view.NestedScrollingParent3
import androidx.core.view.NestedScrollingParentHelper
import androidx.core.view.ViewCompat
import androidx.core.view.children

/**
 * A column with a banner on top of a list, where the banner takes part in the list's scrolling
 * (SCR-07). It stands between the list and whatever scrolls around it:
 *
 * - On the way up, what is around goes first (the top bar collapses), then the banner shrinks to
 *   nothing, and only what is left moves the list.
 * - On the way down, the list goes first. When it is at its top the banner opens again, and what
 *   is left goes to what is around (the top bar opens).
 *
 * The banner is the first child, and its height in the layout is its full height. It is the same
 * as the NestedScrollConnection of the Compose catalog's row.
 */
class BannerScrollLayout @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : LinearLayout(context, attrs), NestedScrollingParent3, NestedScrollingChild3 {

    private val asParent = NestedScrollingParentHelper(this)
    private val asChild = NestedScrollingChildHelper(this).apply { isNestedScrollingEnabled = true }

    private val banner: View get() = getChildAt(0)
    private var fullHeight = 0
    private var bannerHeight: Int
        get() = banner.layoutParams.height
        set(value) {
            val change = value - banner.layoutParams.height
            if (change == 0) return
            banner.layoutParams.height = value
            // The list moves now, not at the next layout: the list measures a drag against its
            // own place on the screen, and has to see that place change while the drag is handled.
            children.drop(1).forEach { it.offsetTopAndBottom(change) }
            banner.requestLayout()
        }

    override fun onFinishInflate() {
        super.onFinishInflate()
        fullHeight = banner.layoutParams.height
    }

    // The list's side: this layout is what the list scrolls inside.

    override fun onStartNestedScroll(child: View, target: View, axes: Int, type: Int): Boolean =
        axes and ViewCompat.SCROLL_AXIS_VERTICAL != 0

    override fun onNestedScrollAccepted(child: View, target: View, axes: Int, type: Int) {
        asParent.onNestedScrollAccepted(child, target, axes, type)
        startNestedScroll(axes, type)
    }

    override fun onStopNestedScroll(target: View, type: Int) {
        asParent.onStopNestedScroll(target, type)
        stopNestedScroll(type)
    }

    /** Before the list moves. [dy] is above zero when the content goes up. */
    override fun onNestedPreScroll(target: View, dx: Int, dy: Int, consumed: IntArray, type: Int) {
        dispatchNestedPreScroll(dx, dy, consumed, null, type)
        val left = dy - consumed[1]
        if (left > 0) {
            val used = minOf(left, bannerHeight)
            bannerHeight -= used
            consumed[1] += used
        }
    }

    /** After the list has moved as far as it can. What it could not use is in [dyUnconsumed]. */
    override fun onNestedScroll(
        target: View,
        dxConsumed: Int,
        dyConsumed: Int,
        dxUnconsumed: Int,
        dyUnconsumed: Int,
        type: Int,
        consumed: IntArray,
    ) {
        var used = 0
        if (dyUnconsumed < 0) {
            used = maxOf(dyUnconsumed, bannerHeight - fullHeight)
            bannerHeight -= used
            consumed[1] += used
        }
        dispatchNestedScroll(dxConsumed, dyConsumed + used, dxUnconsumed, dyUnconsumed - used, null, type, consumed)
    }

    override fun onNestedScroll(target: View, dxConsumed: Int, dyConsumed: Int, dxUnconsumed: Int, dyUnconsumed: Int, type: Int) =
        onNestedScroll(target, dxConsumed, dyConsumed, dxUnconsumed, dyUnconsumed, type, IntArray(2))

    override fun getNestedScrollAxes(): Int = asParent.nestedScrollAxes

    // The other side: this layout scrolls inside what is around it, and passes the drag on.

    override fun setNestedScrollingEnabled(enabled: Boolean) {
        asChild.isNestedScrollingEnabled = enabled
    }

    override fun isNestedScrollingEnabled(): Boolean = asChild.isNestedScrollingEnabled

    override fun startNestedScroll(axes: Int, type: Int): Boolean = asChild.startNestedScroll(axes, type)

    override fun stopNestedScroll(type: Int) = asChild.stopNestedScroll(type)

    override fun hasNestedScrollingParent(type: Int): Boolean = asChild.hasNestedScrollingParent(type)

    override fun dispatchNestedPreScroll(dx: Int, dy: Int, consumed: IntArray?, offsetInWindow: IntArray?, type: Int): Boolean =
        asChild.dispatchNestedPreScroll(dx, dy, consumed, offsetInWindow, type)

    override fun dispatchNestedScroll(
        dxConsumed: Int,
        dyConsumed: Int,
        dxUnconsumed: Int,
        dyUnconsumed: Int,
        offsetInWindow: IntArray?,
        type: Int,
        consumed: IntArray,
    ) = asChild.dispatchNestedScroll(dxConsumed, dyConsumed, dxUnconsumed, dyUnconsumed, offsetInWindow, type, consumed)

    override fun dispatchNestedScroll(
        dxConsumed: Int,
        dyConsumed: Int,
        dxUnconsumed: Int,
        dyUnconsumed: Int,
        offsetInWindow: IntArray?,
        type: Int,
    ): Boolean = asChild.dispatchNestedScroll(dxConsumed, dyConsumed, dxUnconsumed, dyUnconsumed, offsetInWindow, type)

    // The banner's height is this view's state.

    override fun onSaveInstanceState(): Parcelable = Bundle().apply {
        putParcelable(KEY_SUPER, super.onSaveInstanceState())
        putInt(KEY_BANNER, bannerHeight)
    }

    override fun onRestoreInstanceState(state: Parcelable?) {
        val bundle = state as? Bundle
        super.onRestoreInstanceState(bundle?.let { BundleCompat.getParcelable(it, KEY_SUPER, Parcelable::class.java) })
        if (bundle != null) {
            banner.layoutParams.height = bundle.getInt(KEY_BANNER, fullHeight).coerceIn(0, fullHeight)
            banner.requestLayout()
        }
    }

    private companion object {
        const val KEY_SUPER = "super"
        const val KEY_BANNER = "banner"
    }
}
