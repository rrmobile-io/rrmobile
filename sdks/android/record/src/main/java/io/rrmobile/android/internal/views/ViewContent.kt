package io.rrmobile.android.internal.views

import android.view.View
import android.view.ViewGroup
import android.widget.ImageView
import android.widget.TextView
import io.rrmobile.android.internal.Shows
import io.rrmobile.android.internal.ViewPart
import io.rrmobile.android.internal.ViewWalk
import io.rrmobile.android.internal.Wireframe
import io.rrmobile.android.internal.round1
import io.rrmobile.android.internal.widgets.ViewParts
import io.rrmobile.android.internal.widgets.Widget

/**
 * Reads what a view shows, from back to front: its background, what a [Widget] says it shows of
 * its own, the views inside it and its foreground (feature spec 007, rule 7).
 */
internal class ViewContent(
    private val reading: ViewReading,
    private val widgets: Array<Widget>,
    walk: ViewWalk,
) {
    private val ids = reading.ids
    private val react = reading.react
    private val drawings = reading.drawings
    private val svgs = reading.svgs
    private val looks = ViewLook(reading.density)
    private val children = ViewChildren(reading, looks, walk)
    private val shapes = ShapeCutter(reading)

    /**
     * The reading recorded something that a view shows: a text, an input, an image, a control, a
     * drawing or a placeholder. A box with a background is not counted, so the window's own
     * background does not make a Compose screen one of both toolkits.
     */
    var showsSomething = false

    /**
     * Fills [wireframe], which has the box of [view], with what [view] shows and the views inside
     * it. [trait], [scope], [identifier] and [alpha] are what the walk found out about the view,
     * and [window] is true for the root view of a window. Returns the wireframe that stands for
     * the view, which can be the one thing it shows, or null when it shows nothing.
     */
    fun read(
        view: View,
        wireframe: Wireframe,
        trait: Int,
        scope: Int,
        identifier: String?,
        alpha: Float,
        window: Boolean,
    ): Wireframe? {
        val width = view.width
        val height = view.height
        var parts: ViewParts? = null
        for (widget in widgets) {
            parts = widget.read(view, wireframe, reading)
            if (parts != null) break
        }

        looks.look(view, alpha, wireframe)
        // A view that does not react to the user says so (rule 26), on the wireframe it ends up as.
        val disabled = !view.isEnabled
        if (parts?.whole == true) {
            showsSomething = true
            if (disabled) wireframe.put("disabled", true)
            return wireframe
        }

        // What the view shows, from back to front (rule 7): its background, its content, the
        // views inside it, and its foreground.
        val shown = ArrayList<Wireframe>()
        var leftOut = parts?.leftOut == true
        val background = view.background
        if (background != null &&
            reading.drawable(
                view,
                background,
                false,
                ViewSlots.BACKGROUND,
                ViewSlots.MOST_LAYERS,
                0f,
                0f,
                1f,
                1f,
                shown,
                view.backgroundTintList,
            )
        ) {
            leftOut = true
        }
        // A React Native view group whose overflow is hidden clips its children (feature spec 010,
        // rule 17). A release of React Native may also say so as its clip bounds, which then are
        // not bounds the view draws itself in: its background and border are not cut off.
        val reactClips = trait and ViewTraits.REACT_GROUP != 0 && react.clipsChildren(view)
        // A plain box that fills the view is the view's own style, unless the view cuts itself off.
        val cut = if (reactClips) null else view.clipBounds
        val first = shown.firstOrNull()
        if (cut == null && first != null && isWholeBox(first, wireframe, view)) {
            first.style?.let { styleOf(wireframe).putAll(it) }
            shown.removeAt(0)
        }
        looks.outline(view, wireframe, shown)

        // What the view draws in its own drawing code, behind what is inside it (rule 29). A
        // text view and an image view are read by their widgets, and so is a control.
        var drawing: Wireframe? = null
        val readByWidget = parts?.ownsDrawing == true || view is TextView || view is ImageView
        if (trait and ViewTraits.DRAWS != 0 && !readByWidget) {
            val svg = trait and ViewTraits.REACT_SVG != 0
            val vector = if (svg) svgs.read(view) else drawings.read(view)
            if (vector != null) {
                drawing = Wireframe(ids.drawing(view, 0), Wireframe.TYPE_IMAGE, 0f, 0f, wireframe.width, wireframe.height)
                drawing.box = ViewPart(view, 0f, 0f, width.toFloat(), height.toFloat())
                drawing.ownerIdentifier = identifier
                drawing.put("vector", vector)
                drawing.drawn = true
                shown.add(drawing)
            } else if (if (svg) svgs.leftOut else drawings.leftOut) {
                leftOut = true
            }
        }

        parts?.behind?.let(shown::addAll)
        val main = parts?.main
        if (main != null) shown.add(main)
        val before = shown.size
        if (view is ViewGroup && parts?.leaf != true) children.children(view, wireframe, shown, scope, parts, reactClips)
        val after = shown.size
        parts?.over?.let(shown::addAll)
        val foreground = view.foreground
        if (foreground != null &&
            reading.drawable(
                view,
                foreground,
                false,
                ViewSlots.FOREGROUND,
                ViewSlots.MOST_LAYERS,
                0f,
                0f,
                1f,
                1f,
                shown,
                view.foregroundTintList,
            )
        ) {
            leftOut = true
        }

        if (trait and ViewTraits.SHAPED != 0) shapes.shape(view, shown, before, after)
        // A view with clip bounds draws nothing of itself outside them (rule 9).
        if (cut != null && shown.isNotEmpty()) {
            val holder =
                reading
                    .part(
                        view,
                        ViewSlots.CLIP_BOUNDS,
                        Wireframe.TYPE_VIEW,
                        cut.left.toFloat(),
                        cut.top.toFloat(),
                        cut.right.toFloat(),
                        cut.bottom.toFloat(),
                    )
            holder.ownerIdentifier = null
            styleOf(holder)["clip"] = true
            for (child in shown) {
                child.x = round1(child.x - holder.x)
                child.y = round1(child.y - holder.y)
                holder.add(child)
            }
            shown.clear()
            shown.add(holder)
        }

        // The drawing was made in the space of the view's content. Where the wireframe moves what
        // it holds by its scroll position, the drawing is put where the view shows it now.
        if (drawing != null) {
            (wireframe.props?.get("scrollX") as? Float)?.let { drawing.x = it }
            (wireframe.props?.get("scrollY") as? Float)?.let { drawing.y = it }
        }
        if (!showsSomething) {
            showsSomething =
                wireframe.type != Wireframe.TYPE_VIEW || shows(shown, 0, before) || shows(shown, after, shown.size)
        }

        // A view that shows one thing only is that thing (rule 7): the text of a view with
        // nothing but letters has the view's ID and identifier, and so has a drawing that is
        // all a view shows and fills it.
        val only = if (shown.size == 1 && !window) shown[0] else null
        val one =
            when {
                only == null -> null

                only === main -> only

                only.type == Wireframe.TYPE_IMAGE && (only.box as? ViewPart)?.view === view &&
                    fills(only.box, 0f, 0f, width.toFloat(), height.toFloat()) -> only

                else -> null
            }
        if (one != null && wireframe.type == Wireframe.TYPE_VIEW && wireframe.props == null) {
            val style = wireframe.style
            val opacity = style?.get("opacity")
            if (style == null || (style.size == 1 && opacity != null)) {
                one.id = wireframe.id
                one.identifier = identifier
                one.ownerIdentifier = null
                one.source = view
                one.box = view
                one.x = round1(one.x + wireframe.x)
                one.y = round1(one.y + wireframe.y)
                if (opacity != null) (one.style ?: LinkedHashMap<String, Any?>().also { one.style = it })["opacity"] = opacity
                if (disabled) one.put("disabled", true)
                return one
            }
        }
        if (shown.isNotEmpty()) wireframe.children = shown
        if (window) {
            if (disabled) wireframe.put("disabled", true)
            return wireframe
        }
        // Its drawing has nothing recordable left, and it shows nothing else (rule 34).
        val isBareView = shown.isEmpty() && wireframe.type == Wireframe.TYPE_VIEW
        if (leftOut && isBareView && !Shows.paints(wireframe)) {
            wireframe.type = Wireframe.TYPE_PLACEHOLDER
            wireframe.put("label", "drawing")
            showsSomething = true
            if (disabled) wireframe.put("disabled", true)
            return wireframe
        }
        // A view that shows nothing and is left out has nothing to say it on.
        val kept = Shows.simplify(wireframe)
        if (disabled && kept === wireframe) wireframe.put("disabled", true)
        return kept
    }

    /** Whether [first] is a plain box as large as [view], whose own wireframe is a view as well. */
    private fun isWholeBox(
        first: Wireframe,
        wireframe: Wireframe,
        view: View,
    ): Boolean =
        first.type == Wireframe.TYPE_VIEW && wireframe.type == Wireframe.TYPE_VIEW &&
            fills(first.box, 0f, 0f, view.width.toFloat(), view.height.toFloat())

    /** True when one of [list] from [from] to [to] is more than a box: something a view shows. */
    private fun shows(
        list: List<Wireframe>,
        from: Int,
        to: Int,
    ): Boolean {
        for (index in from until to) if (list[index].type != Wireframe.TYPE_VIEW) return true
        return false
    }
}
