package io.rrmobile.android.internal.views

import android.graphics.RectF
import android.view.View
import android.view.ViewGroup
import android.widget.HorizontalScrollView
import android.widget.ScrollView
import io.rrmobile.android.internal.ViewWalk
import io.rrmobile.android.internal.Wireframe
import io.rrmobile.android.internal.round1
import io.rrmobile.android.internal.widgets.ViewParts
import java.util.WeakHashMap

/** Records the views inside a view group, and how the group scrolls them and cuts them off (feature spec 007). */
internal class ViewChildren(
    private val reading: ViewReading,
    private val looks: ViewLook,
    private val walk: ViewWalk,
) {
    private val reach = RectF()

    /** The views that were scrolled once, and in which directions. Each stays a scrolling wireframe (rule 31). */
    private val scrolled = WeakHashMap<View, Int>()

    /**
     * Adds the views inside [group] to [shown], in the order they are drawn (rule 4), and writes
     * how [group] scrolls them and cuts them off (rules 9, 31 and 32). [clips] says that [group]
     * cuts off what it holds at its own box, as a React Native view group with its overflow
     * hidden does (feature spec 010, rule 17).
     */
    fun children(
        group: ViewGroup,
        wireframe: Wireframe,
        shown: MutableList<Wireframe>,
        scope: Int,
        parts: ViewParts?,
        clips: Boolean,
    ) {
        // The reading has moved on to the views inside by the time this is needed again.
        val trait = reading.traits.of(group)
        val beforeChild = parts?.beforeChild
        val between = parts?.between
        val start = shown.size
        val scrollX = group.scrollX
        val scrollY = group.scrollY
        val padLeft = group.paddingLeft
        val padTop = group.paddingTop
        val innerRight = group.width - group.paddingRight
        val innerBottom = group.height - group.paddingBottom
        var outside = false
        var inPadding = false

        val count = group.childCount
        val ordered = DrawingOrder.ordered(group, count)
        for (index in 0 until count) {
            val child = ordered?.get(index) ?: group.getChildAt(index) ?: continue
            val x = child.left + child.translationX
            val y = child.top + child.translationY
            // What the view draws under this child and over the ones before it, also when the
            // child shows nothing itself. Android draws it only with a child that is visible.
            if (between != null && child === beforeChild && child.visibility == View.VISIBLE) shown.addAll(between)
            val recorded =
                try {
                    walk.view(child, x, y, scope, null)
                } catch (_: Throwable) {
                    // A view that cannot be read is left out, and the reading goes on.
                    null
                } ?: continue
            shown.add(recorded)
            // Where the child is drawn in the view, to see what it reaches into.
            if (child.matrix.isIdentity) {
                reach.set(x, y, x + child.width, y + child.height)
            } else {
                reach.set(0f, 0f, child.width.toFloat(), child.height.toFloat())
                child.matrix.mapRect(reach)
                reach.offset(child.left.toFloat(), child.top.toFloat())
            }
            reach.offset(-scrollX.toFloat(), -scrollY.toFloat())
            if (reachesOutOf(0, 0, group.width, group.height)) outside = true
            if (reachesOutOf(padLeft, padTop, innerRight, innerBottom)) inPadding = true
        }

        // A view that moves its content by its scroll position is a scrolling wireframe (rule 31).
        // One that was scrolled once stays one, so that scrolling back to the start is a scroll too.
        var axes = trait and SCROLLS
        val hasScrolled = scrolled.isNotEmpty() && scrolled.containsKey(group)
        if (scrollX != 0 || scrollY != 0 || hasScrolled) {
            val before = scrolled[group] ?: 0
            val now = before or (if (scrollY != 0) ViewTraits.SCROLLS_DOWN else 0) or (if (scrollX != 0) ViewTraits.SCROLLS_ACROSS else 0)
            if (now != before) scrolled[group] = now
            axes = axes or now
        }
        val lazy = trait and ViewTraits.LAZY != 0

        // A view that clips its children to its padding holds them in a box of the padding that
        // cuts them off (rule 9). A view that scrolls, or makes its items as they come, always
        // has that box: its children reach into the padding as soon as they move.
        var holder = wireframe
        val padded = padLeft != 0 || padTop != 0 || innerRight != group.width || innerBottom != group.height
        val hasInside = innerRight > padLeft && innerBottom > padTop
        val needsBox = axes != 0 || lazy || inPadding
        val boxed = padded && group.clipToPadding && hasInside && needsBox
        if (boxed) {
            holder =
                reading.part(
                    group,
                    ViewSlots.PADDING_BOX,
                    Wireframe.TYPE_VIEW,
                    padLeft.toFloat(),
                    padTop.toFloat(),
                    innerRight.toFloat(),
                    innerBottom.toFloat(),
                )
            holder.ownerIdentifier = null
            if (axes == 0) styleOf(holder)["clip"] = true
            while (shown.size > start) {
                val child = shown.removeAt(start)
                child.x = round1(child.x - holder.x)
                child.y = round1(child.y - holder.y)
                holder.add(child)
            }
            shown.add(holder)
        }
        if (axes and ViewTraits.SCROLLS_ACROSS != 0) holder.put("scrollX", reading.points(scrollX.toFloat()))
        if (axes and ViewTraits.SCROLLS_DOWN != 0) holder.put("scrollY", reading.points(scrollY.toFloat()))
        if (trait and SCROLLS != 0) {
            val boxed = holder !== wireframe
            end(group, trait, holder, if (boxed) holder.children else shown.subList(start, shown.size), boxed)
        }

        // A view that makes its items as they come into view is a view that cuts them off
        // (rule 32). Any other view cuts off the views that reach outside it when the view around
        // it clips its children, which is what Android does unless told otherwise (rule 9). A
        // scrolling wireframe cuts its children off as it is.
        val cutsOff = lazy || (axes == 0 && outside && clipped(group))
        if (cutsOff) styleOf(wireframe)["clip"] = true
        // A React Native view group cuts off its children at its box, rounded by its border
        // radius, which its background gave its style (feature spec 010, rule 17): with rounded
        // corners even a child that stays inside the box is cut off at them.
        // With no background color the background draws no box, and says its corners as its outline.
        if (clips &&
            wireframe.style?.containsKey("borderRadius") != true
        ) {
            looks.backgroundRadius(group)?.let { styleOf(wireframe)["borderRadius"] = it }
        }
        if (clips && (outside || wireframe.style?.containsKey("borderRadius") == true)) styleOf(wireframe)["clip"] = true
    }

    /**
     * Marks where the content of [group], a scroll view of Android's or of AndroidX, ends (rule
     * 31). The replay scrolls a wireframe as far as what it holds reaches, but Android scrolls a
     * scroll view on until the end of its child, its padding and, in AndroidX's scroll view, its
     * child's margins come into view. A view that does not clip to its padding shows its content
     * in the padding, so [holder] is the view itself and the padding at the end lies past the
     * child. When the end is further than what [holder] holds reaches, an empty `view` at the
     * end of the content takes up the rest. [content] is what [holder] holds: the views inside it,
     * and [boxed] says that [holder] is the box of the padding.
     */
    private fun end(
        group: ViewGroup,
        trait: Int,
        holder: Wireframe,
        content: MutableList<Wireframe>?,
        boxed: Boolean,
    ) {
        if (group.childCount != 1) return
        val child = group.getChildAt(0) ?: return
        if (child.visibility == View.GONE) return
        val down = trait and ViewTraits.SCROLLS_DOWN != 0
        // Android's own scroll views leave the child's margins out of how far they scroll.
        val params = if (group is ScrollView || group is HorizontalScrollView) null else child.layoutParams as? ViewGroup.MarginLayoutParams
        val length: Int
        val size: Int
        val padding: Int
        if (down) {
            length = child.height + (params?.let { it.topMargin + it.bottomMargin } ?: 0)
            size = group.height
            padding = group.paddingTop + group.paddingBottom
        } else {
            length = child.width + (params?.let { it.leftMargin + it.rightMargin } ?: 0)
            size = group.width
            padding = group.paddingLeft + group.paddingRight
        }
        if (size <= padding) return
        // How far Android scrolls, and so where the content ends, counted from the holder's start.
        val range = maxOf(0, length - (size - padding))
        val far = reading.points((range + if (boxed) size - padding else size).toFloat())
        var reach = 0f
        content?.forEach { reach = maxOf(reach, if (down) it.y + it.height else it.x + it.width) }
        if (far <= reach + END_EDGE) return
        val spacer =
            if (down) {
                Wireframe(reading.ids.part(group, ViewSlots.SCROLL_END), Wireframe.TYPE_VIEW, 0f, reach, holder.width, round1(far - reach))
            } else {
                Wireframe(reading.ids.part(group, ViewSlots.SCROLL_END), Wireframe.TYPE_VIEW, reach, 0f, round1(far - reach), holder.height)
            }
        if (content == null) holder.add(spacer) else content.add(spacer)
    }

    /** Whether the child that was measured last is drawn past the edges of a box in the view. */
    private fun reachesOutOf(
        left: Int,
        top: Int,
        right: Int,
        bottom: Int,
    ): Boolean = reach.left < left - EDGE || reach.top < top - EDGE || reach.right > right + EDGE || reach.bottom > bottom + EDGE

    /** True when what [view] holds is cut off at its bounds: by the view around it, or by the window. */
    private fun clipped(view: View): Boolean {
        val parent = view.parent
        return parent !is ViewGroup || parent.clipChildren
    }

    private companion object {
        /** How far, in points, the end of the content may lie past what a scroll view holds and still count as reached. */
        const val END_EDGE = 0.5f
        const val SCROLLS = ViewTraits.SCROLLS_DOWN or ViewTraits.SCROLLS_ACROSS
    }
}
