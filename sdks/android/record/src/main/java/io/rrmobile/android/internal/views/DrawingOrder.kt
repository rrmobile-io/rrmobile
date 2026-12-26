package io.rrmobile.android.internal.views

import android.os.Build
import android.view.View
import android.view.ViewGroup

/** The order a view group draws its children in (feature spec 007, rule 4). */
internal object DrawingOrder {
    /**
     * The children of [group] in the order it draws them (rule 4), when that is not the order
     * it holds them in: a drawing order of the view's own, and a child that is raised above the
     * ones after it. Null when the two orders are the same.
     */
    fun ordered(
        group: ViewGroup,
        count: Int,
    ): ArrayList<View>? =
        try {
            drawingOrder(group, count)
        } catch (_: Throwable) {
            // A view may answer for a drawing order of its own only while it has one turned on, which
            // only the view itself can tell: AndroidX's ViewPager fails without a page transformer.
            // Android then draws the children in the order the view holds them.
            null
        }

    private fun drawingOrder(
        group: ViewGroup,
        count: Int,
    ): ArrayList<View>? {
        // Android says which child it draws at each place from Android 10 on.
        val asks = Build.VERSION.SDK_INT >= 29
        var differs = false
        for (index in 0 until count) {
            val child = group.getChildAt(index) ?: return null
            if (child.z != 0f || (asks && group.getChildDrawingOrder(index) != index)) {
                differs = true
                break
            }
        }
        if (!differs) return null
        // As ViewGroup does it: in drawing order, each child before the ones that are raised higher.
        val list = ArrayList<View>(count)
        for (index in 0 until count) {
            val at = if (asks) group.getChildDrawingOrder(index) else index
            val child = group.getChildAt(if (at in 0 until count) at else index) ?: return null
            val z = child.z
            var insert = list.size
            while (insert > 0 && list[insert - 1].z > z) insert--
            list.add(insert, child)
        }
        return list
    }
}
